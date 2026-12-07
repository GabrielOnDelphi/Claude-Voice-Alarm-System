# Alarms - how Claude calls Gabriel to the computer

An alarm script plays a sound and shows a Windows notification that stays until Gabriel closes it.
"Play the alarm" means: run the script that fits the case.

| Script | When |
|---|---|
| `c:\AI\Tools\Alarms\Alert-Critical.ps1` | A critical problem: broken code on GitHub, private data about to leak, data at risk. Also tell Gabriel in a chat message of its own. |
| `c:\AI\Tools\Alarms\Alert-INeedYou.ps1` | Claude cannot go on without Gabriel: a decision, a program he must close, a login token from his phone. |
| `c:\AI\Tools\Alarms\Alert-Firewall.ps1` | A program cannot reach the Internet, likely because of the TinyWall firewall (Socket Error 10013). |

`Alert-ClassifierBlocked.ps1` and `Alert-ContextCompaction.ps1` are started by hooks. Never call them by hand.
Hooks also run `Alert-INeedYou.ps1 -FromHook` when a turn stops on an API error (`StopFailure`) and when Claude waits for a permission answer or a form (`Notification`). Never pass `-FromHook` by hand.

```
powershell -NoProfile -ExecutionPolicy Bypass -File "c:\AI\Tools\Alarms\Alert-INeedYou.ps1" -Message "Close the Delphi IDE so T72 can run"
```

`-Message` is the line shown in the notification. `-Times` repeats the sound. The script always exits with code 0.
Every notification also names the Claude session that played it, and in the desktop app a click opens that session (`c:\AI\Tools\System\Show-WindowsNotification.ps1`, switch `-ThisClaudeSession`).
A terminal session gets no link, but its name: the `/rename` name or the automatic title, read from its transcript.
The classifier-block notification also shows the block reason and the blocked command, read from the hook event.
A classifier block of the desktop app's own `archive_session` call ("Classifier unavailable"), or one whose reason says "a hook changed this call's input", plays no sound and shows no notification: Claude retries that call by itself (header of `Alert-ClassifierBlocked.ps1`).
Do not also send `PushNotification`: it sends nothing while Gabriel is active in the Claude desktop app.

Background, for a session that changes these scripts or their sounds: `c:\AI\Tools\Alarms\Audio alarms - notes.md`.
