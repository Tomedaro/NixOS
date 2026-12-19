# NixOS configuration for Singularity

NixOS and Home Manager flake for one Dell Latitude 7420 running Hyprland with
a Quickshell bar. Started as a fork of
[Sly-Harvey/NixOS](https://github.com/Sly-Harvey/NixOS); it is now a single-host
configuration.

- Deploy: `rebuild` (Super+U). Update inputs and deploy: `sysup` (Super+Shift+U).
- Roll back: pick an older generation in GRUB, or `sudo nixos-rebuild switch --rollback`.
- Check: `nix fmt` and `nix flake check`.
- Dev shell templates: `nix flake new -t ~/NixOS#<template> <dir>` (see `dev-shells/`).
- Keybindings: Super+? shows them.

[AGENTS.md](AGENTS.md) has the rules and commands for changing this
repository, and points to the topic docs in [docs/](docs/README.md).

## Credits

| Project | Used for |
| --- | --- |
| [Sly-Harvey/NixOS](https://github.com/Sly-Harvey/NixOS) | Original configuration |
| [Hyprland-Dots](https://github.com/JaKooLit/Hyprland-Dots) | Scripts and Waybar templates |
| [HyDE](https://github.com/HyDE-Project/HyDE) | Additional scripts |
| [adi1090x/rofi](https://github.com/adi1090x/rofi) | Rofi launcher styles |
| [dev-templates](https://github.com/the-nix-way/dev-templates) | Development templates |
| [omarchy-snap](https://github.com/georgeantonopoulos/omarchy-snap) | Floating window presets |
| [hyprtrizone](https://github.com/nyrda/hyprtrizone) | Centered tiling layout |
