{
  lib,
  osConfig,
  pkgs,
  ...
}: let
  bar = import ./package.nix {
    inherit lib pkgs;
    inherit (osConfig.workstation.localization) clock24h;
    hyprlandPackage = osConfig.programs.hyprland.package;
    keyboardPolicy = osConfig.workstation.keyboard;
  };
in {
  _class = "homeManager";

  home.packages = [bar.launcher bar.toggle];

  # CAVA must follow playback, not keep Bluetooth sinks active while idle.
  # Claim this path from the earlier live fix on the next Home Manager switch.
  xdg.configFile."pipewire/client.conf.d/90-cava-passive.conf" = {
    force = true;
    text = ''
      # Let the visualizer follow playback without keeping the output active.
      stream.rules = [
        {
          matches = [ { node.name = "cava" } ]
          actions = { update-props = { node.passive = true node.always-process = false } }
        }
      ]
    '';
  };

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
