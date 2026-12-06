# WHAT: plays "alarm.mp3" (or .wav) and shows a Windows notification, so Gabriel comes to the computer when Claude found a critical problem mid-task.
# CALLER: Claude on command, by the rule "A critical problem found mid-task" in section "Autonomy" of c:\Users\trei\.claude\CLAUDE.md
#         (c:\AI\Tools\Alarms\Audio alarms.md).
#         If you rename or move this script, update c:\AI\Tools\Alarms\Audio alarms.md and c:\AI\Tools\Available tools.md.
<#
  A critical problem: broken code on GitHub, private data about to leak, data at risk.
  Claude also tells Gabriel at once, in a chat message of its own - the alarm only brings him to the screen.

  -Message: what is at risk, in one line. It shows in the notification.
  The notification stays in the Windows Notification Center until Gabriel closes it.
  Sound file: "alarm.mp3" or "alarm.wav", next to this script (Gabriel chose it for serious problems on 2026-12-04), played by Play-Sound.ps1.
  If both are missing, the script plays "i need you".
  alarm.wav is "Evacuation Alarm #1" from https://bigsoundbank.com/evacuation-alarm-1-s3411.html (764,536 bytes; it was firewall_alert.wav until 2026-12-04).
  Licence CC0 (public domain): free, royalty-free, redistribution allowed, no attribution required.
  Keep this file ASCII only (Windows PowerShell 5.1 reads UTF-8 without BOM as ANSI).
#>

param(
  [string]$Message = 'A Claude session found a critical problem. Read the session now.',
  [int]$Times = 1
)

# The notification first: it appears at once, while the sound plays. A failure must never stop the sound.
$note = 'notification FAILED'
try {
  $null = & 'c:\AI\Tools\System\Show-WindowsNotification.ps1' -Title 'CRITICAL - Claude found a problem' -Message $Message -Silent -ThisClaudeSession -LinkButton 'Open the session'
  if ($LASTEXITCODE -eq 0) { $note = 'notification shown' }
} catch { }

& (Join-Path $PSScriptRoot 'Play-Sound.ps1') -Names 'alarm','i need you' -Times $Times

Write-Output "Alarm 'Critical' played, $($note): $Message"
exit 0
