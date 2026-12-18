# Singularity updates and recovery

## Routine rebuild

`~/NixOS` is the authoritative checkout. Edit the repository, not generated Home
Manager files; a rebuild includes the selected working tree, including unrelated
tracked changes. Preserve other people's changes. Git-backed flakes do not include
untracked source files until they are added to Git.

Press **Super+U** or run `rebuild`. The terminal stays open so you can read the
result. The command builds as your user, shows the package diff, and asks for
privileges when NH switches the system live. It does not ask for an additional
confirmation. Concurrent maintenance operations are refused. `rebuild --help`
describes the command. Routine rebuilding does not update inputs, clean
generations, require a clean tree, or run formatting and full test gates.

The installed `rebuild` changes only after a system containing its new package
has been activated once. To bootstrap from the current source, with `nh` available
on PATH, run:

```bash
bash ~/NixOS/scripts/singularity-rebuild.sh
```

After NH succeeds, the helper checks the system `home-manager-daniil.service`.
If it is not active, the rebuild fails and prints its journal; inspect it further
with `systemctl status home-manager-daniil.service` and
`journalctl -u home-manager-daniil.service -b`. Resolve activation collisions or
other reported causes without blindly overwriting user files. Hyprland reload and
checks apply only in the current Hyprland session. If the running and selected
kernels differ, the command warns that a reboot is needed to use the new kernel;
it does not reboot automatically.

## Recovery

A live switch can fail or produce an unusable session. Select a previous working
entry in the boot menu if necessary. From a working shell,
`sudo nixos-rebuild switch --rollback` switches to the previous generation.
Rollback does not revert source edits or mutable application data.

A weekly `nh clean` keeps the newest two generations of every profile, removes
stale GC roots such as old `result` links (direnv roots stay), then collects
garbage. After a risky change, reboot into the new generation before the next
weekly run so the previous one remains a working fallback.

## Explicit dependency updates

Press **Super+Shift+U** or run
`sysup` to update all floating inputs, build, show the package diff, authenticate
and switch live in one operation. There is no separate rebuild or confirmation
apart from privilege authentication. To update selected inputs instead, pass
their names positionally, for example `sysup nixpkgs home-manager`. From source,
`bash ~/NixOS/scripts/singularity-update.sh` accepts the same input names.

Before NH runs, an existing `flake.lock` is copied verbatim to a uniquely named
file under `${XDG_STATE_HOME:-$HOME/.local/state}/singularity/update-backups/`;
the command prints its location. Failures are reported as failures and the
backup is not automatically restored: inspect the lockfile and backup before
deciding what to do, preserving concurrent edits. There is no Git clean-tree
gate. Neither operation automatically reboots, cleans, commits, resets or
restores files.

Inputs pinned by revision in `flake.nix`, including the coordinated
Hyprland/Mesa cohort, remain pinned and need separate intentional source edits
and real hardware/session validation.

## Optional validation

From `~/NixOS`, run these separately when appropriate; none is a prerequisite
built into routine `rebuild`:

```bash
nh os build -H Singularity ~/NixOS --no-update-lock-file --no-write-lock-file
nix flake check
python3 -m unittest discover -s scripts -p test_rebuild.py -v
```

The build does not activate the system. Evaluation and builds do not prove
successful boot, graphical login, networking, or hardware behavior. See
[validation](validation.md) for the wider validation tiers.

## Historical checkout

In November 2026 the authoritative checkout was moved back to `~/NixOS`;
earlier checkouts were preserved at `~/NixOS-before-promotion-20261113` and
`~/NixOS-before-git-cleanup-20261113`. Historical deployment observations do
not establish the currently active generation or the success of a later switch.
