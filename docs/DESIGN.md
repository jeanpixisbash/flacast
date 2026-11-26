# flacast — Design

## Problem

People keep their real music library on their phone (often FLAC downloaded once).
When they sit at their Linux desktop, the options are bad: re-download everything,
copy files over MTP, or set up a media server. KDE Connect is already installed on
most of those phones and desktops and exposes the phone's storage over SFTP —
nobody has wired it to a music player with a terminal UI.

## Solution (v1)

`flacast`: a single bash script, user-level install, no daemon.

1. Finds a reachable, paired phone via `kdeconnect-cli` (falls back to the systemd
   user bus when the session runs on a foreign D-Bus, e.g. `dbus-launch` sessions).
2. Mounts the phone's storage with the KDE Connect SFTP plugin (D-Bus:
   `org.kde.kdeconnect.device.sftp` → `mountAndWait` / `mountPoint`).
3. Caches the library listing (`~/.cache/flacast/library.list`) so the picker
   opens instantly on every run; `--refresh` rebuilds it.
4. Plays with mpv (native FLAC support).

### The two user-approved behaviors (2026-11-26)

- **Picker loop (A):** selection finishes → the fzf picker reopens instantly.
  ESC in the picker ends the session. You type one command per *session*, not per song.
- **Radio mode (B, `--radio`):** after the hand-picked tracks, 20 random unique
  tracks from the library are appended, so playback never dead-ends. Picks are
  never repeated by the tail.

Deferred (v2 ideas): live queue via mpv IPC (`loadfile append-play`), a Textual
full-screen TUI in the spirit of spotify-tui, album/artist browsing, `--copy` mode
using plain USB MTP for users without KDE Connect.

## Non-goals (v1)

- No tag parsing / library metadata (filenames only).
- No writing to the phone.
- No media server, no streaming outside the LAN.
- No sudo, no compiled dependencies.

## Testing

`tests/smoke_test.sh` runs the real script against stub `kdeconnect-cli`, `gdbus`,
`fzf` and `mpv` (test doubles in `tests/stub/bin`), asserting: happy path, missing
device, ESC abort, radio dedup, cache refresh. Real-device verification is manual
and bounded (`timeout` + `--ao=null`).
