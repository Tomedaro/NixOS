{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}: let
  wallpaperRestore = pkgs.callPackage ./scripts/wallpaper.nix {
    defaultWallpaper = osConfig.workstation.appearance.wallpaper;
    awwwPackage = config.services.awww.package;
  };
  bars = {
    quickshell = ./programs/quickshell;
    waybar = ./programs/waybar;
  };
in {
  _class = "homeManager";

  imports = [
    ../../themes/Gruvbox
    ./keyboard.nix
    ./variables.nix
    bars.${osConfig.workstation.desktop.bar}
    ./programs/wlogout
    ./programs/rofi
    ./programs/hypridle
    ./programs/hyprlock
    # Neither bar provides notifications.
    ./programs/swaync
  ];

  services.awww.enable = true;

  systemd.user.services.wallpaper-restore = {
    Unit = {
      Description = "Restore the last wallpaper or set the default";
      ConditionEnvironment = "WAYLAND_DISPLAY";
      Requires = ["awww.service"];
      After = [config.wayland.systemd.target "awww.service"];
      PartOf = [config.wayland.systemd.target "awww.service"];
    };
    Service = {
      Type = "oneshot";
      ExecStart = lib.getExe wallpaperRestore;
      TimeoutStartSec = 30;
    };
    Install.WantedBy = ["awww.service"];
  };

  xdg.configFile = {
    "hypr/hyprland.lua".text = builtins.readFile ./lua/hyprland.lua;
    "hypr/monitors.lua".source = ./lua/monitors.lua;
    "hypr/settings.lua".source = ./lua/settings.lua;
    "hypr/animations.lua".source = ./lua/animations.lua;
    "hypr/binds.lua".source = ./lua/binds.lua;
    "hypr/rules.lua".source = ./lua/rules.lua;
    "hypr/window-layouts.lua".source = ./lua/window-layouts.lua;
    "hypr/workspace-layouts.lua".source = ./lua/workspace-layouts.lua;

    "hypr/icons" = {
      source = ./icons;
      recursive = true;
    };
  };
}
