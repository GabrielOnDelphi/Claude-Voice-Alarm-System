# WHAT: plays "context compaction.mp3" (or .wav) when Claude Code has compacted the conversation. Sound only, never a notification.
# CALLER: c:\AI\Hooks\Scripts\Compaction - play a sound.ps1, which the PostCompact hook in C:\Users\trei\.claude\settings.json runs.
#         If you rename or move this script, update that hook script, c:\AI\Tools\Alarms\Audio alarms.md and c:\AI\Tools\Available tools.md.
# WHY:    Gabriel asked for the sound on 2026-09-30: the automatic compaction runs silently. He asked on 2026-12-04 for no notification:
#         a compaction needs nothing from him.
# Keep this file ASCII only (Windows PowerShell 5.1 reads UTF-8 without BOM as ANSI).

& (Join-Path $PSScriptRoot 'Play-Sound.ps1') -Names 'context compaction' -BeepCount 2
exit 0
