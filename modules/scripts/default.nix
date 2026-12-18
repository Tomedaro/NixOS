{
  pkgs,
  lib,
  nixosConfigurationName,
  config,
  ...
}: let
  scriptArgs = {
    inherit nixosConfigurationName pkgs lib config;
    terminal = "kitty";
  };

  scripts = [
    (import ./rebuild.nix scriptArgs)
    (import ./rollback.nix scriptArgs)
    (import ./launcher.nix scriptArgs)
    (import ./network.nix scriptArgs)
    (import ./tmux-sessionizer.nix scriptArgs)
    (import ./extract.nix scriptArgs)
    (import ./driverinfo.nix scriptArgs)
    (import ./underwatt.nix scriptArgs)
  ];
in {
  environment.systemPackages = scripts;
}
