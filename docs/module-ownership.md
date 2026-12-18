# Module ownership

The directory name should describe who owns a piece of configuration, not merely where
it happened to be imported first.

- `modules/core/`: machine-wide operating-system policy and cross-cutting foundations.
  Examples: boot, hardware baseline, networking, security, system policy, users.
- `modules/desktop/`: desktop/window-manager integration and components whose lifecycle
  belongs to a desktop session.
- `modules/programs/`: applications and user-facing program configuration, including
  shells and the gaming application bundle.
- `modules/services/`: independently identifiable long-running services such as
  Syncthing.
- `modules/hardware/`: hardware-family or device-specific configuration.
- `modules/options/`: typed repository-local configuration interfaces.
- `hosts/<name>/`: concrete installation facts and overrides that must not leak to
  another machine: filesystem UUIDs/mounts, explicit foreign-OS boot entries,
  installation compatibility baselines, and host-specific network identifiers.
- `users/<name>/`: reusable Home Manager configuration owned by a person rather
  than a physical machine. Concrete `user@host` compatibility state stays with
  the host/integration and must not be copied into the reusable user entrypoint.

A module should have one canonical owner. Do not keep a second inactive implementation
under another namespace as a migration fallback; Git history is the archive. Concrete
host facts and settings live in `hosts/<name>/default.nix`, which sets the typed
`config.workstation.*` options that reusable NixOS modules consume (Home Manager
modules read them as `osConfig.workstation.*`). `specialArgs` is reserved for values
that are strictly required while resolving `imports`; the only one is flake `inputs`.
Ordinary module context belongs in canonical options, lexical composition, or
`_module.args`. A host's target architecture is owned by `nixpkgs.hostPlatform` in
its hardware configuration; repository tooling systems are a separate flake-output
concern (`systems` in `flake.nix`).

`flake.nix` declares inputs only; outputs are flake-parts modules under `parts/`:
`hosts.nix` (NixOS configurations), `apps.nix` (Instrument tools), `checks.nix`
(source checks and evaluation-only variants) and `dev.nix` (treefmt and the dev
shell). Security and exposure policy is `modules/policy.nix`, a set of NixOS
assertions enforced on every rebuild.

`home-manager.sharedModules` is reserved for policy intentionally shared by every
managed account and is not used by this repository. Personal settings and packages
must be imported by the intended user. A feature with genuine NixOS and Home Manager
sides exposes them as separate modules instead of transporting the user side through
the system module.
