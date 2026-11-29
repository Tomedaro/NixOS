# hyprwhspr dictation

## Activated — 2026-11-26

The user approved live activation of the already-built system `/nix/store/73h13cssx4y40rqbsrw7i4nvf84xn7c7-nixos-system-Singularity-26.11.20261121.2786a2a`. Its `switch-to-configuration switch` completed with exit 0; `/run/current-system` resolves to that closure. Home Manager is active with result `success` and exit status 0.

The JSON and user service are now Home Manager symlinks. Hyprland's configuration-only reload succeeded with no configuration errors; the live compositor registered exactly one non-repeating Super+C toggle and Super+Ctrl+C cancel, with the editor and colour picker on their moved chords. The managed service was running, recording status was Idle, and the local Qwen sidecar returned HTTP 200 with `{"status":"ok"}`. Login autostart was off at cutover; the custom dictation controller was not running.

The obsolete imperative hyprwhspr profile entry was removed; the other two profile packages were retained. Manual JSON/service files, previous Hyprland links, profile inventory and previous system path are backed up outside Git at `/home/daniil/.local/state/hyprwhspr-cutover.ohZRk2IH`. No microphone recording, text insertion or reboot was performed by this activation. Physical shortcut operation and recognition accuracy were not retested.

### Startup update — 2026-11-27

At the user's request, `users/daniil/hyprwhspr.nix` now sets `autostart = true`. The equivalent `graphical-session.target` dependency was enabled immediately with `systemctl --user add-wants graphical-session.target hyprwhspr.service`, and the service was started. Verification reported enabled, active/running, present under the graphical-session dependencies, and Idle. No full system rebuild, recording or reboot was performed; the next declarative activation will own the same startup policy.

## Declarative configuration

The declarative configuration is in `users/daniil/hyprwhspr.nix`, imported by Daniil's own Home Manager constructor. `modules/programs/hyprwhspr/default.nix` owns the package, JSON, user service and compositor bindings. No shared Home Manager modules are used. The host supplies the selected Hyprland package; the service and package wrapper use that client.

Upstream v1.57.0 is pinned to `9ba73fd35e312ba1a486fba8f2ee409a7ed6adec` through the `hyprwhspr` flake input, retaining its own Qwen/Python dependency cohort. `pkgs/hyprwhspr` selects the Qwen package, requires wtype >= 0.5, and preserves the tested sensitive-clipboard and layout-safe-paste patches. Existing root dependency graphs were preserved when adding the input; Nix renumbered some internal lock nodes.

Initial declarative preparation did not activate, install into a profile, enable at login, restart or record. The subsequent approved live cutover is recorded above; existing rollback artifacts and model state remain available.

## Selected controls

| Chord | Declarative action |
| --- | --- |
| Super+C | Start/stop dictation |
| Super+Ctrl+C | Cancel recording/processing |
| Super+Alt+C | Open editor |
| Super+Ctrl+Shift+C | Colour picker |

The editor and colour picker move only at activation. The currently installed manual application still reads its existing JSON and uses its existing cancellation shortcut. The new Lua bindings are non-repeating and compositor-owned: after activation they remain reserved even when the service is stopped. There is no runtime binding installer or service-start ordering dependency for registration.

## Settings and operation after activation

Edit `programs.hyprwhspr.settings` in `users/daniil/hyprwhspr.nix`, then rebuild/apply the reviewed Home Manager configuration. Do not edit the generated JSON symlink. Settings are public Nix-store data: never put credentials or private text in them.

The prepared settings retain local Qwen3-ASR 0.6B Q8_0, CPU/four threads, automatic language selection, the recording pill and audio feedback. Model files remain in existing user state outside Git and the Nix store; this integration does not download or delete models. Automatic submission, rewriting hooks, raw-recording retention and pill transcript previews remain disabled. Service stdout/stderr are discarded because upstream can log recognized text. Cancellation/shutdown kills the service process group.

```sh
systemctl --user start hyprwhspr.service
systemctl --user stop hyprwhspr.service
systemctl --user restart hyprwhspr.service
hyprwhspr record status
hyprwhspr record cancel
hyprwhspr record clear-last
```

The reusable module defaults to `autostart = false`; Daniil's configuration explicitly sets it to `true` for graphical-session startup. Change the Nix option for future policy changes. The immediate live enablement above bridges the already-installed unit to the next declarative activation.

Clipboard paste and restoration remain upstream behavior. Sensitive clipboard writes are excluded only by cooperating history tools. Focused-window convenience does not guarantee field identity or clipboard secrecy. Compatibility evidence remains the earlier Firefox live insertion and Zen paste check; this change does not newly qualify Telegram, Anki, Kitty/Neovim, physical cancellation or suspend/resume.

## Verification performed

The actual local flake/user composition was evaluated without activating or building a Home Manager generation. Thirteen focused checks passed: all user assertions; exactly one package; preservation of deployed JSON except the requested cancel chord; manual startup; no shared modules; disabled/manual/autostart branches; rejection of equivalent toggle/cancel chords; upstream executable selection; absence of runtime binding hooks; discarded service logs; process-group termination.

The package and generated JSON, service and Lua files built successfully. The first offline attempt lacked cached build dependencies; normal binary substitution then required a planned 28.7 MiB download / 164.6 MiB unpacked across 52 paths, rather than bootstrapping the toolchain. No model was downloaded.

`systemd-analyze --user verify` accepted the generated unit. LuaJIT parsed the generated binding, entrypoint and main-bindings files; an isolated binding evaluation verified the selected chords, commands and disabled repetition. No live compositor configuration was loaded by those checks.

Upstream `hyprwhspr validate` loaded the generated JSON and reported its configuration/session checks, but also reported an old ydotool and printed validation failure despite exit status 0. Do not interpret that exit status as success or follow its Debian installation advice on NixOS. The pinned validator discovers versions through dpkg/pacman/rpm or `--version`, then assumes 0.1.0 when detection fails; the chosen paste path uses wtype. This is an upstream diagnostic limitation, not a newly demonstrated paste failure.

Built package: `/nix/store/03zxsllb4g43vhk62yj77x6sff8b8qmh-hyprwhspr-1.57.0`.

## Build and activation boundary

Once the new files are tracked, the package is available as `nix build --no-link .#hyprwhspr`. Before then, Git-flake evaluation omits untracked files. The following expression includes the local declarations without copying the whole worktree into the store; it is the same composition method used for verification:

```sh
cd /home/daniil/NixOS
homeExpr='let
  root = /home/daniil/NixOS;
  locked = builtins.getFlake ("git+file://" + toString root);
  inputs = locked.inputs // { inherit self; };
  outputs = (import (root + "/flake.nix")).outputs inputs;
  self = outputs // { outPath = toString root; };
in outputs.nixosConfigurations.Singularity.config.home-manager.users.daniil'
nix build --impure --no-link --print-out-paths \
  --option max-jobs 1 --option cores 2 \
  --expr "($homeExpr).programs.hyprwhspr.package"
```

Activation requires separate approval. No NixOS rebuild/switch or migration-worktree activation is needed for this user configuration, but a full Home Manager activation would also apply other pending user changes: review that complete scope first.

After approval:

1. Save the current profile package path, manual service, `~/.config/hyprwhspr/config.json`, and affected Hyprland files into a private backup outside Git. Stop the manual hyprwhspr service first so its old runtime binding handles are released; stop any separately running custom dictation controller too.
2. Move aside the conflicting manually owned JSON and service only after backup. Let Home Manager detect remaining file collisions; do not force-overwrite unrelated files.
3. Build the reviewed user generation using `--expr "($homeExpr).home.activationPackage"` instead of the package expression above, then run that generation's `activate` script only with approval. The full generation was evaluated, not built or activated during preparation.
4. Reload the compositor's managed configuration through the normal session workflow, then explicitly start `hyprwhspr.service`. Confirm the new chords and moved editor/colour-picker actions. No microphone test is implied by activation permission.
5. Once the declarative package is confirmed usable, remove only the obsolete imperative `hyprwhspr` profile entry, retaining its recorded output for rollback. Keep the custom application and existing model state unless separately asked to remove them.

## Rollback

Stop hyprwhspr, restore the previous reviewed Home Manager generation/configuration and compositor bindings, then restore the backed-up manual JSON/service. Reload user units with `systemctl --user daemon-reload`; restart the manual service only when its binding installer is again the sole owner of those shortcuts. Re-add the recorded manual profile output if its entry was removed. Restore the original editor and colour-picker chords as part of the compositor rollback.

Do not merely restore the manual binding installer while declarative bindings still exist. Do not roll back the entire unrelated profile, delete model directories, activate the migration worktree, or discard other repository changes.
