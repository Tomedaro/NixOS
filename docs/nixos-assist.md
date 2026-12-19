# nixos-assist

`scripts/nixos-assist` (v6.4) is a conservative harness for applying a change
bundle with exact-HEAD checks, a test activation and automatic runtime
rollback. Normal work does not need it: use `rebuild`. Use it for risky
migrations where a failed activation must roll back on its own.

## Commands

```text
scripts/nixos-assist doctor
scripts/nixos-assist report  [generic|network|storage]
scripts/nixos-assist handoff [generic|network|storage]   # generic includes every tracked file
scripts/nixos-assist gc-plan                              # read-only; deletes nothing
scripts/nixos-assist bundle-run BUNDLE_DIR
scripts/nixos-assist postboot [BUNDLE_DIR]
```

`bundle-run` does, in order: clean-tree and exact-HEAD check, SHA-256
verification of the bundle, patch apply-check and apply, `git diff --check`,
a writable `nix flake check` with `allow-import-from-derivation = false`, a
read-only `flake check --no-build` (diagnostic only), one system build, dry
activation, `switch-to-configuration test`, hooks, and rollback to the exact
previous system (plus DNS recovery) on failure. It keeps sudo alive during
long runs and writes a report.

The authoritative evaluation gate is the writable check. On Nix 2.34+,
`--no-build` also makes the store read-only, so a failure there does not by
itself prove an import-from-derivation.

## Bundle format (schema 1)

```text
phase-name/
├── phase.json
├── SHA256SUMS        # must cover every file phase.json references
├── change.patch
└── hooks/            # optional: preflight.sh, pre-activate.sh, runtime.sh, postboot.sh
```

```json
{
  "schema": 1,
  "name": "phase-example",
  "expected_head": "FULL_GIT_COMMIT",
  "expected_branch": "feat/example",
  "host": "Singularity",
  "patch": "change.patch",
  "network_preflight": true,
  "allowed_failed_user_units": ["swaync.service"],
  "preflight_hook": "hooks/preflight.sh",
  "pre_activate_hook": "hooks/pre-activate.sh",
  "runtime_hook": "hooks/runtime.sh",
  "postboot_hook": "hooks/postboot.sh"
}
```

A legacy `build_checks` field is accepted and ignored. Hooks run as the
invoking user with `NIXOS_ASSIST_REPO`, `NIXOS_ASSIST_BUNDLE`,
`NIXOS_ASSIST_REPORT`, `NIXOS_ASSIST_PREVIOUS_SYSTEM`,
`NIXOS_ASSIST_TARGET_SYSTEM` and `NIXOS_ASSIST_HOST`, and may use `sudo -n`.
A bundle is executable code: run only trusted bundles.

## What it never does

Commit, `switch` or `boot` permanently, delete generations, run GC, reformat
source, or hard-code host policy (ports, DNS, services). Phase-specific facts
belong in the bundle.
