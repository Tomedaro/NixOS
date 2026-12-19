# Desktop: Hyprland and the Instrument shell

The Hyprland session, the Quickshell bar ("Instrument"), keyboard layouts,
window layouts and the shared theme. Paths are relative to
`modules/desktop/hyprland/` unless they start with `modules/`.

## Ownership

| Concern | Source |
| --- | --- |
| Compositor, portal, Mesa | `system.nix`. Mesa comes from the Hyprland input's nixpkgs; keep the three pins together. |
| User session config | `default.nix` (Home Manager), Lua in `lua/` (`binds.lua`, `rules.lua`, `settings.lua`, ...), generated `variables.lua` from `variables.nix` |
| Bar | `default.nix` imports the bar named by `workstation.desktop.bar`: `programs/quickshell` (default) or `programs/waybar` (minimal theme). Never run both. |
| Quickshell bar | `programs/quickshell/`: `shell.qml` entry point, `bar/` status modules, `components/`, `HyprlandState.qml`; `package.nix` builds the bar, preview, checks and trials; `Theme.qml.in` is rendered at build time |
| Keyboard layouts | `keyboard-policy.nix` (profiles, defaults, per-device variants), `keyboard.nix`, `scripts/keyboard.{nix,py}` (session controller); `bar/Keyboard{Status,Control}.qml` only display and select |
| Window placement | `lua/window-layouts.lua` (floating presets, size-preserving detach), `lua/workspace-layouts.lua` (per-workspace mode), `scripts/window-layouts.nix` (menu/CLI), `hyprtrizone.nix` + `hyprtrizone-compat.patch` + `layout-plugin.nix` (centered tiling plugin) |
| Shortcut help | `scripts/keybinds-yad.nix` is curated help text; the real bindings are in `lua/binds.lua` |
| Notifications, wallpaper | SwayNC and awww as Home Manager services; `wallpaper-restore.service` restores the saved wallpaper or the host default |
| Lock, idle | Hyprlock/PAM and Hypridle; the bar is not part of authentication |
| Theme values | `modules/themes/instrument.nix` for all apps; the Quickshell bar uses `modules/themes/amber-cathode.nix` (matches the Perseverance panel and Obsidian) with Instrument fonts and geometry |

## Design

A framed terminal workbench: warm near-black surfaces, ivory text, amber for
emphasis, 2 px borders and corners, 4/8 px gaps, opaque windows, no blur.
JetBrainsMono Nerd Font in shell and terminal, Noto Sans for application text.
Each application gets an adapter that maps the shared values into its own
format; there is no universal theme engine. Change colours in the theme
source files, not in per-app CSS. Status colours must stay distinct, and
warnings and errors are also distinguished by wording.

Decisions and what was rejected:

- **Layout:** Dwindle is the default. Centered tiling (hyprtrizone, pinned) is
  chosen per workspace: a 50% main column and two scrolling side columns with
  three visible rows. Pairing two windows in one row is opt-in for both
  (`instrument-pair` tag). Rejected: native Master (no independent side rows),
  hy3 (manual container trees), a custom Lua layout (resize/drop handling).
- **Floating presets** adapt omarchy-snap (MIT, attribution in
  `lua/window-layouts.lua`). No arrangement daemon; no automatic layout changes.
- **Specialist tools stay:** pavucontrol for audio, existing network and
  Bluetooth managers, SwayNC for notifications. Do not rebuild them in the bar.
- **GTK/Qt:** packaged Gruvbox GTK/Kvantum themes; no per-toolkit pixel matching.
- **Kitty:** opaque cathode palette, warmed ANSI colours, CRT shader
  (`modules/programs/terminal/kitty/shaders/instrument-crt.slang`, static
  single pass) on by default; Ctrl+Shift+F8 switches CRT/clean.
- **Spotify:** the user's TermSpot theme (`FdeoxAmber`), pinned; not restyled
  with Instrument colours.
- **Browser:** Zen profiles and website styles are untouched ([browser.md](browser.md)).

## Operating the session

| Action | How |
| --- | --- |
| Show/hide the bar | Ctrl+Escape |
| Bar service | `systemctl --user status\|restart instrument-bar.service` (stopping it does not start Waybar) |
| Arrange menu | Super+R, or the bar's Arrange action; CLI `instrument-arrange <action>` |
| Detach a tile at its current size / retile | Super+W |
| Power menu | Super+Backspace |
| Next keyboard layout | Super+Alt+N; click the bar indicator to choose, scroll over it to cycle |
| Keyboard controller | `instrument-keyboard next\|select <eurkey\|colemak\|us\|ukrainian>\|status\|watch`; recover with `systemctl --user restart instrument-keyboard.service` |
| Wallpaper | Super+Shift+W; the saved choice wins over the host default |

Keyboard layouts cycle EurKEY → Colemak-DH → US → Ukrainian. Colemak-DH is the
ortholinear variant on the Urchin keyboard and standard on the laptop; Caps
Lock is Backspace. `instrument-keyboard.service` owns the selection for all
keyboards and restores it after reloads; the bar shows `KB !` when it cannot.
Console and login layouts are separate (`workstation.localization`).

## Commands for changes

From the repository root, in the Hyprland session:

```sh
nix run .#instrument-check          # bar model tests with isolated fixtures
nix run .#instrument-preview        # component gallery, does not replace the bar
nix run .#instrument-layout-trial -- 15m   # load centered tiling temporarily
nix run .#instrument-trial -- 15m   # bar trial, only when Waybar is the selected bar
```

None of these activates a generation. Use `path:.#...` instead of `.#...` to
include untracked files.

The layout trial refuses to start if another trial, a retained recovery state
or a loaded hyprtrizone plugin exists. Stop it with
`systemctl --user stop instrument-layout-trial.service`; on stop or expiry it
restores workspace modes, pairing tags and shortcuts and unloads the plugin.
If recovery fails it keeps its state under `$XDG_RUNTIME_DIR` and prints a
retry command; run it in the same Hyprland session. It does not survive a
compositor crash.

## Known gaps and quirks

- `programs/quickshell/pipewire-virtual-source.patch` makes Quickshell 0.3.2
  recognise `Audio/Source/Virtual` (the EasyEffects microphone). Drop it when
  upstream handles that class, after running `instrument-check`.
- Hyprland startup deletes the cliphist database (`$XDG_CACHE_HOME/cliphist/db`):
  clipboard history does not survive a login. Intentional.
- The bar's CAVA visualiser is a passive PipeWire client
  (`pipewire/client.conf.d/90-cava-passive.conf`), so it does not keep an idle
  Bluetooth output awake.
- Not verified: physical monitor hotplug, lid-only use, suspend/resume, long
  idle, lock/unlock with authentication, portal file picker and screen sharing.
