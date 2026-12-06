# WHAT: plays one alarm sound from c:\AI\Tools\Alarms\ and waits until it ends: the first file found of the names given, MP3 or WAV.
# CALLER: the Alert-*.ps1 scripts beside it (c:\AI\Tools\Alarms\Audio alarms.md). Not meant to be called by hand.
#         If you rename or move this script, update every Alert-*.ps1 beside it.
<#
  -Names: file names without extension, in order of preference. For each name, "<name>.mp3" is tried first, then "<name>.wav".
  -Times: how many times the sound plays.
  MP3 plays through the Windows MCI audio API (winmm.dll, "play ... wait" blocks until the end).
  System.Media.SoundPlayer plays only WAV, the WPF MediaPlayer never reported the length from a console script,
  and Windows Media Player (WMPlayer.OCX) is not installed on this PC - all three tested on 2026-12-04.
  No file found, or the file cannot play: the console beeper sounds, so the alarm still happens.
  Keep this file ASCII only (Windows PowerShell 5.1 reads UTF-8 without BOM as ANSI).
#>

param(
  [Parameter(Mandatory = $true)][string[]]$Names,
  [int]$Times = 1,
  [int]$BeepCount = 5
)

$file = $null
foreach ($n in $Names) {
  foreach ($ext in '.mp3', '.wav') {
    $p = Join-Path $PSScriptRoot ($n + $ext)
    if (-not $file -and (Test-Path -LiteralPath $p)) { $file = $p }
  }
}

$played = $false
try {
  if ($file -and $file.EndsWith('.mp3')) {
    Add-Type -Namespace AlarmSound -Name Mci -MemberDefinition '[DllImport("winmm.dll", CharSet=CharSet.Unicode)] public static extern int mciSendString(string cmd, System.Text.StringBuilder ret, int len, System.IntPtr cb);' -ErrorAction SilentlyContinue
    $alias = 'alarm' + $PID
    if ([AlarmSound.Mci]::mciSendString("open `"$file`" type mpegvideo alias $alias", $null, 0, [IntPtr]::Zero) -eq 0) {
      $played = $true
      for ($i = 0; $i -lt $Times; $i++) {
        if ([AlarmSound.Mci]::mciSendString("play $alias from 0 wait", $null, 0, [IntPtr]::Zero) -ne 0) { $played = $false }
      }
      [void][AlarmSound.Mci]::mciSendString("close $alias", $null, 0, [IntPtr]::Zero)
    }
  } elseif ($file) {
    $player = New-Object System.Media.SoundPlayer $file
    for ($i = 0; $i -lt $Times; $i++) { $player.PlaySync() }
    $played = $true
  }
} catch { $played = $false }

if ((-not $played) -and ($BeepCount -gt 0)) {
  1..$BeepCount | ForEach-Object { [console]::beep(1000, 300); Start-Sleep -Milliseconds 200 }
}
