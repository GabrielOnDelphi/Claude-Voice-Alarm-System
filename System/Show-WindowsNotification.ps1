# WHAT: shows a Windows notification that stays in the Notification Center until Gabriel closes it, with buttons that open the Claude session of a scheduled run or start a new session to fix what it found.
# CALLER: the scheduled task files C:\Users\trei\.claude\scheduled-tasks\*\SKILL.md, step "Tell Gabriel",
#         and the alarm scripts Alert-*.ps1 beside this script (c:\AI\Tools\Alarms\Audio alarms.md).
#         If you rename or move this script, update every SKILL.md there (Grep for Show-WindowsNotification), the Alert-*.ps1 scripts
#         and c:\AI\Misc info\Scheduled tasks\CLAUDE.md.
# Facts about the scheduled tasks and why this script exists: c:\AI\Misc info\Scheduled tasks\CLAUDE.md
# WHY: the PushNotification tool skips its notification while Gabriel is active in the Claude app, even in another session,
#      and a scheduled run cannot pin itself in the sidebar. Measured 2026-11-30 in the run local_04241835-33dc-45ab-8767-c25ce46e2476.
#
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File "c:\AI\Tools\System\Show-WindowsNotification.ps1" -Title "Crash reports" -Message "6 unread" `
#       -SessionLink "claude://claude.ai/epitaxy/local_..." -NewSessionFolder "C:\Projects\BioniX" -NewSessionPrompt "Diagnose the unread crash reports ..."
# -SessionLink (optional): a click on the notification, or its button "Open the report", opens that session in the Claude desktop app.
# -NewSessionFolder (optional): adds the button "Fix in a new session". It opens a new Code session in that folder,
#     with -NewSessionPrompt typed into the message box, not sent. The app asks Gabriel to confirm the folder.
#     The prompt must not start with "/": the app turns a leading "/" of linked text into a look-alike character (c:\AI\Tools\Claude\New-DesktopSession.ps1).
# -Silent (optional): Windows plays no notification sound. The alarm scripts use it because they play their own WAV file.
# -ThisClaudeSession (optional): adds a line that names the Claude session that runs this script, and, in the desktop app,
#     a link to it (a click on the notification or its button opens the session). Used by the alarm scripts c:\AI\Tools\Alarms\Alert-*.ps1.
#     How: the Claude desktop app gives the claude.exe it starts the variable CLAUDE_CODE_HOST_SESSION_ID (the session's local_ id),
#     and the hooks and tool commands of that session inherit it (c:\AI\Hooks\Scripts\Sub-session - give it the report rules.ps1, section GATE).
#     The title comes from the app's session record %APPDATA%\Claude\claude-code-sessions\<account>\<org>\<local_ id>.json, field "title".
#     The link has the form that mcp__ccd_session_mgmt__get_session returns as "link": claude://claude.ai/epitaxy/<local_ id>.
#     No variable (a terminal session, or a run outside Claude): no link. The line names the session by its transcript
#     C:\Users\trei\.claude\projects\<folder>\<session id>.jsonl: the last {"type":"custom-title"} line (a name given with /rename),
#     else the last {"type":"ai-title"} line (the automatic title), else only the current folder.
#     The transcript is -ClaudeTranscript, else the one named by CLAUDE_CODE_SESSION_ID (set for Claude's own commands).
#     Idea from Claude Alarms 1.0 by dummzeuch, https://blog.dummzeuch.de/2026/12/06/claude-alarms-1-0-claude-code-tells-you-which-session-needs-you/
#     Measured: the search takes 182 ms in a 58 MB transcript.
#     -SessionLink, when given, wins over the link found here.
# -ClaudeTranscript (optional): the session's transcript path, as a hook gets it in "transcript_path". Used only with -ThisClaudeSession
#     and only when there is no CLAUDE_CODE_HOST_SESSION_ID.
# -LinkButton (optional): the label of the button that opens -SessionLink. Default "Open the report" (the scheduled tasks).
# Exit code 0 = shown and found in the Notification Center, 1 = error.
#
# Sources:
#   toast element: scenario "reminder" stays on screen until dismissed: https://learn.microsoft.com/en-us/uwp/schemas/tiles/toastschema/element-toast
#   action element, activationType "protocol" launches an app by its link: https://learn.microsoft.com/en-us/uwp/schemas/tiles/toastschema/element-action
#   audio element, silent="true" mutes the notification sound: https://learn.microsoft.com/en-us/uwp/schemas/tiles/toastschema/element-audio
#   new-session link format: https://support.claude.com/en/articles/14729294-open-claude-desktop-with-a-link (as used by c:\AI\Tools\Claude\New-DesktopSession.ps1)
#   at most 3 text elements (title + 2), the two below the title share at most 4 lines:
#     https://learn.microsoft.com/en-us/windows/apps/develop/notifications/app-notifications/app-notifications-content
#   App ID of Windows PowerShell, read with Get-StartApps on this PC: {1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe
#   [UNVERIFIED] activationType "system" with arguments "dismiss": not on the Microsoft page above, widely used in scripts.
# Tested 2026-11-30 from a real scheduled run: the notification appeared, and "Fix in a new session" opened the new session (Gabriel clicked it).
#   A folder given as "c:\projects\bionix\" opened as C:\Projects\BioniX (Gabriel clicked it).
#   Tested 2026-12-06 with -ThisClaudeSession: Gabriel clicked an alarm notification and it opened the session (link claude://claude.ai/epitaxy/local_...).
#   Which he clicked, the body or the button "Open the session", is not recorded. The label "Open the report" has not been clicked.

param(
    [Parameter(Mandatory = $true)][string]$Title,
    [Parameter(Mandatory = $true)][string]$Message,
    [string]$SessionLink = '',
    [string]$NewSessionFolder = '',
    [string]$NewSessionPrompt = '',
    [switch]$Silent,
    [switch]$ThisClaudeSession,
    [string]$LinkButton = 'Open the report',
    [string]$ClaudeTranscript = ''
)

$ErrorActionPreference = 'Stop'
$AppId = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe'

function ConvertTo-XmlText([string]$s) { return [System.Security.SecurityElement]::Escape($s) }

# The name of a terminal session, from its transcript: the last /rename name, else the last automatic title, else ''. Never throws.
function Get-TranscriptTitle {
    try {
        $file = $ClaudeTranscript
        if (($file -eq '') -and ($env:CLAUDE_CODE_SESSION_ID -match '^[0-9a-fA-F\-]+$')) {
            $root = $env:CLAUDE_CONFIG_DIR
            if (-not $root) { $root = Join-Path $env:USERPROFILE '.claude' }
            $hit = Get-ChildItem -Path (Join-Path $root ('projects\*\' + $env:CLAUDE_CODE_SESSION_ID + '.jsonl')) -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($hit) { $file = $hit.FullName }
        }
        if (($file -eq '') -or -not (Test-Path -LiteralPath $file -PathType Leaf)) { return '' }
        # Anchored at the line start: the same text quoted inside a message is escaped (\"type\"), so it never matches.
        $custom = ''; $ai = ''
        foreach ($m in (Select-String -LiteralPath $file -Pattern '^\{"type":"(custom|ai)-title"' -Encoding UTF8)) {
            $j = $m.Line | ConvertFrom-Json
            if ($j.type -eq 'custom-title') { $custom = [string]$j.customTitle } else { $ai = [string]$j.aiTitle }
        }
        if ($custom) { return $custom }
        return $ai
    } catch { return '' }
}

# Returns the line that names the Claude session, and sets $script:FoundSessionLink. Never throws: a failure costs only the line.
function Get-ClaudeSessionLine {
    $script:FoundSessionLink = ''
    $folder = ''
    try { $folder = (Get-Location).Path } catch { }
    try {
        $hostId = [string]$env:CLAUDE_CODE_HOST_SESSION_ID
        if ($hostId -notmatch '^local_[0-9a-fA-F\-]+$') {
            $name = Get-TranscriptTitle
            if ($name) { return "Terminal session: $name" }
            return "Terminal session in $folder"
        }
        $script:FoundSessionLink = 'claude://claude.ai/epitaxy/' + $hostId
        $title = ''
        $root = Join-Path $env:APPDATA 'Claude\claude-code-sessions'
        $rec = Get-ChildItem -Path (Join-Path $root ('*\*\' + $hostId + '.json')) -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($rec) {
            # The app rewrites the record while the session runs: open it shared, never with a lock.
            $fs = [IO.File]::Open($rec.FullName, 'Open', 'Read', 'ReadWrite')
            try {
                $buf = New-Object byte[] $fs.Length
                $n = $fs.Read($buf, 0, $buf.Length)
                $text = [Text.Encoding]::UTF8.GetString($buf, 0, $n)
            } finally { $fs.Dispose() }
            $j = $text | ConvertFrom-Json
            $title = [string]$j.title
            if ($j.cwd) { $folder = [string]$j.cwd }
        }
        if ($title) { return "Session: $title" }
        return "Session in $folder (no title yet)"
    } catch {
        if ($script:FoundSessionLink) { return "Session in $folder" }
        return ''
    }
}

try {
    [void][Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
    [void][Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime]

    $toastAttr = 'scenario="reminder"'
    $actions = ''

    $sessionText = ''
    if ($ThisClaudeSession) {
        $line = Get-ClaudeSessionLine
        if ($line -ne '') { $sessionText = "<text>$(ConvertTo-XmlText $line)</text>" }
        if (($SessionLink -eq '') -and $script:FoundSessionLink) { $SessionLink = $script:FoundSessionLink }
    }

    if ($SessionLink -ne '') {
        $l = ConvertTo-XmlText $SessionLink
        $toastAttr += " activationType=`"protocol`" launch=`"$l`""
        $actions += "<action content=`"$(ConvertTo-XmlText $LinkButton)`" activationType=`"protocol`" arguments=`"$l`"/>"
    }

    # A missing folder must not cost Gabriel the whole notification: drop only the button, and say so.
    if (($NewSessionFolder -ne '') -and -not (Test-Path -LiteralPath $NewSessionFolder -PathType Container)) {
        $Message += " (No fix button: folder not found: $NewSessionFolder)"
        Write-Output "WARNING: folder not found: $NewSessionFolder - the notification has no 'Fix in a new session' button."
        $NewSessionFolder = ''
    }

    if ($NewSessionFolder -ne '') {
        # Spell the folder as on disk (capital drive letter, real letter case): Claude Code keys trust and settings by the exact text.
        $NewSessionFolder = & 'c:\AI\Tools\Claude\New-DesktopSession.ps1' -PrintOnly $NewSessionFolder
        $url = 'claude://code/new?folder=' + [Uri]::EscapeDataString($NewSessionFolder)
        if ($NewSessionPrompt -ne '') { $url += '&q=' + [Uri]::EscapeDataString($NewSessionPrompt) }
        $actions += "<action content=`"Fix in a new session`" activationType=`"protocol`" arguments=`"$(ConvertTo-XmlText $url)`"/>"
    }

    $actions += '<action content="Dismiss" activationType="system" arguments="dismiss"/>'

    $audio = ''
    if ($Silent) { $audio = '<audio silent="true"/>' }

    $xmlText = "<toast $toastAttr><visual><binding template=`"ToastGeneric`"><text>$(ConvertTo-XmlText $Title)</text><text>$(ConvertTo-XmlText $Message)</text>$sessionText</binding></visual><actions>$actions</actions>$audio</toast>"

    $xml = New-Object Windows.Data.Xml.Dom.XmlDocument
    $xml.LoadXml($xmlText)
    $toast = New-Object Windows.UI.Notifications.ToastNotification $xml
    $toast.Tag = 'sched' + (Get-Date -Format 'HHmmssfff')
    $toast.Group = 'ClaudeScheduled'
    [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($AppId).Show($toast)

    # Prove it landed: read it back from the Notification Center.
    Start-Sleep -Milliseconds 500
    $found = [Windows.UI.Notifications.ToastNotificationManager]::History.GetHistory($AppId) | Where-Object { $_.Tag -eq $toast.Tag }
    if ($found) {
        Write-Output "OK: notification shown and found in the Notification Center (tag $($toast.Tag))."
        exit 0
    } else {
        Write-Output 'ERROR: Show() raised no error, but the notification is not in the Notification Center. Notifications for Windows PowerShell may be off in Windows Settings > System > Notifications.'
        exit 1
    }
} catch {
    Write-Output "ERROR: $($_.Exception.Message)"
    exit 1
}
