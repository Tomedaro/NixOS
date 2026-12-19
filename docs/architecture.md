# Architecture

Where configuration lives and who owns it. Each module has one owner: the
directory says who owns it, not where it was first imported.

## Directories

| Path | Owns |
| --- | --- |
| `modules/core/` | Machine-wide system policy: boot, hardware baseline, networking, DNS, security, users, Nix settings |
| `modules/desktop/` | The Hyprland session and its components |
| `modules/programs/` | Applications, shells, editors, the gaming bundle |
| `modules/services/` | Long-running services (Syncthing, ActivityWatch, Perseverance) |
| `modules/hardware/` | Device-specific configuration (`video/intel.nix`) |
| `modules/options/workstation.nix` | Typed `workstation.*` options the host sets |
| `modules/policy.nix` | Security and exposure assertions |
| `hosts/<name>/` | Facts of one installation: disks, boot entries, network IDs, state versions, `workstation.*` values |
| `users/<name>/` | A person's Home Manager configuration, reusable on any host |

Git history is the archive: do not keep inactive copies of a module.

## How a host is assembled

`parts/hosts.nix` builds each host with `nixpkgs.lib.nixosSystem`, passing only
flake `inputs` as `specialArgs` (needed while resolving imports). It also sets
`networking.hostName` and `system.configurationRevision` (the Git commit, so
`nixos-version --configuration-revision` identifies a generation).

`hosts/Singularity/default.nix` imports the NixOS modules it wants, sets
`workstation.*`, and creates the Home Manager user by importing
`users/daniil` with explicit arguments: pinned packages (`bzmenuPackage`,
`nixvimPackages`, ...) and upstream modules (`spicetifyModule`). User modules
never receive the whole `inputs` set.

`workstation.features.gaming` gates Steam, GameMode, Gamescope, MangoHud,
Flatpak and GeForce NOW. `workstation.desktop.bar` selects `quickshell` or
`waybar`.

## NixOS vs Home Manager

- `modules/core/users.nix` owns the Home Manager integration
  (`useGlobalPkgs`, `useUserPackages`, backup extension) and asserts that
  `home-manager.sharedModules` stays empty: personal modules must be imported
  by a user, never applied to every account.
- Home Manager modules declare `_class = "homeManager"`. They read host
  settings through `osConfig.workstation.*` only when the behaviour really
  depends on the system (bar choice, gaming, clock format); otherwise they
  take arguments.
- A feature with both sides has `system.nix` (NixOS) and `default.nix` (Home
  Manager), e.g. `modules/desktop/hyprland/`, `modules/programs/claude-desktop/`.
- System packages that every account needs, or that admin tools and services
  need, are in `hosts/Singularity/host-packages.nix` and `modules/core/packages.nix`.
  Daniil's applications are in `users/daniil/packages.nix`.

## Deliberate exceptions

- Zen and FirefoxPWA are installed system-wide, not by Home Manager; see
  [browser.md](browser.md).
- `lean-ctx` is host-installed because the mutable Pi configuration calls
  `/run/current-system/sw/bin/lean-ctx`.
- The Pi Home Manager module (`modules/programs/cli/pi`) was removed; existing
  Pi state under the home directory is untouched.
- Neovim is nvix's `core` package extended in
  `modules/programs/editor/nixvim/default.nix`: no Haskell LSP, TeX Live or
  image previews (its snacks module is re-imported without image tools).
- btop uses Home Manager's default package. GPU support is Intel only; an
  AMD/NVIDIA host needs its own video module and should recheck btop.
