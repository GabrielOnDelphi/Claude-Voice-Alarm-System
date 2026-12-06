# WHAT: Open a new Code session in the Claude desktop app, in the given folder (claude://code/new?folder=...), with an effort reminder prefilled.
# CALLER: Total Commander button 3 in c:\Program Files\Total Commander\Bar\DELPHI.BAR (passes "%P").
#         Also c:\AI\Tools\System\Show-WindowsNotification.ps1, with -PrintOnly, to spell the folder of its "Fix in a new session" button.
#         If you rename or move this script, update that button's param3 line and Show-WindowsNotification.ps1.
# Link format: https://support.claude.com/en/articles/14729294-open-claude-desktop-with-a-link
# The app always shows a confirmation dialog for a folder that arrives through a link.
# The link cannot set the effort level:
#  - Claude desktop 5.1231.2.0 reads only q/prompt, folder, file, environment, runner_pool and the ssh_* fields
#    (handler "claudeURLHandler", list KJr in app.asar).
#  - Prefilling "/effort high" does not work either: the app turns a leading "/" of linked text into the
#    look-alike U+FF0F (routine De in app.asar), so a link can never run a slash command. Do not try to get around it.
# So the prefill is only a reminder; Ctrl+Shift+E then a digit picks the effort (https://code.claude.com/docs/en/desktop).

param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Folder,
    # Test switch: print the folder the link would carry, open nothing. Put it BEFORE the folder.
    [switch]$PrintOnly
)

# Total Commander's %P ends with a backslash, so "%P" reaches us as  C:\Dir"  (the \" escapes the quote).
# Keep the folder the LAST argument: any argument after "%P" would be glued onto it.
$Folder = $Folder.Trim().Trim('"').TrimEnd('\')
if ($Folder -match '^[A-Za-z]:$') { $Folder += '\' }

if (-not (Test-Path -LiteralPath $Folder -PathType Container)) {
    throw "New-DesktopSession: folder not found: $Folder"
}

# Total Commander passes the panel path in the letter case it was typed or remembered (often "c:\ai\...").
# Claude Code keys trust, MCP servers and prompt history by the exact text of the start folder,
# so "c:\AI" and "C:\AI" become two projects. Rebuild the path with a capital drive letter
# and the on-disk spelling of every folder name.
# Why not Get-Item/Resolve-Path: they fix only the drive letter. Why not the final path (realpath): it also
# replaces junctions and subst drives. Findings: c:\AI\Misc info\Path letter case\FINDINGS - path letter case.md
if ($Folder -match '^[A-Za-z]:\\') {
    $Dir   = [IO.DirectoryInfo]$Folder
    $Names = New-Object System.Collections.Generic.List[string]
    while ($Dir.Parent) {
        $Name = $Dir.Name
        try {
            $OnDisk = @($Dir.Parent.GetDirectories($Name))
            if ($OnDisk.Count -eq 1) { $Name = $OnDisk[0].Name }
        } catch {}   # no right to list the parent: keep the name as given
        $Names.Insert(0, $Name)
        $Dir = $Dir.Parent
    }
    $Folder = $Folder.Substring(0, 1).ToUpper() + ':\' + ($Names -join '\')
}

if ($PrintOnly) { $Folder; return }

$Reminder = 'Remember to change the effort (Ctrl+Shift+E). '
$Url = 'claude://code/new?folder=' + [Uri]::EscapeDataString($Folder) + '&q=' + [Uri]::EscapeDataString($Reminder)
Start-Process $Url
