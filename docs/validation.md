# Validation pyramid

Validation is layered so that cheap failures arrive early and expensive or
machine-specific evidence is requested deliberately.

## Tiers

| Tier | Evidence | Normal trigger |
| --- | --- | --- |
| 1 | treefmt formatting and linting (alejandra, deadnix, statix, shellcheck, shfmt, stylua, qmlformat, ruff), GitHub Actions linting, and the installation-boundary scan | Every pull request and push to `master` |
| 2 | No-IFD flake evaluation of every real `nixosConfigurations` host, which enforces the `modules/policy.nix` assertions, plus the evaluation-only `variant-*` checks | Every pull request and push to `master` |
| 3 | Targeted derivation or complete system builds | Local rebuilds or an explicit manual CI request |
| 4 | NixOS VM and interaction tests | Added only for an interaction that warrants them |
| 5 | Hardware, session, application, and mutable-state validation | Deliberate local test activation and manual smoke checks |

CI runs on a GitHub-hosted `ubuntu-24.04` runner with read-only repository
permission. Third-party actions are pinned to full commit hashes and updated in
grouped monthly Dependabot pull requests. The workflow does not receive project
secrets, use a self-hosted runner, activate a system, deploy, or write to a binary
cache.

## Automatic CI

`.github/workflows/nixos-validation.yml` runs `nix flake check`, which performs
Tier 1 and Tier 2. The complete Singularity closure is deliberately not a
`checks.*` output: `nix flake check` evaluates every real NixOS configuration and
builds the declared cheap checks, but it does not turn every validation run into
a full system build.

Security and exposure policy is a set of NixOS assertions in `modules/policy.nix`.
Evaluating a host enforces it, so the same rules fail `rebuild`, `nix flake check`
and CI, and a failure lists every broken rule by name.

`parts/checks.nix` also evaluates two alternative configurations derived from
Singularity with `extendModules`: `variant-bar-waybar` (Waybar instead of
quickshell) and `variant-gaming-disabled`. They record only the derivation path,
so they cost an evaluation, not a build.

All authoritative evaluations explicitly disable Import From Derivation, the
evaluation cache, and lock-file writes. No separate host registry is maintained:
the flake's `nixosConfigurations` output is the inventory of real hosts.

## Manual system build

Run the **NixOS validation** workflow manually with `build_singularity` enabled
to build `nixosConfigurations.Singularity.config.system.build.toplevel`. This
builds the complete closure but does not activate, deploy, or publish it.

On Singularity, `rebuild` builds and switches the system live without updating
inputs. `Super+Shift+U` or `sysup` updates floating inputs and switches in one
operation; `sysup nixpkgs home-manager` selects named inputs. Both enforce the
policy assertions; the remaining checks are separate and optional. See
[updates and recovery](singularity-safe-updates.md) for backup and failure behavior.
For example:

```bash
nh os build -H Singularity ~/NixOS --no-update-lock-file --no-write-lock-file
nix flake check
nix fmt
```

`scripts/nixos-assist bundle-run` is a separate advanced migration path with
exact HEAD checks, rollback, reports, and phase-specific runtime hooks.

## Deliberate omissions

- CI does not build the variants; they are evaluation probes.
- CI does not native-build other architectures from the x86_64 runner.
- VM tests are not placeholders. Add one when a service or cross-module
  interaction has a concrete boot/runtime contract worth testing.
- Hardware, graphical-session behavior, credentials, NetworkManager profiles,
  Anki data, and other mutable state remain outside evaluation-only claims.
