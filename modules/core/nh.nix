{config, ...}: let
  username = config.workstation.user.name;
in {
  programs.nh = {
    enable = true;
    clean.enable = false;
    flake = "/home/${username}/NixOS";
  };
}
