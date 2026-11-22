{clock24h}: {
  lib,
  osConfig,
  pkgs,
  ...
}: let
  bar = import ./package.nix {
    inherit lib pkgs clock24h;
    hyprlandPackage = osConfig.programs.hyprland.package;
    keyboardPolicy = osConfig.workstation.keyboard;
  };
in {
  _class = "homeManager";

  home.packages = [bar.launcher bar.toggle];

  systemd.user.services.instrument-bar = {
    Unit = {
      Description = "Instrument desktop bar";
      PartOf = ["graphical-session.target"];
      After = ["graphical-session.target"];
      ConditionEnvironment = ["WAYLAND_DISPLAY" "HYPRLAND_INSTANCE_SIGNATURE"];
    };
    Service = {
      ExecStart = lib.getExe bar.launcher;
      Restart = "on-failure";
    };
    Install.WantedBy = ["graphical-session.target"];
  };
}
