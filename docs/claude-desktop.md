# Claude Desktop

Anthropic's Linux `.deb` with the claude-desktop-extra patch layer (theme,
Quick Entry, Hyprland Computer Use), built by `pkgs/claude-desktop` and
configured by `modules/programs/claude-desktop/`.

## Why claude-desktop-extra

All packagings repackage the same official `app.asar`; they differ in what
they add.

| Candidate | Adds | Status |
| --- | --- | --- |
| claude-desktop-extra | Build-time patches: themes, `--toggle` Quick Entry, Hyprland Computer Use (`wlroots-bridge`), Linux fixes | Selected (`provider = "extra"`) |
| llm-agents `claude-desktop` | Unmodified `.deb` in an FHS env | Fallback (`provider = "official"`) |
| danielbodart, aaddrick, NickyTope packagings | Unmodified `.deb` or non-Debian formats | Rejected: nothing beyond the fallback |

Switch to `provider = "official"` if Extra stops tracking upstream, a patch
breaks a native feature, or Anthropic ships theming and wlroots Computer Use.

## Files

| Concern | Owner |
| --- | --- |
| Source pin | `flake.nix` input `claude-desktop-extra` (`flake = false`) |
| Package | `pkgs/claude-desktop/default.nix`: upstream's `packaging/nix/package.nix` plus overrides below |
| Home Manager module | `modules/programs/claude-desktop/default.nix` (package, theme file, Hyprland binds) |
| System module | `modules/programs/claude-desktop/system.nix` (`programs.nix-ld` for the app-downloaded Claude Code engine) |
| Theme | `theme.nix`, derived from `modules/themes/instrument.nix` |
| Selection | `users/daniil/claude-desktop.nix` |
| Mutable state | `~/.config/Claude/` (chats, Extra settings, Claude Code engine; sign-in in GNOME Keyring). Never in Git. |

Package overrides and when to drop them:

- Electron: the `.deb` expects Electron 45; Extra's flake uses 44. The package
  passes `electron_45` and fails the build if the tarball's Electron major
  differs (minor updates pass). Drop it once upstream picks the right major.
- Optional `callPackage` arguments (Spectacle, ydotool, GJS, ImageMagick,
  nodejs, `claude-code`) are set to `null` (closure 3.1 → 2.8 GiB). Drop the
  `null`s if upstream defaults them to `null`.

## Options (`programs.claude-desktop`)

| Option | Default | Effect |
| --- | --- | --- |
| `provider` | `"extra"` | `"official"`: unmodified `.deb` |
| `computerUse` | `false` | `false` removes the Computer Use bridges from the package |
| `theme` | `provider == "extra"` | Writes `themes.d/instrument.json` |
| `hyprland.enable` | from the desktop | Lua binds in `hypr/claude-desktop.lua` |
| `hyprland.focusShortcut` | `SUPER + SHIFT + C` | Focus, or start/raise from the tray |
| `hyprland.quickEntryShortcut` | `CONTROL + ALT + space` | `claude-desktop --toggle`; `null` disables |

The theme is dark only. Select it once in the app (Ctrl+Shift+T → Instrument,
with Appearance set to Dark); the choice lives in the app's own settings file.
Palette changes in `instrument.nix` reach the running app through Extra's
file watcher.

## Update

```sh
nix flake update claude-desktop-extra
git diff flake.lock   # review upstream changes between the two revisions
nix build --no-link .#nixosConfigurations.Singularity.config.system.build.toplevel
```

If the build stops with `app expects Electron N`, change `electron_45` to
`electron_N` in `pkgs/claude-desktop/default.nix`. The fallback provider moves
with `nix flake update llm-agents`. The app has no self-updater on Linux.

## Disable and roll back

Theme, Quick Entry and Computer Use are independent options. `enable = false`
removes the package, theme and binds but leaves `~/.config/Claude`.

## Security

- Extra's tarball is built by its GitHub CI, which verifies Anthropic's APT
  signature before patching; the trust boundary is patrickjaja's repository
  and CI. Review the lock diff on every update.
- The Electron sandbox stays on; no `--no-sandbox`.
- Extra adds an hourly GitHub releases check. Its custom-model providers are
  off; they would bill API keys, not the subscription.
- No services, autostart, TPM or KVM rules. The only system change is nix-ld.

## Behaviour on Hyprland

Native Wayland, class `com.anthropic.Claude`, tiled. Closing keeps it in the
tray; Super+Shift+C brings it back. hyprwhspr cannot paste into it: the app
ignores wtype's Ctrl+V. Use Claude's own microphone input.

| Capability | Here |
| --- | --- |
| Cowork in a local VM | Prerequisites present (QEMU from libvirtd, virtiofsd, OVMF, user in `kvm`); no task run yet |
| Cowork in the cloud / Dispatch | Untested |
| Local Computer Use | Off (`computerUse = false`); `true` enables `wlroots-bridge` on the live session |
| Computer Use started from the cloud | Impossible: needs a TPM device key; no `/dev/tpmrm0` |

Extra's headless Sway display for background Computer Use is not enabled: it
runs a compositor, browser and keyring from boot and is experimental.

## Extensions

Use the app's own mechanisms; none needs package changes. Skills, plugins and
mods go in `~/.claude/`. MCP servers for Chat/Cowork go in
`~/.config/Claude/claude_desktop_config.json` (quit the app before editing; it
rewrites the file). Prefer Extra's Custom Shortcuts over new `app.asar` patches.

## Verified

Chat, history, model picker, uploads and downloads, the Code tab, Quick Entry,
microphone, notifications, the focus shortcut, sign-in persistence and the
theme. Not tested: MCP servers, plugins, running a Cowork task.
