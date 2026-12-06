# WHAT: plays "blocked by firewall.mp3" (or firewall_alert.wav) and shows a Windows notification, so Gabriel comes to the computer when TinyWall blocks a program.
# CALLER: Claude on command, by section "Firewall" of c:\Users\trei\.claude\CLAUDE.md, and the skill
#         C:\Users\trei\.claude\skills\light-inet-UncensoredFetch\SKILL.md (c:\AI\Tools\Alarms\Audio alarms.md).
#         If you rename or move this script, update those two files, c:\AI\Tools\Alarms\Audio alarms.md and c:\AI\Tools\Available tools.md.
<#
  Use it when a program cannot reach the Internet and TinyWall is the suspected cause -
  a blocked program gets Socket Error 10013 'Access denied' on every connection, and a
  freshly compiled EXE is blocked by default. TinyWall works in whitelist mode, per
  executable.

  Gabriel's machine note, moved here from c:\Users\trei\.claude\CLAUDE.md on 2026-09-20:
  TinyWall does NOT register in Windows Security Center. A Windows check that reports no
  third-party firewall therefore proves nothing - the block can still be TinyWall.

  After the sound: whitelist the EXE in TinyWall (tray icon -> 'Whitelist by executable'),
  then retry the connection twice.

  -Message: which program is blocked, in one line. It shows in the notification.

  Sound file: "blocked by firewall.mp3", next to this script; if it is missing, firewall_alert.wav. Gabriel put in a new, shorter file (47,584 bytes) on 2026-12-04;
  its source is not recorded. The old sound, "Evacuation Alarm #1", is now alarm.wav (c:\AI\Tools\Alarms\Alert-Critical.ps1).
  Keep this file ASCII only (Windows PowerShell 5.1 reads UTF-8 without BOM as ANSI).
#>

param(
  [string]$Message = 'TinyWall blocked a program. Claude waits for you to whitelist it.',
  [int]$Times = 1
)

# The notification first: it appears at once, while the sound plays. A failure must never stop the sound.
$note = 'notification FAILED'
try {
  $null = & 'c:\AI\Tools\System\Show-WindowsNotification.ps1' -Title 'Firewall blocked a program' -Message $Message -Silent -ThisClaudeSession -LinkButton 'Open the session'
  if ($LASTEXITCODE -eq 0) { $note = 'notification shown' }
} catch { }

& (Join-Path $PSScriptRoot 'Play-Sound.ps1') -Names 'blocked by firewall','firewall_alert' -Times $Times

Write-Output "Firewall alert played, $note. Next: whitelist the EXE in TinyWall (tray icon -> 'Whitelist by executable'), then retry twice."
exit 0
