# Instrument shell — operating baseline

This document describes the source contract and dated runtime observations. Deployment evidence applies to the recorded closure, not automatically to later working-tree changes. For design rationale and alternatives see [DECISIONS.md](DECISIONS.md). For permanent deployment and recovery use [Singularity safe updates](../singularity-safe-updates.md).

## Status and boundaries

- Singularity selects Instrument's Quickshell bar by default. `instrument-bar.service` starts with and stops with the graphical session; the login hook requests the same idempotent service, not another bar process. Waybar remains an explicit alternative, not an automatic fallback. Notifications, wallpaper, audio, lock and portals retain their existing service owners. The packaged gallery is a normal window, not a replacement bar.
- Configuration in the repository is authoritative; generated Home Manager files under `~/.config` are outputs, not durable edit points. The checkout can contain unrelated user changes. A system build or activation includes the complete selected working tree, not just the desktop changes. Do not reset user changes or change profiles, pins, graphics or known-good roots as part of a preview.
- The Quickshell bar uses `modules/themes/amber-cathode.nix`; other desktop adapters retain the shared Instrument values in `modules/themes/instrument.nix`. The pinned Hyprland compositor, matching portal and Intel Mesa cohort remain coupled; see `modules/desktop/hyprland/system.nix`. Browser profile adoption remains separate; see [browser ownership](../browser-ownership.md).
- A build, a retained closure, a boot selection and an active generation are different things. A GC root is not proof of a bootable entry or tested recovery. Preserve previous working generations and follow the current safe-updates procedure for live switching and rollback.

The Instrument bar's CAVA monitor is configured as a passive PipeWire client
stream: it follows playback without keeping an idle Bluetooth output active.
Home Manager will own `pipewire/client.conf.d/90-cava-passive.conf` after the
next switch; restarting the bar's CAVA process applies changes. This does not
control headset multipoint policy or release streams held active by other apps.

The current source binds `Super+Shift+U` to
`sysup`, which updates floating inputs and switches live in one operation;
positional input names select a subset. It backs up an existing lockfile before
NH, never automatically restores it on failure, and leaves source-pinned
inputs unchanged. There is no clean-tree gate.

## Shortcut restoration — 2026-11-24

- Restored the shortcut names from before `2ece2387`: `Super+T/E/F` launches terminal/files/browser; HJKL controls focus and, with modifiers, resizing and movement. Rebuild uses `Super+U`; the newer updater uses `Super+Shift+U`.
- The displaced Colemak-position translation and matching help are archived verbatim in `modules/desktop/hyprland/archive/2026-11-24-colemak-shortcuts/`. These snapshots are not imported by the active configuration.
- The synchronized layout controller, direct chooser, wheel switching, hardware-specific Colemak variants and `Super+Alt+N` layout shortcut are unchanged.
- Activated through the normal rebuild into `/nix/store/9g3jlycmyqj128arwqjn4c1v4ls8bwq8-nixos-system-Singularity-26.11.20261121.2786a2a`, with exit status 0 and successful Home Manager activation. Live registrations show T/E/F, HJKL, U/Shift+U and Alt+N as intended; the deployed Lua matches the repository, Hyprland reports no configuration errors, and the restored shortcut help was visually verified.

## One-key updater — 2026-11-23

- The complete update workflow updated inputs, built, displayed the package diff and switched successfully through its native terminal, exiting with status 0. The running system and boot-default profile both resolve to `/nix/store/7knrznbsxyj46j259xh4xkwqnx3kbj4p-nixos-system-Singularity-26.11.20261121.2786a2a`.
- The installed `sysup --help` exposes the updater, and Hyprland has one registered `Super+Shift+I` binding. Home Manager is active with result `success` and exit status 0; Hyprland configuration errors are empty. The new kernel requires a subsequent reboot; no reboot was performed.
- Eight maintenance regressions passed, covering failure propagation, failed Home Manager activation, concurrent-operation exclusion, option-like input rejection, verbatim dirty-lock backups and preservation of externally changed lockfiles on failure.

## Rebuild workflow — 2026-11-23

- `Super+I` and `rebuild` now build and live-switch `~/NixOS` through NH, with a package diff and normal terminal authentication. There is no separate staging or mark-good ceremony, formatting/full-suite gate, clean-tree requirement, custom free-space threshold, automatic input update, or cleanup. Existing recovery generations and roots were not removed.
- The wrapper refused concurrent maintenance operations, propagated NH failures, checked Home Manager activation before reporting success, and reloaded/checked the current Hyprland configuration. At the time dependency updates were separate; current guidance, optional validation and normal rollback are documented in [updates and recovery](../singularity-safe-updates.md).
- The complete system built and switched successfully through the native terminal. `/run/current-system` and the system profile resolve to `/nix/store/a2pnyih1j4bpp62vxvyc65qkn53djj0w-nixos-system-Singularity-26.11.20261107.f4a03c0`; the installed `rebuild --help` exposes the new workflow. Home Manager exited successfully and Hyprland configuration errors were empty. No reboot was performed.
- Three isolated regressions passed: NH failure propagation, rejection of a failed Home Manager activation even after NH reports success, and concurrent-operation exclusion. A deliberately broken disposable flake also failed through real NH without activation. An initial nonterminal authorization attempt failed and was reported as a failure; normal terminal authentication completed the switch. No authentication policy was weakened.

## Keyboard layouts — 2026-11-22

- One flat list: **EurKEY → Colemak-DH → US QWERTY → Ukrainian → EurKEY**. `Super+Alt+N` advances once; clicking the keyboard indicator opens direct selection. Over the indicator, wheel down selects the next layout and wheel up selects the previous, wrapping at either end. Rapid notches are retained while a selection is in flight; high-resolution scrolling accumulates to a full notch. There are no separate language modes or Latin preferences. Selecting a layout closes the chooser. Escape or an outside click dismisses it without selecting.
- `workstation.keyboard` is the typed policy. Defaults live in `modules/desktop/hyprland/keyboard-policy.nix`: ordered `profiles`, `defaultProfile`, `capsOptions`, `shortcut`, and per-device variant overrides. Home Manager generates `hypr/keyboard.lua` from this policy. Colemak-DH remains Ortholinear on Urchin and standard on the laptop; Caps Lock remains Backspace. The console/login XKB configuration remains separately declared under `workstation.localization`.
- `instrument-keyboard.service`, not the bar, owns one session layout selection. It selects absolute indices on all keyboards, validates configured maps and observed indices, serializes rapid commands, and restores the selected layout after a controller restart or configuration reload. A fresh compositor session uses the declared default. Layout events trigger reconciliation; a five-second discovery scan covers newly connected keyboards. A map mismatch is reported rather than switching an unrelated slot.
- The bar shows `EUR`, `DH`, `US`, or `UKR`; its tooltip spells out the layout. `KB !` means the controller is unavailable or a device could not synchronize. Device details are behind a disclosure, and normal switches do not produce notifications. The optional Waybar control uses the same controller.
- Commands after deployment: `instrument-keyboard next`, `instrument-keyboard select eurkey`, `instrument-keyboard select colemak`, `instrument-keyboard select us`, `instrument-keyboard select ukrainian`, and `instrument-keyboard status`. `watch` streams confirmed snapshots. Recover the service with `systemctl --user restart instrument-keyboard.service`. The CLI is also exposed through `nix run --no-update-lock-file --no-write-lock-file path:.#instrument-keyboard -- status`.
- Verification builds only the keyboard package, generated configuration/service, and bar. This does not activate the full host or stage a boot generation. Permanent deployment still follows the safe-updates procedure; do not mistake a temporary live review for reboot persistence.
- Verified the scoped Nix build and eight deterministic keyboard regressions. Live review exercised the four-layout wrap, concurrent CLI advances, idempotent direct selection, controller restart persistence, operation with the bar stopped, automatic synchronization of a newly connected synthetic keyboard, all four global-shortcut transitions via synthetic key events, direct chooser selection, Tab/Enter, Escape, outside-click dismissal, and visible warning/recovery. Review services, synthetic input and captures were removed; the original bar and per-device selections were restored. No permanent activation, reboot, physical Urchin reconnect, native/XWayland text-entry comparison or authenticated lock/unlock is certified by this review.
- Wheel review exercised both directions and wrap boundaries on the actual bar, a seven-notch burst, fractional high-resolution input, and scrolling outside the indicator without a layout change. Colemak resolved to `colemak_dh_ortho` on Urchin and `colemak_dh` on the laptop; wheel selection uses the same device mapping as the shortcut and chooser. The scoped bar build passed, and the original session was restored after verification.
- Deployment recovery later on November 22: the user rebuilt, switched and rebooted into `/nix/store/jwaxxc2916z3rklmczg6qfq83bwqxm38-nixos-system-Singularity-26.11.20261107.f4a03c0`, but `home-manager-daniil.service` failed its collision check. `variables.lua`, `settings.lua` and `binds.lua` still pointed directly at old store outputs rather than through a Home Manager files generation; this blocked all new home configuration, including the keyboard unit and bar. Their original links and independent content copies were preserved in `~/.local/state/singularity/keyboard-activation-w3yze95u`, then the existing system Home Manager service was restarted successfully. No force-overwrite policy or second system build was needed. The three links are now Home Manager-owned; the installed keyboard and bar units are enabled and running. A config-only compositor reload completed without errors, direct Colemak selection synchronized every device (including Ortholinear on Urchin), and the deployed bar indicator was visually verified. A further reboot has not been exercised.

## Spotify restoration — 2026-11-08

- The user identified the original theme as [fdeox/termspot](https://github.com/fdeox/termspot). `modules/programs/media/spicetify/default.nix` now pins upstream commit `5b1ded9948009bbe32e4e6d05295114a339a600d` and its `FdeoxAmber` scheme. The replacement `text` theme, Instrument color/font overrides and obsolete license link were removed. TermSpot's CSS and theme JavaScript are packaged unchanged, and its MIT license is installed.
- The restored package built against the existing Spotify/Spicetify inputs. The authenticated application exposed the original `~/nav` / `~/library` framing, monochrome covers, live ASCII cover and progress bar. Its `:` terminal executed `help` and dismissed with Escape; the profile menu opened the original settings controls. Saved settings were not overwritten. Playback resumed on the same track at the saved position, with application volume preserved.
- Original Spotify preferences and both browser local-storage directories were backed up privately under `~/.local/state/singularity/spotify-before-termspot-zl3bn5x1`. The verification-only local debugging connection was released and Spotify was relaunched normally without a debugging port. An existing Beautiful Lyrics request failed DNS resolution during inspection; that extension was not changed as part of restoring the theme.
- The guarded full-system build first reported a formatting-only issue in the existing Kitty adapter. Only its module-argument formatting was corrected; terminal behavior was unchanged.
- The guarded full-system build passed and retained `/nix/store/59zl8331l5vs7icml917rqqyl5hn5z0v-nixos-system-Singularity-26.11.20261020.02c087f` at `~/.local/state/singularity/built-system`. Authenticated boot staging and live test activation succeeded: that exact closure now owns both `/run/current-system` and the next-boot system profile. The previous known-good generation and its boot-profile entry were preserved.
- Home Manager activation succeeded. The temporary runtime bar-service symlink was removed; the deployed `~/.config/systemd/user/instrument-bar.service` now runs one supervised process on both outputs with zero restarts. Post-activation checks exercised the installed centered-layout command, exact-position/size detachment and retiling, and bar hide/show without Waybar overlap. The installed Spotify package was reopened normally and its original TermSpot appearance reviewed; MPRIS responded with playback paused, without forcing playback. Disposable verification windows and captures were removed, and the original workspace selections and focus restored.
- The exact kernel, initrd, kernel modules, Hyprland binary, portal and both Mesa packages were unchanged. Wallpapers were preserved; neither service manager reported failed units, and compositor configuration errors were empty. No reboot or known-good promotion was performed; boot/login, authenticated lock/unlock and suspend/resume remain separate deployment checks.

## Centered workspace layout — 2026-11-08

- Centered tiling is implemented with upstream hyprtrizone revision `852853fca9308441669a096d0e749c34b003ed71`, built against the existing Hyprland `d50ca895` compiler/header dependency cohort. The local compatibility patch adapts moved APIs and numbered/named/special workspace identity; it does not update the compositor, portal or graphics pins.
- Dwindle remains the configured default. Arrange selects the layout per workspace. Centered mode starts with a 50% main share and independent scrolling sides, with three visible rows and pairing allowed only when both windows opt in. Empty sides do not enlarge the lone main. Explicitly putting several windows in the main region divides that region vertically; closing/detaching its last window allows upstream promotion of a side window.
- A normal tiled window detaches with its current content position and dimensions instead of recalling an older floating size. Fullscreen transitions remain native. The older half/quarter/third presets are still available and are explicitly labelled **Floating**, not confused with tiled side placement.
- The plugin built and loaded first in a separate compositor. Real windows on both physical outputs at 1× and 1.33× exercised stable center geometry, deliberate side placement, opt-in/opt-out pairing, exact-size detachment, retiling and return to Dwindle. Further checks covered a lone main after closing all sides, five side windows scrolling through three rows, tiled drag placement, main swap and close promotion. Actual Super+right-drag resized the main column on both displays. The real Arrange menu selected centered tiling and rendered with the existing theme.
- Manual stop and a one-second manager-enforced expiry unloaded the trial plugin and removed recovery state. Instrument's permanent bar kept PID `36482` and zero restarts throughout these checks. A failed recovery retained its runtime root; the corrected recovery restored the session and removed it. Hyprland encodes no configuration errors as `[""]`, which recovery now handles without accepting nonempty errors. All twelve packaged model regressions passed on the final run; an earlier isolated audio observer startup exceeded its five-second deadline before emitting model state.
- Complete declarative host evaluation resolved the new loader, workspace module and unchanged Hyprland package. The documented `path:.#instrument-layout-trial` entrypoint started the final fifteen-minute review. Invalid/unbounded durations were rejected before state creation; recovery attempted from the wrong session left the plugin and runtime root intact and printed the retry command, then correct-session stop recovered successfully. Disposable compositor processes, test windows, input clients and captures were removed; the original output workspace selections, focus and pointer were restored before the review.
- Those layout checks preceded the permanent deployment recorded above under Spotify restoration. The standalone layout trial does not restart the bar or alter the configured default. Trial stop restores prior workspace layout choices, pairing eligibility and deployed shortcuts, not a history of the window moves/resizes performed while trying it. Hardware shortcut input, physical hotplug, suspend/resume and boot persistence are not certified by these checks.

## Bar, menu and wallpaper promotion — 2026-11-07

- Source now selects Instrument as the normal bar and disables Waybar. The full candidate built and is retained at `~/.local/state/singularity/instrument-built-system`; kernel, initrd, kernel modules and Hyprland match the booted generation. All twelve packaged model regressions passed.
- The exact candidate bar unit is running through a runtime systemd link: one PID owns both real output panels with zero restarts. Waybar was stopped after the replacement was ready. Live `Ctrl+Escape` targets Instrument; hide/show removed and restored both panels without restarting or launching Waybar.
- The repaired native power menu was visually checked at 1× and 1.33×, on each focused monitor. Amber icons, labels and key hints rendered; Tab/Escape dismissal did not invoke a session action. The current-session shortcut uses the retained candidate's configuration, not temporary test files.
- The cathode wallpaper is displayed and saved on both outputs. Notification ownership is unchanged, compositor errors are empty, and disposable verification captures were removed.
- Permanent activation and next-boot staging are awaiting the user's private graphical sudo authentication. Runtime unit links and injected current-session shortcuts are not proof of reboot persistence. Complete the normal deployment before rebooting to use the new source selection.

## Earlier deployment, before bar promotion — 2026-11-07

- Activated and staged `/nix/store/pxdji7s2d95b5in2jkv5sbalngz6480m-nixos-system-Singularity-26.11.20261020.02c087f`. The user subsequently reported successful reboot and login. That generation selected Waybar; later bar promotion supersedes that selection.
- Home Manager activation succeeded. Reloaded the deployed compositor configuration and SwayNC styling. The deployed arrangement menu placed an owned terminal in the left half and restored it; the terminal and settled menu rendered with the shared theme. A real notification rendered through the existing SwayNC owner.
- Activation exposed a pre-existing `throttled` crash: its UPower system-bus dependency was absent. `modules/hardware/video/intel.nix` now enables UPower and orders/requires it for `throttled`. The corrected activation exited successfully; the live UPower interface responded, and `throttled` retained its PID with zero restarts across more than two former restart intervals. Neither service manager reported failed units.
- The kernel, initrd, kernel modules and Hyprland package were unchanged. The previous known-good generation remained protected. No reboot or known-good promotion was performed. Application-theme configuration was deployed, but already-running applications could need a restart; authenticated Spotify appearance and lock/unlock remained unverified at the time. Boot/login and device/session behavior needed separate checks.

## Ownership and source map

Paths below are relative to `modules/desktop/hyprland` unless otherwise stated.

| Concern | Source and responsibility |
|---|---|
| Bar choice | `default.nix` imports the selected bar via the existing choice registry. Host defaults are in `hosts/Singularity/variables.nix`. Waybar and Quickshell must not simultaneously own the desktop bars. |
| Quickshell | `programs/quickshell/package.nix` packages the launcher, IPC toggle, preview, isolated checks, bar/preset trial and standalone layout trial. `shell.qml` is the bar entrypoint; `preview.qml` and `gallery/Gallery.qml` provide the gallery. `Theme.qml.in` is generated from shared values. `components/` contains shared controls and hover help. |
| Bar state | `HyprlandState.qml` adapts compositor events; `bar/` contains audio, media, connectivity, system and privacy status. Existing PipeWire, MPRIS, NetworkManager and BlueZ remain service owners. Idle-inhibition request state is shared across output panels and resets when the bar hides; malformed or unavailable SwayNC subscription state is displayed as unavailable. Advanced audio opens pavucontrol rather than implementing another mixer; detached application launches use a user application scope. |
| Keyboard layouts | `keyboard-policy.nix`, `keyboard.nix` and `scripts/keyboard.{nix,py}` own policy, generated configuration and the bar-independent session controller. `programs/quickshell/bar/Keyboard{Status,Control}.qml` observe it and provide direct selection; they do not own a second layout state. |
| Window placement | `lua/window-layouts.lua` implements native floating presets and size-preserving detachment. `lua/workspace-layouts.lua` selects workspace modes and calls the plugin's tiled placement/pairing controls. `scripts/window-layouts.nix` packages the identity-safe menu/CLI; `lua/binds.lua` owns configured shortcuts. `hyprtrizone.nix`, `hyprtrizone-compat.patch` and `layout-plugin.nix` package/load the pinned centered layout; `programs/quickshell/layout-trial*.{nix,lua}` own its separate reversible trial and recovery snapshot. No arrangement daemon. |
| Shortcut help | `scripts/keybinds-yad.nix` is curated key/action help, not the command source of truth; `variables.nix` supplies the selected browser, terminal and file manager. Actual bindings are in `lua/binds.lua`. |
| Notifications and wallpaper | Home Manager supervises SwayNC and awww. `wallpaper-restore.service` follows awww and restores the saved wallpaper or the configured default; its helper does not spawn a daemon. The service has a 30-second startup deadline. |
| Lock, idle and portals | Existing Hyprlock/PAM, Hypridle and Hyprland/GTK portals retain their roles; the custom bar is not an authentication or portal implementation. |

The local `programs/quickshell/pipewire-virtual-source.patch` compensates for the pinned Quickshell 0.3.2 classifier omitting `Audio/Source/Virtual`, used by the host's EasyEffects microphone. Remove it when the pinned upstream classifier handles that class, and exercise the audio regression against the new package before removal.

The compositor startup currently removes the cliphist database at `$XDG_CACHE_HOME/cliphist/db`; this is mutable user history, not generated configuration. If that variable is unset the resulting path is `/cliphist/db`. Preserve this behavior unless separately changed deliberately. Wallpaper cache and notification state are likewise user state, not source files.

## Commands

From the repository root, with a graphical Wayland session:

```sh
nix run --no-update-lock-file --no-write-lock-file path:.#instrument-preview
nix run --no-update-lock-file --no-write-lock-file path:.#instrument-check
```

The preview uses the packaged theme and controls. The check runs packaged model regressions with isolated fixtures rather than the host audio graph. Neither activates a Home Manager or NixOS generation. `path:.` includes the local working tree, including untracked files; Git-backed flake references omit untracked files. These commands can build or substitute dependencies and do not imply any permanent deployment.

For a Waybar-selected configuration only, `nix run --no-update-lock-file --no-write-lock-file path:.#instrument-trial -- 15m` starts the reversible trial. Do not use it to restart the permanently selected Instrument bar. It accepts at most one duration: a positive integer without leading zeroes followed by `s`, `m` or `h`; the default is `15m`.

`instrument-arrange` opens the arrangement menu. Workspace operations are `mode-centered` and `mode-dwindle`; centered tiled actions are `zone-left`, `zone-right`, `zone-main`, `focus-main`, `swap-main`, `pair-enable` and `pair-disable`. Existing floating operations are `left`, `right`, `top`, `bottom`, the four quarters, `third-left`, `third-center`, `third-right`, `center`, `maximize`, `tile` and `restore`. An optional `--window 0xADDRESS` captures that window's stable identity and workspace; closing/replacing/moving it while the menu is open rejects the action. `Super+R` opens the same menu; `Super+W` detaches a normal tile at its current size/position or retiles a float. `restore` requires saved pre-preset state; it is not a general layout-history undo.

`Ctrl+Escape` hides/shows the selected bar without starting Waybar. Inspect or recover the permanent bar with `systemctl --user status instrument-bar.service` or `systemctl --user restart instrument-bar.service`. Stopping the permanent service does not automatically start Waybar.

`Super+Backspace` toggles `instrument-power-menu`: four centered icon cards on the focused monitor, with readable action labels and key hints. Escape dismisses it. Icons are rendered from local vector definitions to PNG during the Nix build, avoiding an optional runtime SVG loader. Real logout/power/suspend/reboot actions remain unchanged.

`modules/themes/wallpapers/instrument-cathode.webp` is the original 3840×2160 near-black/amber wallpaper. It is the host default and is selected in awww's saved state on both outputs. Later wallpaper-picker choices remain user state and are restored on login; changing the configured default does not overwrite an existing saved image.

## Independent layout trial

```sh
nix run --no-update-lock-file --no-write-lock-file path:.#instrument-layout-trial -- 15m
```

This trial works alongside the existing permanent bar and does not restart it. It requires the originating Hyprland session environment and rejects a simultaneous bar/preset trial, retained layout recovery, an existing layout-trial unit or an already-loaded hyprtrizone plugin. Its duration uses the same positive `s`/`m`/`h` contract as the bar/preset trial.

Use `Super+R` → **Workspace: centered tiling**, then tiled left/right/main, focus/swap and pair eligibility actions. To form a pair, opt in both windows and move one into the side containing the other or drag it beside that window; merely allowing pairing does not rearrange existing rows. Dwindle remains available from the same menu. The existing native Super+drag/resize bindings remain active.

End early with `systemctl --user stop instrument-layout-trial.service`. A time-limited user unit also ends it automatically. Recovery uses a private Lua snapshot keyed by stable window identity, survives compositor Lua-state reloads, restores previous workspace modes and static pairing tags, reloads deployed shortcuts and unloads the owned plugin only after no workspace uses it. The runtime GC root and state directory are removed after successful recovery. Failed or interrupted-ownership recovery retains them and reports a retry command; inspect the error and retry only in the originating session. Do not remove live trial state or unload a plugin still owning workspace layouts. Recovery is not a guarantee across compositor crashes or power loss.


## Optional trial and recovery (Waybar-selected configurations)

The trial requires an active Hyprland graphical session, its Wayland and instance environment, and the user systemd manager. It rejects an existing `instrument-bar.service`, Instrument bar surface or `$XDG_RUNTIME_DIR/instrument-trial` state rather than overlapping them. Setup and recovery are serialized; rollback stops only the transient unit carrying its unique ownership description. The trial starts a time-limited transient user service, waits for its surfaces, applies the candidate compositor appearance/layouts and trial bindings, then stops matching Waybar processes. Waybar matching is restricted to the same user, runtime directory, Wayland display and Hyprland instance. `Ctrl+Escape` toggles the trial bar; it does not activate application themes or change the selected default bar.

Stop it early with:

```sh
systemctl --user stop instrument-bar.service
```

On expiry or stop, cleanup reloads the deployed compositor configuration if preset evaluation was attempted and, if matching Waybar was present before the handoff and is no longer running, requests its restart. After requesting a restart, it waits up to approximately five seconds for a layer surface owned by a matching-session Waybar process; one surface establishes startup, not coverage of every monitor or hotplug behavior. Failure during setup also invokes rollback. Successful recovery removes the trial runtime root and markers. If reload or restart fails, the requested surface does not appear, or terminated Waybar remains present, recovery retains its state and runtime root and prints the exact command to retry in the same Hyprland session; new trials refuse while that state exists. Inspect the reported error and `hyprctl configerrors`, and start Waybar from a terminal if necessary. When the graphical session target is inactive, cleanup removes state without restarting the desktop. Recovery is not a guarantee across a crash or power loss. An abruptly killed launcher before service creation can leave trial state behind; inspect the service and state before manually removing stale state, never remove a live trial's files. This trial does not stage a boot generation, install application themes or update the known-good root. Permanent deployment follows the separate safe-updates procedure.

## Earlier verified cleanup — 2026-11-07

- Built the updated trial, bar, gallery, isolated check app and generated Hyprland variables/shortcut-help closure. The complete NixOS candidate also built and refreshed `~/.local/state/singularity/instrument-built-system`; that root is not a boot selection or activation. Nix and changed QML formatting completed. All twelve packaged model regressions passed.
- The actual shortcut-help window showed the selected terminal/file manager/browser without the legacy-checkout errors reproduced before the fix. It no longer kills unrelated Rofi/Yad windows or presents obsolete command strings.
- On both real outputs, either idle button updated both indicators. Hiding the bar cleared inhibition; showing it left inhibition disabled.
- A disposable FIFO-backed notification client exercised the production bar's subscription parser with valid, malformed, recovered DND and null-`alt` records. Both outputs cleared stale status. The real SwayNC server and notification ownership were untouched.
- Invalid/unbounded durations were rejected before state changes. An existing foreign unit and a competing trial were preserved. Real child-startup failure and launcher termination during startup released recovery locks without losing Waybar.
- Manual stop and a one-second manager-enforced expiry restored both Waybar panels, deployed shortcut contracts and an error-free compositor configuration. A failed recovery retained its GC root; retry in the correct session removed the retained state.
- Waybar remains configured and running on both outputs. Workspaces, focus, pointer and wallpapers were restored/preserved. No NixOS/Home Manager activation, boot staging, pin update or known-good promotion was performed. Temporary fixtures and captures were removed.

## Historical evidence and verification limits

The following are prior reports from the earlier implementation sessions, not checks repeated for this documentation cleanup or proof of present deployment:

- On 2026-11-06 the user reported successful reboot and graphical login after the startup-ownership repair. At that time Waybar owned both bars, SwayNC and awww ran under their user services, and wallpaper restoration completed. A notification rendered; compositor configuration errors were empty. SwayNC logged a CSS selector error, widget assertion and GTK theme warning, and awww logged Wayland-buffer warnings, so this was not a warning-free startup claim.
- Earlier live tests exercised the packaged bar on two outputs, workspace changes, mixer and notification-center launches, hide/show, crash restart, and scoped mixer lifetime after the bar stopped. The gallery was reviewed at both output scales. A private D-Bus SwayNC session was used to inspect notification styling without replacing the real notification owner.
- Earlier placement checks covered twelve zones at both output scales, restoration of floating and tiled state, and rejection of a replacement window reusing the captured address. A later packaged check report covered audio, compositor lifecycle and privacy model regressions. These observations apply to the then-tested source, not automatically to subsequent edits.
- A timed trial and a manual stop were previously reported to restore Waybar and deployed shortcuts. A full preset candidate was built but not staged or activated at that time. Short five-second samples reported approximately 51.5 MiB RSS for Waybar and 150.2 MiB for the Quickshell bar; differing feature sets and shared mappings make them neither controlled benchmarks nor a general performance comparison.

Not certified by those observations: physical monitor hotplug, lid-only behavior, suspend/resume, long idle, authenticated lock/unlock, portal file-picker or screen-share workflows, boot/TTY recovery, authenticated Spotify appearance, or a complete application-theme cutover. The earlier monitor `disabled` field conflicted with active surfaces; it alone did not establish display failure. Check relevant behavior on the actual session when deploying changes.
