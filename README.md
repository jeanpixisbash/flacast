# flacast

> **Play your phone's music library on your Linux desktop.** No cables, no re-downloading,
> no media server — if you already use KDE Connect, you already have everything.

`flacast` mounts your phone's storage over KDE Connect's SFTP plugin and streams it into
[mpv](https://mpv.io), with a fuzzy picker ([fzf](https://github.com/junegunn/fzf)) that
reopens every time playback ends. One command per *session*, not per song.

```text
┌──────────────────────────────────────────────────────────────┐
│  your phone (FLAC library)                                   │
│        │  KDE Connect (SFTP, Wi-Fi)                          │
│        ▼                                                     │
│  flacast ──► fzf picker ──► mpv                              │
│  "canser❮ enter ❯"   ▸ streaming  •  library stays on phone  │
└──────────────────────────────────────────────────────────────┘
```

## Why

Your music lives on your phone. Your good speakers live on your computer. flacast bridges
them with zero copies: the audio streams over your LAN straight from the phone's storage.

- **FLAC? Yes.** mpv decodes FLAC natively — lossless goes in, lossless comes out.
- **No re-downloading.** Nothing is copied; mpv reads the files over the network.
- **Continuous.** When your selection ends, the picker reopens instantly from cache
  (the library listing is cached, not re-scanned).
- **Radio mode.** `--radio` keeps the music going with random tracks after your picks.

## Requirements

- Linux (Wayland or X11)
- [KDE Connect](https://kdeconnect.kde.org/) installed **and paired** (phone app + desktop)
- `mpv`, `fzf`, `gdbus` (glib2), coreutils

## Install

```bash
git clone https://github.com/jeanpixisbash/flacast
cd flacast
./install.sh
```

The installer checks dependencies and copies the script to `~/.local/bin` (no sudo).

## Usage

```bash
flacast                 # interactive picker (default)
flacast --radio         # picker + endless random tail after your picks
flacast --all           # play the whole phone library
flacast --shuffle       # random order (alone or combined)
flacast --refresh       # re-scan the phone (run after adding music)
flacast --unmount       # release the phone
```

| Context | Keys |
|---|---|
| Picker | type to filter · **TAB** add to selection · **ENTER** play · **ESC** quit |
| mpv | **SPACE** pause · **<**/**>** prev/next · **q** quit |

When you quit, flacast reminds you the phone is still mounted and offers to unmount it
right there.

## How it works

1. Finds a reachable paired device with `kdeconnect-cli`.
2. Mounts it with the KDE Connect SFTP plugin (D-Bus `org.kde.kdeconnect.device.sftp`).
3. Caches the library listing at `~/.cache/flacast/library.list`.
4. Builds an m3u of your picks and hands it to `mpv --playlist`.

Some desktop sessions start apps on an ephemeral D-Bus (`dbus-launch`), where KDE Connect
is not visible. flacast detects that and retries on the systemd user bus automatically.

## Troubleshooting

| Symptom | Fix |
|---|---|
| *"no reachable phone found"* | open the KDE Connect app on the phone (Android kills it in the background); check both devices are on the same network |
| *"music folder not found"* | your phone keeps music elsewhere → `export FLACAST_PHONE_MUSIC_DIR="storage/emulated/0/Your/Music"` |
| phone paired but nothing lists | on some firewalls, allow UDP/TCP `1714:1764` (`sudo ufw allow 1714:1764/tcp && sudo ufw allow 1714:1764/udp`) |
| stale library | `flacast --refresh` |

## Roadmap

- [ ] **v2 — full-screen TUI** (Textual, in the spirit of
      [spotify-tui](https://github.com/Rigellute/spotify-tui)): now-playing panel,
      artist/album browsing, vim-style keys.
- [ ] Live queue: append picks to a running mpv via its IPC socket.
- [ ] USB/MTP fallback for users without KDE Connect.
- [ ] `--copy` mode: sync the library to local disk instead of streaming.

## AI assistance

flacast is developed with the help of an AI coding agent (OpenCode) under human
direction: the idea, the design decisions, testing on real hardware and every
release are human-approved. The codebase is deliberately small and auditable —
one bash script plus a stub-based test suite. AI-assisted contributions are
welcome, but please disclose their use in your pull request; commits made with
AI help carry an `Assisted-by:` trailer.

## Español (resumen)

`flacast` reproduce la música de tu celular en tu PC **sin volver a descargarla**: la
transmite por KDE Connect (SFTP) directo a mpv. FLAC nativo, selector difuso con `fzf`,
y un modo `--radio` que sigue sonando solo. Requiere KDE Connect emparejado, `mpv` y
`fzf`. Instalación a nivel de usuario, sin sudo.

> Transparencia: el proyecto se desarrolla con ayuda de un agente de IA bajo dirección
> humana — la idea, las decisiones de diseño, las pruebas en hardware real y cada
> release son aprobadas por una persona. Las contribuciones con IA son bienvenidas si
> se declaran en el PR.

## License

[MIT](LICENSE) — © 2026 Jean Pierre Trujillo Wilches
