{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: {
  imports = [inputs.nix-flatpak.nixosModules.nix-flatpak];

  # Flatpak is only used for gaming (GeForce NOW).
  config = lib.mkIf config.workstation.features.gaming {
    # Flatpak requires a portal implementation. The compositor provides its own
    # backend; GTK is only the low-priority fallback.
    xdg.portal = {
      enable = true;
      extraPortals = lib.mkDefault [pkgs.xdg-desktop-portal-gtk];
    };

    services.flatpak = {
      enable = true;

      # Flatpak state is mutable outside the Nix store. Preserve packages the
      # user installed independently, avoid network work during normal NixOS
      # activation, and update managed applications on a separate timer.
      uninstallUnmanaged = false;
      update = {
        onActivation = false;
        auto = {
          enable = true;
          onCalendar = "weekly";
        };
      };

      # Repository/network failures should recover without an endless 60-second
      # retry loop hammering remotes.
      restartOnFailure = {
        enable = true;
        restartDelay = "1m";
        exponentialBackoff = {
          enable = true;
          steps = 6;
          maxDelay = "1h";
        };
      };
    };
  };
}
