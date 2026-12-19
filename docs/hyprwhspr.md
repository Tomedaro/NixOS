# hyprwhspr dictation

Local speech-to-text (Qwen3-ASR 0.6B, CPU, 4 threads) that types into the
focused window. Settings: `users/daniil/hyprwhspr.nix`. Package, generated
JSON, user service and Hyprland binds: `modules/programs/hyprwhspr/default.nix`.
Package overrides: `pkgs/hyprwhspr` (Qwen variant, wtype ≥ 0.5,
`sensitive-clipboard.patch`, `layout-safe-paste.patch`). Upstream v1.57.0 is
pinned by commit in `flake.nix` to keep its tested Python dependency set.

## Controls

| Chord | Action |
| --- | --- |
| Super+C | Start/stop dictation |
| Super+Ctrl+C | Cancel recording or processing |
| Super+Alt+C | Open editor |
| Super+Ctrl+Shift+C | Colour picker |

The binds are compositor-owned Lua and stay reserved when the service is stopped.

```sh
systemctl --user start|stop|restart hyprwhspr.service
hyprwhspr record status|cancel|clear-last
```

`autostart = true` starts it with the graphical session (the module default
is `false`).

## Rules

- Change settings in `users/daniil/hyprwhspr.nix`; the JSON in `~/.config` is
  generated. Settings land in the world-readable Nix store: no credentials or
  private text.
- Model files are user state outside Git and the store; this module never
  downloads or deletes them.
- Keep off: auto-submit, transcription hooks, debug recordings, transcript
  preview in the pill. Service output is discarded because upstream can log
  recognised text. Stopping kills the whole process group.
- `hyprwhspr validate` reports an old ydotool and "failure" with exit 0: its
  version detection assumes Debian-style package managers. Paste uses wtype.
  Ignore it and its installation advice.

## Known limits

Paste works in Firefox and Zen. Claude Desktop ignores wtype's Ctrl+V.
Telegram, Anki, Kitty/Neovim, suspend/resume and recognition accuracy are not
verified. Clipboard history tools must honour the sensitive-clipboard hint;
others will record dictated text.
