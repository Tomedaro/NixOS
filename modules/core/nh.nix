{config, ...}: let
  username = config.workstation.user.name;
in {
  programs.nh = {
    enable = true;
    # Weekly: keep the newest 2 generations of every profile, remove stale GC
    # roots such as old `result` links, then collect garbage. direnv roots stay.
    clean = {
      enable = true;
      extraArgs = "--keep 2 --no-direnv";
    };
    flake = "/home/${username}/NixOS";
  };
}
