# Singularity safe updates (2026-10-09)

This release is intentionally conservative: no automatic reboots, no automatic
flake updates, no activation of the graphics stack from a running graphical
session, and no automatic deletion of system generations.

## Active checkout — 2026-11-13

`~/NixOS` is the authoritative checkout again. The verified November 10 update
checkout was promoted without replacing either tree's Git history or committing
its staged/unstaged work. The previous checkout is preserved intact at
`~/NixOS-before-promotion-20261113`; the old candidate path is retired.

The running system, next-boot profile and known-good root all resolve to:
`/nix/store/vprizphh9fbh9finq861nh4xr3dqcc1l-nixos-system-Singularity-26.11.20261107.f4a03c0`.
The user reported Hyprland 0.57.0, no configuration errors and no failed system
or user units, then explicitly marked this generation good. This record does
not certify hardware checks that were not reported.

`~/NixOS/result-full-update` retains the same built system at its new location.
Use `cd ~/NixOS` before future rebuild/update commands. No additional system
activation, staging or reboot is needed just to promote the checkout.
A complete pre-commit checkout, including its Git index and ignored local files,
is preserved at `~/NixOS-before-git-cleanup-20261113`. The verified configuration
is recorded as one coherent baseline; subsequent `sysup` operations still
require a clean working tree and at least 60 GiB free.

## Full-update preparation — 2026-11-10

The full update was prepared in `~/NixOS-update-candidate-20261110` without
replacing the original checkout or activating/staging a system at that step.
All root flake inputs were refreshed. Explicit compositor and editor pins were
advanced, with Hyprland's Mesa/Nixpkgs revision kept equal to its upstream lock
cohort. The later boot and checkout promotion are recorded above.

Pi is deliberately excluded from `users/daniil/default.nix` and the host no
longer injects its package or MCP factory. Its source files and existing user
data remain available for separate work; no Pi migration is required by this
system's rebuild.

The updated plugin configuration waits for deferred plugin registration before
setting plugin options. A fresh isolated compositor verified that this avoids
the cold-start error overlay. Centered placement, eligible-window pairing on
side insertion, opting out of a pair, and exact-position detachment/retiling
were exercised with real windows. Enabling pairing eligibility alone does not
retroactively join existing rows in the upstream plugin; move or drag the
eligible window into the side to form the pair.

The sedutil overlay removes a redundant `.INTERMEDIATE` declaration rejected
by Automake 1.19; the existing `BUILT_SOURCES` and `CLEANFILES` rules remain.
The patched executable's supported `--version` action ran successfully.

## Commands

- `rebuild --help`: show help; no sudo.
- `rebuild --check`: formatting and flake evaluation; no sudo.
- `rebuild --build`: validate and build the complete system closure; no sudo,
  and no change to the current or next boot. Retains the exact closure via
  `~/.local/state/singularity/built-system` GC root.
- `rebuild` (or `rebuild --boot`): authenticate early, validate, build, then
  *after explicit terminal confirmation* stage the exact built closure as the
  next GRUB default. The current system stays active until reboot.
- `rebuild --full --build`: also build flake checks and evaluate variants.
- `rebuild --stage-existing /nix/store/...-nixos-system-Singularity-*`:
  stage an already-built closure **without** validation, recompilation or the
  40 GiB build-space guard, but still with confirmation and rollback safeguards.
- `rebuild --mark-good`: **after a successful real boot and login**, explicitly
  update a GC root that preserves the running closure.

Staging does not overwrite an existing known-good root. Explicitly mark the
running system good after checking SDDM, Hyprland, network, external monitor,
and suspend/resume. A GC root protects store paths, *not* the GRUB menu entry:
don't delete its corresponding system profile generation.

Known staging guard limitations recorded during baseline review:

- Without a known-good root, `readlink -f` can return the missing root's
  canonical pathname instead of an empty result. The current generation-history
  guard then refuses staging before its automatic root initialization. After
  verifying the running system, use `rebuild --mark-good` before first staging.
- The guard checks profile-history retention, not visibility within GRUB's
  finite generation menu. An old protected generation can fall outside that
  menu even without pruning. Before staging, verify that the working fallback
  remains available in GRUB; a retained profile link alone is not that proof.

The Nix daemon's `min-free`/`max-free` settings may collect unreachable paths
under disk pressure, but never replace monitoring: insufficient free space
still blocks a build (<40 GiB); 40–60 GiB causes a warning. The threshold
applies to `/nix/store`'s filesystem, not unrelated mounts. Automatic
`nh clean` remains disabled. Scheduled `nix.gc` collects only unreachable
store paths (`options = ""`), never prunes system generations by age.
The system profile's known-good generation and at least one other fallback
must be retained explicitly; verify with `nixos-assist gc-plan`.

## First installation (the bootstrap case matters)

Work in a separate Git branch and preserve your existing uncommitted changes.
Apply the safety patch; then `git add scripts/singularity-rebuild.sh
 docs/singularity-safe-updates.md` (Git flakes ignore untracked source files).
Do NOT run an unrestricted `nix flake update` as part of this work.

The **currently installed** `rebuild` is the old live-activation program until
you successfully boot a new generation. Never use that old command to install
this patch.

From the working, older NixOS generation, first save a direct GC root **for
that known-good running system** (only if this path is not already occupied):

```bash
sudo test ! -e /nix/var/nix/gcroots/singularity-known-good && \
  sudo ln -s "$(readlink -f /run/current-system)" \
    /nix/var/nix/gcroots/singularity-known-good
```

Check the preserved target with `readlink -f
/nix/var/nix/gcroots/singularity-known-good`. A GC root alone does not retain
the matching GRUB entry if you later delete its system-profile generation.

Then validate/build the new source **without installing it**:

```bash
bash -n scripts/singularity-rebuild.sh
nix flake check --no-write-lock-file --no-update-lock-file
nix build .#nixosConfigurations.Singularity.config.system.build.toplevel --no-link -L
```

**Do not reboot into the safety-only candidate if it still contains the known
broken graphics dependency set.** If you choose to test the separate graphics
alignment patch, apply it, update the lockfile intentionally with `nix flake
lock`, and rebuild. Only after that candidate builds, stage it for the next
boot using `sudo nixos-rebuild boot --flake .#Singularity`. This is the one-time
bootstrap; subsequent updates can use the new `rebuild` command.

If the new graphics session still fails, return to the previous generation in
GRUB and revert just the experimental graphics patch. No candidate is promoted
to known-good until a real graphical login succeeds.

## Recover from a failed graphical login

Use GRUB's previous working NixOS generation. When back at a working desktop,
*before trying another update*, restore that running generation as the default
next boot with:

```bash
sudo nix-env -p /nix/var/nix/profiles/system --set /run/current-system
sudo env NIXOS_INSTALL_BOOTLOADER=1 /run/current-system/bin/switch-to-configuration boot
```

This does not edit `flake.nix`, and it does not fix the failed source configuration.
Do not run automatic generation pruning until you're certain rollback works.

## Separate, experimental Hyprland graphics alignment

The optional `02-graphics-alignment-OPTIONAL.patch` changes only the Hyprland
flake's Nixpkgs input to follow the system Nixpkgs. This is a **hypothesis-driven
attempt** to resolve the October 3 GBM allocator crash, *not* a proven cure.
After applying this separately, run `nix flake lock`, validate, build, and use
`rebuild --boot` from a working generation. Preserve the earlier `flake.lock`
and test a real login before marking it good. If the candidate fails, choose
the previous generation in GRUB and revert the experimental source change.

No static checker or QEMU VM test can guarantee real Intel GPU + monitor
compatibility. That is why actual hardware testing and a saved GRUB rollback
remain mandatory for graphics updates.

## Controlled updates and candidate reuse (October 2026)

- **Do not** use unrestricted `nix flake update && rebuild` aliases.
- `sysup` directs to `scripts/singularity-update.sh` and requires explicit
  `--input INPUT` arguments or `--all --ack-graphics-risk`.
- The updater requires clean Git state, a marked known-good system, its retained
  system generation, and at least 60 GiB free. It runs `rebuild --full --build`
  with the updated lock and retains the resulting closure; never boot-stages it.
- Update flake inputs that specify a Git revision separately: changing a lock
  cannot advance a revision pinned in `flake.nix`. Hyprland, its Nixpkgs/Mesa,
  portals and Waybar are a coordinated graphics cohort requiring real reboot
  testing. Keep the temporary `.Hyprland-wrapped` workaround until the pinned
  Hyprland revision contains the upstream binary-wrapper fix.
  `hyprland-guiutils` is also taken from the pinned Hyprland input, so its
  runtime dialogs stay in that dependency cohort rather than following system
  Nixpkgs independently.
- To stage a previously built candidate, supply the **exact** Nix store system
  closure to `rebuild --stage-existing` (not a placeholder path). The normal
  `--boot` command is still allowed to build/validate a new candidate.
- After a successful reboot and device/network tests, use `rebuild --mark-good`.
  Do not delete its profile generation simply because it is old.
- `nixos-assist bundle-run` is an advanced nonpersistent test-activation workflow,
  not a substitute for the standard next-boot deployment path.

When applying maintenance changes, include new source files in Git's index
before Git-flake evaluation and review the complete diff. `sysup` refuses
uncommitted changes: commit or isolate them before another dependency update.
Deploying source changes does not require an unrelated dependency update.
