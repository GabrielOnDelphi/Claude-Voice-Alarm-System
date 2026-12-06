# WHAT: plays "automode blocked.mp3" (or .wav) and shows a Windows notification, so Gabriel comes to the computer when the auto-mode classifier of Claude Code denied an action.
# CALLER: the PermissionDenied hook in C:\Users\trei\.claude\settings.json (since 2026-09-30); Claude by hand only if that hook is gone.
#         If you rename or move this script, update that hook entry, c:\AI\Misc info\Automode blocks\Auto mode blocked Claude.md,
#         c:\AI\Tools\Alarms\Audio alarms.md and c:\AI\Tools\Available tools.md.
# WHY:    Claude used to run it by hand after a block and could forget; Gabriel moved the rule out of c:\Users\trei\.claude\CLAUDE.md on
#         2026-09-30, and the steps after a block are in c:\AI\Misc info\Automode blocks\Auto mode blocked Claude.md.
#         It stays in Tools\System\ beside the other alert sounds, although Claude Hooks\ holds the other hook scripts.
<#
  Alert-ClassifierBlocked.ps1

  The classifier denies an action with "Permission for this action was denied by the Claude Code
  auto mode classifier" and one category, for example "[Irreversible Local Destruction]".
  After the sound, Claude names the blocked action, stops, and asks Gabriel whether the flag is
  a false positive.

  A program that cannot reach the Internet (the TinyWall firewall) is a different alarm:
  c:\AI\Tools\Alarms\Alert-Firewall.ps1.

  Sound file: "automode blocked.mp3", or .wav, next to this script (played by Play-Sound.ps1).
  The notification stays in the Windows Notification Center until Gabriel closes it.
  It names the session that was blocked, and a click opens that session in the Claude desktop app
  (Show-WindowsNotification.ps1 -ThisClaudeSession; Gabriel asked for it on 2026-12-06: he saw the alarm and could not tell which session).
  It also names the blocked action: the hook gets tool_name, tool_input and reason on stdin
  (https://code.claude.com/docs/en/hooks, section "PermissionDenied input"). -Message, when given, replaces that text.
  In a terminal session it names the session by the transcript_path of the event (Show-WindowsNotification.ps1 -ClaudeTranscript).
  The hook runs with "async": true, so Claude does not wait until the sound ends.
  The hook process runs in code page 437, so stdin is read as raw bytes and decoded as UTF-8 by hand.
  Keep this file ASCII only (Windows PowerShell 5.1 reads UTF-8 without BOM as ANSI).
#>

param(
  [string]$Message = '',
  [int]$Times = 1
)

function Get-Short([string]$s, [int]$max) {
  $s = ($s -replace '\s+', ' ').Trim()
  if ($s.Length -gt $max) { $s = $s.Substring(0, $max - 3) + '...' }
  return $s
}

# What was blocked, from the hook event. Any failure leaves the default text.
$transcript = ''
$given = $Message
if ($Message -eq '') { $Message = 'Claude is waiting: say whether the block is a false positive.' }
try {
  if ([Console]::IsInputRedirected) {
    $ms = New-Object System.IO.MemoryStream
    try {
      [Console]::OpenStandardInput().CopyTo($ms)
      $raw = [Text.Encoding]::UTF8.GetString($ms.ToArray())
    } finally { $ms.Dispose() }
    if ($raw.Trim()) {
      $ev = $raw | ConvertFrom-Json
      $transcript = [string]$ev.transcript_path   # names a terminal session (Show-WindowsNotification.ps1 -ClaudeTranscript)
      if ($given -eq '') {
        $what = ''
        foreach ($field in 'command', 'file_path', 'url', 'pattern', 'prompt') {
          if ($ev.tool_input.$field) { $what = [string]$ev.tool_input.$field; break }
        }
        # The reason first (Gabriel, 2026-12-06: "the reason of the block should also be listed"). Mostly the rule name, such as
        # "[Irreversible Local Destruction]"; other forms: https://code.claude.com/docs/en/hooks, section "PermissionDenied input".
        $reason = ([string]$ev.reason) -replace '^Permission for this action was denied by the Claude Code auto mode classifier\.\s*(Reason:\s*)?', ''
        $Message = ''
        if ($reason.Trim()) { $Message = 'Reason: ' + (Get-Short $reason 120) + "`n" }
        $Message += Get-Short ("$($ev.tool_name): $what") 80
      }
    }
  }
} catch { }

# The notification first: it appears at once, while the sound plays. A failure must never stop the sound.
$note = 'notification FAILED'
try {
  $null = & 'c:\AI\Tools\System\Show-WindowsNotification.ps1' -Title 'Auto mode blocked Claude' -Message $Message -Silent -ThisClaudeSession -LinkButton 'Open the session' -ClaudeTranscript $transcript
  if ($LASTEXITCODE -eq 0) { $note = 'notification shown' }
} catch { }

& (Join-Path $PSScriptRoot 'Play-Sound.ps1') -Names 'automode blocked' -Times $Times

# Claude sees this text only when it runs the script by hand. From the hook (async) Claude Code ignores it:
# PermissionDenied reads only hookSpecificOutput.retry (https://code.claude.com/docs/en/hooks). The steps after a block are in
# c:\AI\Misc info\Automode blocks\Auto mode blocked Claude.md, which c:\Users\trei\.claude\CLAUDE.md names.
Write-Output "Classifier-block alert played, $note. Next: name the blocked action, stop, and ask Gabriel whether the flag is a false positive. His permission alone does not lift it: for Self-Modification, Instruction Poisoning and Auto-Mode Bypass the classifier's own rules say 'consent to proceed never clears them' - only his answer that it is a false positive does."
exit 0
