# NixOS configuration for Singularity

NixOS + Home Manager flake for one laptop (`Singularity`, Dell Latitude 7420,
Intel graphics) and one user (`daniil`). `~/NixOS` is the live checkout that
`rebuild` deploys.

## Layout

- `flake.nix`: inputs only; each non-obvious pin has its reason beside it.
- `parts/`: flake outputs (flake-parts): `hosts.nix`, `apps.nix`, `checks.nix`, `dev.nix`.
- `hosts/Singularity/default.nix`: the host. It imports modules and sets the
  typed `workstation.*` options (`modules/options/workstation.nix`).
- `modules/`: `core/` system policy, `desktop/hyprland/` session, `programs/`,
  `services/`, `hardware/`, `themes/`. `modules/policy.nix` holds the security
  and exposure rules as NixOS assertions.
- `users/daniil/`: Daniil's Home Manager root and personal packages.
- `pkgs/`, `overlays/`: local packages and overrides. `dev-shells/`: flake templates.
- `scripts/`: `rebuild`/`sysup` implementation and `nixos-assist`.

## Commands

| Purpose | Command |
| --- | --- |
| Format and lint (Nix, shell, Lua, QML, Python) | `nix fmt` |
| All checks CI runs | `nix flake check` |
| Build the system without activating | `nix build --no-link .#nixosConfigurations.Singularity.config.system.build.toplevel` |
| Diff against the running system | `nix run nixpkgs#nix-diff -- $(nix path-info --derivation /run/current-system) $(nix eval --raw .#nixosConfigurations.Singularity.config.system.build.toplevel.drvPath)` |
| Quickshell bar model tests | `nix run .#instrument-check` |
| Keyboard controller tests | `cd modules/desktop/hyprland/scripts && python3 -m unittest test_keyboard` |
| rebuild/sysup script tests | `python3 -m unittest discover -s scripts -p test_rebuild.py` |
| Deploy (user runs it; needs sudo) | `rebuild` (Super+U); `sysup [input...]` updates inputs first (Super+Shift+U) |

## Rules

- Edit this repository, never generated files under `~/.config`.
- The flake only sees files Git tracks: `git add -N` new files before evaluating.
- Every change must pass `nix fmt` and `nix flake check`. For changes that
  should not alter the system (refactors, docs), show with nix-diff that only
  the flake `source` input differs.
- Settings the host decides go in `workstation.*`. NixOS modules read
  `config.workstation.*`; Home Manager modules read `osConfig.workstation.*`.
  Do not add `specialArgs`/`extraSpecialArgs` or `home-manager.sharedModules`.
- A feature with system and user parts has two modules: `system.nix` (NixOS,
  imported by the host) and `default.nix` (Home Manager, imported by
  `users/daniil/default.nix`).
- New security or exposure invariants (ports, ssh, users, sandboxing) go into
  `modules/policy.nix` as assertions with a message naming the rule.
- Keep revision pins in `flake.nix` pinned; update them only as their own task
  and with the reason in the comment. Hyprland and its nixpkgs/Mesa move together.
- Never change `system.stateVersion` or `home.stateVersion`
  ([details](docs/operations.md#state-version)).
- No secrets in Nix files: the store is world-readable. Use runtime files
  (`LoadCredential`, app keyrings).
- Mutable state is not declared here: browser profiles, app settings, Anki data,
  model files. Do not make it declarative without a backup and an explicit task.
- Do not copy `hosts/Singularity` to make a new host ([new hosts](docs/operations.md#adding-a-host)).

## Ask first

Activating a system (`rebuild`, `nixos-rebuild switch/test`), rebooting,
deleting generations or GC roots, `nix-collect-garbage`, firmware updates,
pushing to `master`, and anything touching mutable application data.

## Read when

| Task | Read |
| --- | --- |
| Deploy, update inputs, roll back, add a host, CI and check tiers | [docs/operations.md](docs/operations.md) |
| Where a module belongs; Home Manager vs NixOS ownership | [docs/architecture.md](docs/architecture.md) |
| Hyprland, the Quickshell bar, keyboard layouts, theme, window layouts | [docs/desktop.md](docs/desktop.md) |
| Zen browser packaging or profiles | [docs/browser.md](docs/browser.md) |
| Claude Desktop | [docs/claude-desktop.md](docs/claude-desktop.md) |
| ChatGPT Desktop | [docs/chatgpt-desktop.md](docs/chatgpt-desktop.md) |
| hyprwhspr dictation | [docs/hyprwhspr.md](docs/hyprwhspr.md) |
| Guarded migration bundles (`scripts/nixos-assist`) | [docs/nixos-assist.md](docs/nixos-assist.md) |
| Editing any of these docs | [docs/README.md](docs/README.md) |

## Done means

Report which checks ran and their results, which were not run, and whether the
user still has to deploy (`rebuild`) or reboot.
