# WHAT: plays "i need you.mp3" (or .wav) and shows a Windows notification, so Gabriel comes to the computer when Claude cannot go on without him.
# CALLER: Claude on command (c:\AI\Tools\Alarms\Audio alarms.md), Alert-Gabriel in C:\Delphi\OVL certificate\Signing exe files\AlertCommon.ps1,
#         and the StopFailure and Notification hooks in C:\Users\trei\.claude\settings.json (with -FromHook).
#         If you rename or move this script, update c:\AI\Tools\Alarms\Audio alarms.md, c:\AI\Tools\Available tools.md, that AlertCommon.ps1
#         and those two hook entries.
# WHY:    (the hooks) a turn that dies on an API error, or a permission question, left Claude waiting in silence; adopted 2026-12-06 from
#         Claude Alarms 1.0 by dummzeuch, on Gabriel's yes in session C:\Users\trei\.claude\projects\C--AI-Tools-Alarms\6ff2e6a6-c283-4191-bf35-5843ed891ebb.jsonl.
<#
  Use it when Claude waits for Gabriel: a decision only he can take, a program he must close, a login token from his phone.
  A critical problem (data at risk, broken code on GitHub, privacy) uses c:\AI\Tools\Alarms\Alert-Critical.ps1 instead.

  -Message: what Claude waits for, in one line. It shows in the notification.
  The notification stays in the Windows Notification Center until Gabriel closes it.
  Sound file: "i need you.mp3", or .wav, next to this script (played by Play-Sound.ps1). Keep this file ASCII only (Windows PowerShell 5.1 reads UTF-8 without BOM as ANSI).

  -FromHook: two hooks in C:\Users\trei\.claude\settings.json call it with this switch, both with "async": true:
    StopFailure  - the turn ended on an API error (rate limit, server error). Title "Claude stopped: API error".
                   The plain Stop hook does not fire then (https://code.claude.com/docs/en/hooks, section "Stop").
    Notification - matcher permission_prompt|elicitation_dialog|elicitation_url_dialog|quota_auto_resume_stale: Claude waits for a
                   permission answer, a form or an Enter key. Title "Claude asks you". In the desktop app permission_prompt fires
                   about 6 seconds after the question (same page, section "Notification").
    The event comes on stdin; its text (last_assistant_message, or message) becomes -Message, and transcript_path names a terminal session.
  Idea from Claude Alarms 1.0 by dummzeuch: https://blog.dummzeuch.de/2026/12/06/claude-alarms-1-0-claude-code-tells-you-which-session-needs-you/
#>

param(
  [string]$Message = 'A Claude session is waiting for you.',
  [int]$Times = 1,
  [switch]$FromHook
)

$title = 'Claude needs you'
$transcript = ''
if ($FromHook) {
  # The hook process runs in code page 437: read the raw bytes and decode them as UTF-8. Any failure keeps the defaults.
  try {
    $ms = New-Object System.IO.MemoryStream
    try {
      [Console]::OpenStandardInput().CopyTo($ms)
      $raw = [Text.Encoding]::UTF8.GetString($ms.ToArray())
    } finally { $ms.Dispose() }
    $ev = $raw | ConvertFrom-Json
    $transcript = [string]$ev.transcript_path
    if ($ev.hook_event_name -eq 'StopFailure') {
      $title = 'Claude stopped: API error'
      $text = [string]$ev.last_assistant_message
      if (-not $text) { $text = ([string]$ev.error + ' ' + [string]$ev.error_details).Trim() }
      if ($text) { $Message = $text }
    } elseif ($ev.hook_event_name -eq 'Notification') {
      $title = 'Claude asks you'
      if ($ev.message) { $Message = [string]$ev.message }
    }
    if ($Message.Length -gt 200) { $Message = $Message.Substring(0, 197) + '...' }
  } catch { }
}

# The notification first: it appears at once, while the sound plays. A failure must never stop the sound.
$note = 'notification FAILED'
try {
  $null = & 'c:\AI\Tools\System\Show-WindowsNotification.ps1' -Title $title -Message $Message -Silent -ThisClaudeSession -LinkButton 'Open the session' -ClaudeTranscript $transcript
  if ($LASTEXITCODE -eq 0) { $note = 'notification shown' }
} catch { }

& (Join-Path $PSScriptRoot 'Play-Sound.ps1') -Names 'i need you' -Times $Times

Write-Output "Alarm 'I need you' played, $($note): $Message"
exit 0
