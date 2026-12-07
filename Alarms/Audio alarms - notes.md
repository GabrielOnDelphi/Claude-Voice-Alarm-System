# Alarms - notes

Not needed to play an alarm: `c:\AI\Tools\Alarms\Audio alarms.md` is enough for that.
This file is for a session that changes the alarm scripts or their sounds.

## Sounds

- Each `Alert-*.ps1` script names its sound in its header and plays it through `c:\AI\Tools\Alarms\Play-Sound.ps1`.
  How `Play-Sound.ps1` picks and plays a file, and why MP3 goes through `winmm.dll`: the header of `Play-Sound.ps1`.
- To change a sound, drop a new MP3 with the same name into `c:\AI\Tools\Alarms\`.
- `c:\AI\Tools\System\i need you.wav` must stay a WAV at that path: the compiled Social Robot program (`C:\Projects\Projects AI\Social Robot\`) plays it by that full path with the Windows `PlaySound` function.

## Notifications

- The notification is drawn by `c:\AI\Tools\System\Show-WindowsNotification.ps1` with its `-Silent` switch, so Windows plays no second sound over the alarm.
- It replaces `PushNotification`, which sends nothing while Gabriel is active in the Claude desktop app, even in another session (measured 2026-11-30, `c:\AI\Misc info\Scheduled tasks\CLAUDE.md`).
- The cost: a Windows notification never reaches Gabriel's phone.
  `PushNotification` reaches the phone only while Remote Control is connected, and Remote Control is off for new sessions (`C:\Users\trei\.claude\skills\light-session-ContextWindowCheck\references\scheduled-task.md`).

## Hook-only scripts

- `c:\AI\Tools\Alarms\Alert-ClassifierBlocked.ps1`: the `PermissionDenied` hook in `C:\Users\trei\.claude\settings.json` runs it when the auto-mode classifier denies an action. Claude runs it by hand only if that hook is gone.
  It stays silent for the desktop app's own `archive_session` call denied as "Classifier unavailable", and for a reason that says "a hook changed this call's input"; it logs every denial to `c:\AI\Hooks\Logs\Classifier block hook.log`: the header of the script.
- `c:\AI\Tools\Alarms\Alert-ContextCompaction.ps1`: the `PostCompact` hook runs it through `c:\AI\Hooks\Scripts\Compaction - play a sound.ps1`. Sound only, no notification.
