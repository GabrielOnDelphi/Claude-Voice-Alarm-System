# WHAT: plays "i need you.mp3" (or .wav) and shows a Windows notification, so Gabriel comes to the computer when Claude cannot go on without him.
# CALLER: Claude on command (c:\AI\Tools\Alarms\Audio alarms.md), and Alert-Gabriel in C:\Delphi\OVL certificate\Signing exe files\AlertCommon.ps1.
#         If you rename or move this script, update c:\AI\Tools\Alarms\Audio alarms.md, c:\AI\Tools\Available tools.md and that AlertCommon.ps1.
<#
  Use it when Claude waits for Gabriel: a decision only he can take, a program he must close, a login token from his phone.
  A critical problem (data at risk, broken code on GitHub, privacy) uses c:\AI\Tools\Alarms\Alert-Critical.ps1 instead.

  -Message: what Claude waits for, in one line. It shows in the notification.
  The notification stays in the Windows Notification Center until Gabriel closes it.
  Sound file: "i need you.mp3", or .wav, next to this script (played by Play-Sound.ps1). Keep this file ASCII only (Windows PowerShell 5.1 reads UTF-8 without BOM as ANSI).
#>

param(
  [string]$Message = 'A Claude session is waiting for you.',
  [int]$Times = 1
)

# The notification first: it appears at once, while the sound plays. A failure must never stop the sound.
$note = 'notification FAILED'
try {
  $null = & 'c:\AI\Tools\System\Show-WindowsNotification.ps1' -Title 'Claude needs you' -Message $Message -Silent -ThisClaudeSession -LinkButton 'Open the session'
  if ($LASTEXITCODE -eq 0) { $note = 'notification shown' }
} catch { }

& (Join-Path $PSScriptRoot 'Play-Sound.ps1') -Names 'i need you' -Times $Times

Write-Output "Alarm 'I need you' played, $($note): $Message"
exit 0
