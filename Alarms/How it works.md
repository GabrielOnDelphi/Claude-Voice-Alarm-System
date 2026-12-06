

I got tired of coming back to the computer and finding Claude stuck, waiting for my answer. Now it plays a sound and puts a notification on screen that stays there until I close it.

**1. Make a folder with the sounds**

For example `C:\Tools\Alarms\`. Put one MP3 per situation in it: `i need you.mp3`, `alarm.mp3` (for serious problems), `automode blocked.mp3`, `context compaction.mp3`. Any short MP3 works. Give each situation a different sound, so you know what happened before you reach the screen.

**2. One script that plays the sound and shows the notification**

Save this as `C:\Tools\Alarms\Alert.ps1`:

```powershell
param(
  [string]$Sound   = 'i need you',
  [string]$Title   = 'Claude needs you',
  [string]$Message = 'A Claude session is waiting for you.',
  [switch]$NoNotification
)

# Which Claude session called? The Claude desktop app gives each session the variable CLAUDE_CODE_HOST_SESSION_ID,
# and the app keeps the session's title in a small JSON file named after that ID.
$link = ''
$id = $env:CLAUDE_CODE_HOST_SESSION_ID
if ($id -match '^local_[0-9a-fA-F-]+$') {
  $link = "claude://claude.ai/epitaxy/$id"
  $rec = Get-ChildItem "$env:APPDATA\Claude\claude-code-sessions\*\*\$id.json" -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($rec) { try { $Message += "`nSession: " + (Get-Content -LiteralPath $rec.FullName -Raw -Encoding UTF8 | ConvertFrom-Json).title } catch { } }
} else {
  $Message += "`nFolder: $((Get-Location).Path)"   # a terminal session: no link, but at least the folder
}

# Notification first, so it appears while the sound plays. "reminder" = it stays until you close it.
if (-not $NoNotification) {
  try {
    [void][Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
    [void][Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime]
    $t = [Security.SecurityElement]::Escape($Title)
    $m = [Security.SecurityElement]::Escape($Message)
    # A click on the notification (or on "Open the session") opens the session that called you.
    $launch = ''; $open = ''
    if ($link) {
      $launch = " activationType=`"protocol`" launch=`"$link`""
      $open   = "<action content=`"Open the session`" activationType=`"protocol`" arguments=`"$link`"/>"
    }
    $xml = New-Object Windows.Data.Xml.Dom.XmlDocument
    $xml.LoadXml("<toast scenario=`"reminder`"$launch><visual><binding template=`"ToastGeneric`"><text>$t</text><text>$m</text></binding></visual><actions>$open<action content=`"Dismiss`" activationType=`"system`" arguments=`"dismiss`"/></actions><audio silent=`"true`"/></toast>")
    $appId = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe'
    [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($appId).Show((New-Object Windows.UI.Notifications.ToastNotification $xml))
  } catch { }
}

# MP3 through winmm.dll (System.Media.SoundPlayer plays only WAV). No file = console beep.
$file = Join-Path $PSScriptRoot "$Sound.mp3"
$played = $false
if (Test-Path -LiteralPath $file) {
  Add-Type -Namespace Alarm -Name Mci -MemberDefinition '[DllImport("winmm.dll", CharSet=CharSet.Unicode)] public static extern int mciSendString(string cmd, System.Text.StringBuilder ret, int len, System.IntPtr cb);'
  if ([Alarm.Mci]::mciSendString("open `"$file`" type mpegvideo alias snd", $null, 0, [IntPtr]::Zero) -eq 0) {
    $played = [Alarm.Mci]::mciSendString("play snd wait", $null, 0, [IntPtr]::Zero) -eq 0
    [void][Alarm.Mci]::mciSendString("close snd", $null, 0, [IntPtr]::Zero)
  }
}
if (-not $played) { 1..5 | ForEach-Object { [console]::beep(1000, 300); Start-Sleep -Milliseconds 200 } }
exit 0
```

Test it:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Tools\Alarms\Alert.ps1" -Message "Test"
```

No notification? Check Windows Settings > System > Notifications: "Windows PowerShell" must be allowed.

With several sessions open, the notification tells you which one called: it shows the session's title, and a click opens that session in the Claude desktop app. This works because a hook, or a command that Claude runs, inherits the session's variables. A session started in a terminal has no such link, so the notification shows its folder instead.

**3. Tell Claude when to call you**

Add this to your global `CLAUDE.md` (`C:\Users\<you>\.claude\CLAUDE.md`):

```
When you cannot go on without me (a decision, a program I must close), run:
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Tools\Alarms\Alert.ps1" -Message "<what you wait for>"
When you find a critical problem (data at risk, broken code), run the same with -Sound "alarm" -Title "CRITICAL".
```

**4. Let hooks fire the alarms Claude cannot forget**

Some events should never depend on Claude remembering a rule. Hooks run by themselves. In `C:\Users\<you>\.claude\settings.json`, inside `"hooks"`:

```json
"PermissionDenied": [
  { "hooks": [ { "type": "command", "timeout": 15,
    "command": "powershell -NoProfile -ExecutionPolicy Bypass -File \"C:\\Tools\\Alarms\\Alert.ps1\" -Sound \"automode blocked\" -Title \"Auto mode blocked Claude\" -Message \"Claude waits for your answer\"" } ] }
],
"PostCompact": [
  { "matcher": "", "hooks": [ { "type": "command", "timeout": 15,
    "command": "powershell -NoProfile -ExecutionPolicy Bypass -File \"C:\\Tools\\Alarms\\Alert.ps1\" -Sound \"context compaction\" -NoNotification" } ] }
]
```

`PermissionDenied` fires when the auto-mode classifier blocks an action. `PostCompact` fires after the conversation was compacted, which otherwise happens silently.

One tip: don't rely on Claude's own push notification for this. In the desktop app it sends nothing while you are active in the app, even in another session. The Windows notification always shows.

That's it! If you improve it, post it here 🙂
