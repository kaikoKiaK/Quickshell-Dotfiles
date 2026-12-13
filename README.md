# Quickshell Dotfiles

A personal [Quickshell](https://quickshell.org/) desktop shell for Hyprland, built around a top bar, application launcher, notification center, lock screen, wallpaper manager, theme switcher, and a local AI chat panel.

This repository is my working `~/.config/quickshell/default` configuration. It is not a distro-agnostic package: a few paths and defaults are machine-specific and are called out in [Customization](#customization).

## Features

### Top bar

Per-monitor bar with:

- Clickable Hyprland workspaces.
- Monitor controls popout with DDC brightness, input switching, color temperature, and ambience sounds.
- Audio widget with volume, click-to-mute, scroll-to-adjust, and a media popout for players and application streams.
- Network status, CPU/RAM usage, and a system tray with full DBus menus.
- Clock that morphs into the current notification card.
- Power controls for lock, suspend, reboot, and poweroff.
- Toggle for the local AI chat panel.

### Launcher

- Application search by name or generic name.
- File search through `fd` (two or more characters).
- Inline calculator; results are copied with `wl-copy`.
- `:query` emoji search, copied with `wl-copy`.
- `>query` command palette with actions for theme toggling, color schemes, clipboard history, and settings.
- Color-scheme browser with palette previews.
- Searchable clipboard history (session only, kept in memory).
- Keybind browser that reads the Hyprland Lua keybind configuration.

### Panels and services

- **Notifications** – popups, queueing, DND, notification history, and a notification center.
- **Lock screen** – PAM authentication with password and fingerprint prompts when provided by PAM.
- **Wallpaper manager** – crossfaded wallpapers, a picker, next/previous/random controls, and a 30-minute random rotation.
- **Settings** – read-only browser for settings collected from the Hyprland Lua config.
- **AI chat** – local Ollama chat with streaming responses, code-block rendering, model selection, and optional speech-to-text.
- **Theming** – six palettes (`kaiko`, `nord`, `dracula`, `gruvbox`, `tokyo-night`, `one-dark`) with dark and light variants. The choice is persisted to `~/.config/quickshell/.theme-scheme`.

## Repository layout

```text
.
├── shell.qml                 # shell entry point, IPC handlers, per-screen setup
└── modules/
    ├── ai/                   # Ollama chat window and speech-to-text helper
    ├── bar/                  # top bar, widgets, popouts, scripts, assets
    ├── clipboard/            # in-memory clipboard history
    ├── launcher/             # application/file/emoji/command launcher
    ├── lockscreen/           # PAM-backed session lock
    ├── notification/         # notification server, popups, center
    ├── settings/             # read-only Hyprland settings browser
    ├── theme/                # palette catalog and theme tokens
    └── wallpaperChanger/     # wallpaper layer, manager, and picker
```

## Requirements

Tested with Quickshell `0.3.2` on Arch Linux and Hyprland (Wayland).

Required:

| Dependency | Used for |
| --- | --- |
| Quickshell + Qt 6 | Shell host |
| Hyprland | Workspaces, focus tracking, monitor actions |
| `JetBrainsMono Nerd Font` | Bar and UI glyphs |
| `fd` | Launcher file search |
| `lua` | Keybind and Hyprland settings readers |
| `curl` | Calendar weather (Open-Meteo) |
| `pactl` (PipeWire/PulseAudio) | Volume and audio streams |
| `playerctl` | Media playback controls |
| `ddcutil` | Monitor brightness and input switching |
| `hyprctl` + `hyprsunset` | Monitor color temperature |
| `paplay` + freedesktop sound theme | Notification and volume cues |
| `wl-clipboard` (`wl-copy`) | Copying calculator and emoji results |
| `xdg-utils` (`xdg-open`) | Opening files from the launcher |
| `top` (procps/procps-ng) + standard GNU tools (`awk`, `find`, `df`) | System monitor and helper scripts |

Optional:

- `ollama` and a pulled model for AI chat (the default model is set in `modules/ai/ChatWindow.qml`).
- `ffmpeg`, `parec` or `arecord`, and `whisper-cli`/`whisper` for speech-to-text.

### PAM configuration

The lock screen authenticates through `/etc/pam.d/quickshell-lock`. Create it with a configuration appropriate for your system. On Arch Linux, the setup used here is:

```text
# /etc/pam.d/quickshell-lock
auth    include    system-login
```

If this file is missing, the lock screen will not be able to authenticate.

## Setup

Clone the repository as the `default` Quickshell configuration:

```bash
git clone https://github.com/kaikoKiaK/Quickshell-Dotfiles.git ~/.config/quickshell/default
```

Then start it:

```bash
qs -c default
```

If you prefer to keep the repository elsewhere, symlink it into place instead:

```bash
git clone https://github.com/kaikoKiaK/Quickshell-Dotfiles.git ~/dotfiles/Quickshell-Dotfiles
ln -s ~/dotfiles/Quickshell-Dotfiles ~/.config/quickshell/default
```

Add `qs -c default` to your compositor's autostart so the shell launches with your session.

## Usage

### IPC commands

The shell exposes these Quickshell IPC targets. They can be bound to compositor keybinds or called from scripts:

```bash
qs ipc call toggleLauncher launch
qs ipc call settings toggle          # also: open, close
qs ipc call wallpaperPicker toggle   # also: handle, open, close
qs ipc call activateLockscreen handle
qs ipc call aiChat toggle
qs ipc call notifications toggle
qs ipc call emoji open
qs ipc call emoji search "thumbs up"
```

Use `qs ipc show` to list the targets available from the running instance.

### Bar interactions

| Element | Action |
| --- | --- |
| Clock (left click) | Open/close the calendar |
| Clock (right click) | Open/close the notification center |
| Clock (while a notification is shown) | Dismiss the current notification |
| Volume icon | Click to mute, scroll to change volume, hover for media popout |
| Monitor icon | Hover or click for monitor controls |
| CPU/RAM widget | Open the system monitor popout |
| AI robot icon | Open/close the AI chat |
| System tray icon | Left click activates, right click opens the menu, middle click secondary-activates, wheel scrolls |
| Power controls | Lock, suspend, reboot, or power off |

### Launcher modes

| Input | Mode |
| --- | --- |
| Plain text | Applications, files, and calculator results |
| `:query` | Emoji search |
| `>query` | Command palette |

## Customization

These values are currently tailored to this machine:

| What | Where |
| --- | --- |
| Wallpaper directory (default `/home/kaiko/wallpapers`) | `modules/wallpaperChanger/WallpaperManager.qml` |
| Weather location (latitude, longitude, timezone) | `modules/bar/popouts/calendar/CalendarPopout.qml` |
| Audio helper script paths | `modules/bar/components/AudioWidget.qml` |
| Default Ollama model and endpoint | `modules/ai/ChatWindow.qml` |
| Whisper model path | `modules/ai/speech.sh` (`WHISPER_MODEL` environment variable or default search paths) |
| Hyprland settings source | `modules/settings/HyprSettings.qml` (`~/.config/hypr/hyprland.lua`) |
| Keybind source | `modules/launcher/scripts/get-keybinds.lua` (`~/.config/hypr/config/keybinds.lua`) |
| PAM service name | `modules/lockscreen/LockContext.qml` (`quickshell-lock`) |
| Color schemes | `modules/theme/logic.js` |

The audio widget uses absolute `/home/kaiko/...` paths for three helper scripts. If you install the repository somewhere else, update those paths or replace them with `Quickshell.shellPath(...)`.

The `.qmlls.ini` file is a local QML language-server artifact. It may point at a per-user runtime path and can be regenerated or removed if your editor setup differs.

## Notes

- This is a personal dotfiles repo; adapt paths, layouts, and defaults to your own system.
- The shell targets Wayland/Hyprland and relies on Hyprland-specific services and dispatchers.
- Clipboard history and notification history are kept in memory only and do not persist across restarts.
- The vendored emoji dataset in `modules/launcher/emoji.json` originates from Noctalia (MIT).

## License

This project currently does not include a license file. If you plan to share or redistribute it, consider adding one.
