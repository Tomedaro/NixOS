# Claude Desktop

## Decision — 2026-11-29

Anthropic ships an official Linux beta (`.deb`, signed APT repo, key
`31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE`). Every candidate now repackages
that same `app.asar`; they differ only in what they add.

| Candidate | What it adds | Why not the default |
| --- | --- | --- |
| **claude-desktop-extra** (selected) | 78 build-time `app.asar` patches: theme engine, `--toggle` Quick Entry, Hyprland Computer Use (`wlroots-bridge`), Linux fixes (tool paths, Cowork firmware, keep-awake inhibitor) | — |
| llm-agents `claude-desktop` (fallback) | Unmodified `.deb` in an FHS env, Anthropic's own Electron; already a pinned input | No theming, no Quick Entry toggle, no Hyprland Computer Use |
| danielbodart/claude-desktop | Unmodified `.deb`, signature-derived pins, slim QEMU | Equivalent to the fallback; a new input for no added capability |
| aaddrick/claude-desktop-debian | Launcher + 5 patches; serves RPM/AppImage | Its value is non-Debian formats; nothing for Hyprland |
| NickyTope/claude-desktop-nix | Unmodified `.deb` + nix-ld/OVMF module | Unpinned-by-signature, single maintainer, nothing beyond the fallback |

Extra was chosen for the only meaningful Linux gaps (theme, Quick Entry,
Computer Use) after verifying two problems in its Nix packaging, both fixed
here rather than forked:

- Its flake runs the app on nixpkgs **Electron 44**; Anthropic's 6.28899.6
  `.deb` ships **Electron 45.3.3** (upstream rev `e9114e9`, no issue filed
  yet). `pkgs/claude-desktop` passes `electron_45` and fails the build if the
  tarball's recorded Electron **major** differs. Minor/patch updates of
  `electron_45` (e.g. 45.3.4 here) pass; only a major change — new Node ABI and
  Chromium branch — is rejected (tested: `electron_44` fails the build).
- `callPackage` auto-filled optional arguments (Spectacle, ydotool, GJS,
  ImageMagick, nodejs, nixpkgs `claude-code`). They are set to `null`
  (closure 3.1 → 2.8 GiB, most of it QEMU shared with libvirtd).

`pkgs/claude-desktop` is only these overrides on upstream's own
`packaging/nix/package.nix`, plus the optional bridge removal. Drop the
Electron override once upstream's expression selects the `.deb`'s Electron
major itself; keep the major check while any nixpkgs Electron is substituted.
Drop the `null`s if upstream defaults those arguments to `null`.

Migrate to `provider = "official"` (or an Anthropic-published Nix package) if
Extra stops tracking upstream promptly, a patch breaks native features, or
Anthropic ships theming/Computer Use for wlroots. Nothing else changes.

## Layout

| Concern | Owner |
| --- | --- |
| Source pin | `flake.nix` input `claude-desktop-extra` (`flake = false`, locked rev) |
| Package construction | `pkgs/claude-desktop/default.nix` (Electron major, optional args, Computer Use bridges) |
| Module | `modules/programs/claude-desktop/` (Home Manager: package, theme file, Hyprland binds; `system.nix`: nix-ld for the app-managed Claude Code engine) |
| Theme | `theme.nix` derives every token from `modules/themes/instrument.nix` |
| Personal selection | `users/daniil/claude-desktop.nix` |
| Mutable state | `~/.config/Claude/` (sign-in in GNOME Keyring, chats, Extra's `claude-desktop-extra.json`, the app-managed Claude Code engine) — never in Git |

## Options (`programs.claude-desktop`)

| Option | Default | Effect |
| --- | --- | --- |
| `provider` | `"extra"` | `"official"`: unmodified `.deb` from llm-agents.nix |
| `computerUse` | `false` | Keeps Extra's Computer Use bridges; off removes them from the package, so no computer tools are offered |
| `theme` | `provider == "extra"` | Writes the generated `themes.d/instrument.json` (a directory the app reads but never writes) |
| `hyprland.enable` | set from the desktop selection | Lua binds in `hypr/claude-desktop.lua` |
| `hyprland.focusShortcut` | `SUPER + SHIFT + C` | Focus the window; otherwise start or raise it from the tray |
| `hyprland.quickEntryShortcut` | `CONTROL + ALT + space` (Extra) | `claude-desktop --toggle`; `null` disables |

The theme is dark-only (light mode keeps Claude's palette): Instrument
surfaces/text, amber accent, Noto Sans chat font, JetBrains Mono for code, no
backdrop, transparency or custom spinner. Set Claude's Appearance to Dark.
Select it once with Ctrl+Shift+T → Instrument (or Settings → Extra →
Themes); that choice lives in the app-owned, writable
`claude-desktop-extra.jsonc` with the other preferences. Palette changes in
`instrument.nix` reach the running app through Extra's file watcher. With
`theme = false` the file disappears and a still-selected "instrument" falls
back to Claude's palette.

## Updating

```sh
nix flake update claude-desktop-extra
git diff flake.lock   # then review upstream: git log/CHANGELOG between the two revs
nix build .#nixosConfigurations.Singularity.config.system.build.toplevel
```

If the build stops with `app expects Electron N`, change `electron_45` in
`pkgs/claude-desktop/default.nix` to `electron_N`. The fallback provider moves
with `nix flake update llm-agents`. The app has no self-updater on Linux;
Extra's "Update available" notice only reads GitHub releases. The Code tab's
Claude Code engine is downloaded and version-pinned by the app itself; it is a
generic glibc binary, so `system.nix` enables `programs.nix-ld` (default
libraries) to give it the FHS loader.

## Disabling and rollback

- Theme / Quick Entry / Computer Use: the options above; each is independent.
- Patch layer: `provider = "official"`.
- Whole app: `enable = false` removes the package, theme files and binds;
  `~/.config/Claude` is left untouched (delete it for a clean slate).
- Rollback: previous generation (`nixos-rebuild switch --rollback` or boot
  menu); app state is version-tolerant across Chromium upgrades.

## Security notes

- Extra's Nix package fetches a CI-built tarball from its GitHub release
  (hash-pinned in the locked source); CI verifies Anthropic's APT signature
  before patching. Trust boundary: patrickjaja's repository and CI, running
  inside the signed-in app. Updates are explicit; review the diff.
- Electron sandbox stays on (user-namespace sandbox; no `--no-sandbox`).
- Network added by Extra: an hourly GitHub releases check replacing the APT
  poll; opt-in custom-model providers (off; would bill API keys, not the
  subscription). Leave Settings → Extra → Models/Deployment unused unless
  intended.
- No TPM or KVM udev rules, no background services, no autostart. The only
  system-level change is `programs.nix-ld.enable`.

## Hyprland behaviour

Native Wayland, `class = com.anthropic.Claude`, tiled like any window (no
rules needed). Closing the window keeps the app in the tray (upstream
behaviour); `Super+Shift+C` brings it back. Notifications go through the
session's notification daemon, file dialogs through xdg-desktop-portal(-gtk),
`claude://` sign-in callbacks through the packaged desktop entry, sign-in
persistence through GNOME Keyring. Use Claude's built-in microphone input.
hyprwhspr does not paste into Claude: its wtype Ctrl+V (and Ctrl+A) is ignored
by the app, while plain wtype typing, wtype Shift+Insert and Hyprland
`send_shortcut` Ctrl+V work, and the same wtype Ctrl+V works in Chrome and a
bare Electron 45 with Claude's flags. Not pursued.

## Computer Use and Cowork

Four separate things, often conflated:

| Capability | What it is | Here |
| --- | --- | --- |
| Cowork (local VM) | Agentic tasks in a QEMU/KVM VM with access to granted folders; no screen or input control | Available: wrapper supplies QEMU (libvirtd's store path), virtiofsd, OVMF; you are in `kvm`, `/dev/vhost-vsock` exists |
| Cowork (cloud) / Dispatch | Tasks run on Anthropic's side, file/command tools reach this machine | Documented as needing no KVM; depends on your plan (untested) |
| Local Computer Use | Claude sees the screen and drives pointer/keyboard, from a Code session or local Cowork task started here | Off: `computerUse = false` removes the bridges. `true` enables `wlroots-bridge` on the live Hyprland session (per-app approval, per-window screenshots, glow) |
| Cloud-initiated Computer Use | Cloud Cowork / Dispatch controlling this desktop remotely | Impossible here regardless of `computerUse`: needs a TPM device key and this host has no `/dev/tpmrm0` |

A separate headless Sway display (Extra's NixOS `backgroundDisplay` module)
would let you keep working during local Computer Use, but runs a persistent
compositor, browser and keyring from boot and is marked experimental;
Hyprland itself cannot be the headless target. Not enabled.

## Extension points (not implemented)

Use official mechanisms; none needs changes to this package:

- **Skills / plugins / mods** (`~/.claude/`, `claude plugin install`): load in the
  Desktop Code tab (mods from Claude Code 2.1.286). OMP handoff, research
  navigation and session management belong here.
- **MCP servers**: `~/.config/Claude/claude_desktop_config.json` (Chat/Cowork),
  `~/.claude.json` / plugins (Code). Mnemosyne capture and Obsidian access fit
  as local MCP servers. The app rewrites its config while running; if made
  declarative, generate only the `mcpServers` content and quit the app first.
- **Conversation export / keyboard actions**: Extra's Custom Shortcuts
  (Settings → Extra) or a mod; avoid new `app.asar` patches.

## Validation — 2026-11-29

Verified locally (unsigned-in profile):

- Package builds against this flake's nixpkgs with Electron 45.3.4; Extra's
  RPATH/interpreter tripwires pass; Computer Use on/off variants differ only
  in the four bridges.
- Launch on native Wayland (`--ozone-platform=wayland`, sandbox on); class
  `com.anthropic.Claude`; ~1.4 GiB summed RSS at the login screen.
- With bridges removed: "computer tools not announced"; theme loaded from
  `themes.d` (`applied 'instrument'`, font override, customCss);
  `--reload-theme` OK.
- Close → tray (processes stay); second launch raises the window and exits 0.
- Hyprland: both binds registered (`hyprctl binds`); `hl.get_window` /
  `hl.focus` launch-or-focus logic exercised live.
- Official provider and `enable = false` evaluate with no assertions and no
  leftover files/binds.

Signed in (Pro), after activation:

- Pass (reported or logged): chat and history, model picker, artifact
  download, file upload through the portal dialog, Code tab session
  (after enabling nix-ld), Quick Entry, microphone, notifications,
  `Super+Shift+C` focus incl. from tray, sign-in kept across quit/relaunch,
  Instrument theme selected via the writable picker and kept across restart.
- Idle while signed in: 1.06 GiB PSS over 12 processes, 0.57 % of one core
  over 90 s. MangoHud maps only into the GPU process (0.04 %); left alone.
- Cowork: all local VM prerequisites report OK in Settings → Extra → Cowork
  (Linux); Cowork is a mode inside the Claude (chat) tab, not a separate tab.
  A Cowork task was not run.
- Not tested: MCP servers, extensions/plugins, Cowork task execution.
