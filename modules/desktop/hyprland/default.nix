{
  bar,
  browser,
  capslockAsEscape,
  choices,
  clock24h,
  fileManager,
  kbdLayout,
  kbdVariant,
  lockWallpaper,
  terminal,
  wallpaper,
  waybarTheme,
}: {
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) optional;
  barChoice = choices.hyprlandBars.${bar} or (throw "Unknown Hyprland bar choice: ${bar}");
  wallpaperRestore = pkgs.callPackage ./scripts/wallpaper.nix {
    defaultWallpaper = wallpaper;
    awwwPackage = config.services.awww.package;
  };
  barModule =
    if barChoice.status == "supported" || (barChoice.status == "experimental" && (barChoice.selectable or false))
    then
      barChoice.homeModule {
        inherit choices clock24h terminal waybarTheme;
      }
    else throw "Hyprland bar choice '${bar}' is ${barChoice.status}: ${barChoice.reason}";
in {
  _class = "homeManager";

  imports =
    [
      ../../themes/Gruvbox
      (import ./variables.nix {
        inherit
          bar
          browser
          capslockAsEscape
          clock24h
          fileManager
          kbdLayout
          kbdVariant
          terminal
          ;
      })
      barModule
      ./programs/wlogout
      (import ./programs/rofi {inherit terminal;})
      ./programs/hypridle
      (import ./programs/hyprlock {inherit lockWallpaper;})
    ]
    ++ optional (!barChoice.providesNotifications) ./programs/swaync;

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
    "hypr/hyprland.lua".source = ./lua/hyprland.lua;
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
