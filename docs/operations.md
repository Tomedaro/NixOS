# Operations

How Singularity is deployed, updated, rolled back and validated, and how a
second host would be added.

## Deploy

`rebuild` (Super+U) builds `~/NixOS` with NH as the user, shows the package
diff, asks for sudo and switches live. It does not update inputs, clean up or
require a clean Git tree. It builds the whole working tree, including
unrelated uncommitted changes.

After NH succeeds it checks `home-manager-daniil.service`; if that unit failed,
`rebuild` fails and prints its journal. Fix the reported file collision; do
not force-overwrite user files. It reloads Hyprland in the current session and
warns when a new kernel needs a reboot. Concurrent `rebuild`/`sysup` runs are
refused.

The installed `rebuild` only changes after a generation containing it is
active. To run the source version: `bash ~/NixOS/scripts/singularity-rebuild.sh`.

## Update inputs

`sysup` (Super+Shift+U) updates all inputs not pinned by revision in
`flake.nix`, then deploys like `rebuild`. `sysup nixpkgs home-manager` updates
only the named inputs. It first copies `flake.lock` to
`~/.local/state/singularity/update-backups/` and prints the path; on failure
it does not restore it.

Pinned inputs and why:

| Input | Pin reason |
| --- | --- |
| `hyprland` and `hyprland.inputs.nixpkgs` | Compositor, portal and Mesa must come from the same nixpkgs; `modules/desktop/hyprland/system.nix` takes Mesa from it. Update together and test the real session. |
| `hyprwhspr` | Upstream's tested Qwen/Python dependency set. |
| `nixvim` (nvix) | Pinned commit; its nixvim follows our nixpkgs. Its `vellum` input is replaced by the empty module in `pkgs/no-vellum` to keep Chromium out of Neovim. |
| `nix-flatpak` | Follows the `latest` release tag. |

Pinned packages outside `flake.lock`: `pkgs/learnharness.nix` (AppImage:
change `version`, get the new hash with `nix store prefetch-file --json
--hash-type sha256 <url>`) and `pkgs/claude-desktop` (see
[claude-desktop.md](claude-desktop.md)).

## Roll back

Pick an older generation in the GRUB menu, or run
`sudo nixos-rebuild switch --rollback`. Rollback does not revert source edits
or application data.

`nh-clean.timer` runs weekly: it keeps the newest 2 generations of every
profile, removes stale GC roots (old `result` links; direnv roots stay) and
collects garbage. After a risky change, boot the new generation once before
the next run so the previous one stays a working fallback.

## Validation tiers

| Tier | What | When |
| --- | --- | --- |
| 1 | treefmt (alejandra, deadnix, statix, shellcheck, shfmt, stylua, qmlformat, ruff), actionlint, docs links, installation-boundary scan | `nix flake check`, every PR and push to `master` |
| 2 | Evaluation of `nixosConfigurations.Singularity` (enforces `modules/policy.nix`) and the `variant-bar-waybar` and `variant-gaming-disabled` checks | same |
| 3 | Full system build | locally, or the CI workflow run manually with `build_singularity` |
| 4 | Runtime checks: activation, session, hardware, apps | user, after `rebuild` |

CI (`.github/workflows/nixos-validation.yml`) runs `nix flake check` on a
GitHub-hosted runner with read-only permissions, no secrets and no binary-cache
writes. Evaluation disables import-from-derivation. Actions are pinned to
commit hashes; Dependabot updates them monthly. Variants are evaluated, never
built.

Evaluation and builds do not prove that boot, login, networking or hardware
work. Say which tier a claim rests on.

## State version

`system.stateVersion` and `home.stateVersion` are both `"26.05"` and belong to
this installation (set in `hosts/Singularity/default.nix`, not in
`users/daniil`). They are compatibility baselines, not package versions:
package freshness comes from `flake.lock`. Never bump them because a new
release exists. A bump is its own migration: read the NixOS and Home Manager
release notes for every enabled module, build, test, reboot, and keep the old
generation until the new one has been used normally.

## Adding a host

Do not copy `hosts/Singularity`: it carries disk UUIDs, hardware facts, state
version and network identifiers. For a new machine:

1. Create `hosts/<Name>/` from scratch.
2. Generate `hardware-configuration.nix` on the target (`nixos-generate-config`).
3. Declare its own storage, network, `stateVersion` and `workstation.*` settings.
4. Import only the modules it needs.
5. Add it to `parts/hosts.nix`; `nix flake check` then evaluates it and its
   policy assertions.

Credentials, NetworkManager profiles, SSH host keys, browser profiles and
service data are not provisioned by this repository; restore them separately.
