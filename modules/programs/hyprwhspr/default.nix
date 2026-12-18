{
  package,
  hyprlandPackage,
}: {
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.hyprwhspr;
  json = pkgs.formats.json {};
  executable = lib.getExe cfg.package;
  normalizeShortcut = shortcut:
    lib.sort builtins.lessThan (
      lib.splitString "+" (lib.replaceStrings [" " "CONTROL"] ["" "CTRL"] (lib.toUpper shortcut))
    );
in {
  _class = "homeManager";

  options.programs.hyprwhspr = {
    enable = lib.mkEnableOption "hyprwhspr desktop dictation";
    package = lib.mkOption {
      type = lib.types.package;
      default = package;
      description = "The hyprwhspr package to run.";
    };
    autostart = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Start hyprwhspr with the graphical session.";
    };
    settings = lib.mkOption {
      inherit (json) type;
      default = {};
      description = "Settings written to hyprwhspr's JSON configuration.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.hyprwhspr.settings = {
      external_bindings = lib.mkDefault true;
      primary_shortcut = lib.mkDefault "SUPER+C";
      cancel_shortcut = lib.mkDefault "SUPER+CTRL+C";
      auto_submit = lib.mkDefault false;
    };

    assertions = [
      {
        assertion = cfg.settings.external_bindings == true;
        message = "programs.hyprwhspr requires external_bindings = true for declarative Hyprland bindings.";
      }
      {
        assertion =
          builtins.isString cfg.settings.primary_shortcut
          && builtins.isString cfg.settings.cancel_shortcut
          && normalizeShortcut cfg.settings.primary_shortcut != normalizeShortcut cfg.settings.cancel_shortcut;
        message = "programs.hyprwhspr primary_shortcut and cancel_shortcut must be distinct strings.";
      }
    ];

    home.packages = [cfg.package];
    xdg.configFile."hyprwhspr/config.json".source = json.generate "hyprwhspr-config.json" cfg.settings;
    xdg.configFile."hypr/hyprwhspr.lua".text = ''
      hl.bind(${builtins.toJSON cfg.settings.primary_shortcut}, hl.dsp.exec_cmd(${builtins.toJSON "${executable} record toggle"}), { repeating = false, description = "hyprwhspr_toggle" })
      hl.bind(${builtins.toJSON cfg.settings.cancel_shortcut}, hl.dsp.exec_cmd(${builtins.toJSON "${executable} record cancel"}), { repeating = false, description = "hyprwhspr_cancel" })
    '';
    xdg.configFile."hypr/hyprland.lua".text = lib.mkAfter ''

      require('hyprwhspr')
    '';

    systemd.user.services.hyprwhspr = {
      Unit = {
        Description = "hyprwhspr desktop dictation";
        PartOf = ["graphical-session.target"];
        After = ["graphical-session.target"];
        Conflicts = ["dictation.service"];
      };
      Service = {
        Type = "simple";
        Environment = ["PATH=${lib.makeBinPath [hyprlandPackage]}" "XDG_SESSION_TYPE=wayland"];
        ExecStart = executable;
        ExecStop = "${executable} record cancel";
        KillMode = "control-group";
        UMask = "0077";
        TimeoutStopSec = 15;
        Restart = "no";
        StandardOutput = "null";
        StandardError = "null";
      };
      Install = lib.mkIf cfg.autostart {
        WantedBy = ["graphical-session.target"];
      };
    };
  };
}
