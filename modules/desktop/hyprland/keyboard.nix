{
  lib,
  osConfig,
  pkgs,
  ...
}: let
  policy = osConfig.workstation.keyboard;
  profiles = policy.profiles;
  ids = map (p: p.id) profiles;
  keyboard = pkgs.callPackage ./scripts/keyboard.nix {
    hyprlandPackage = osConfig.programs.hyprland.package;
    inherit policy;
  };
  quote = builtins.toJSON;
  layouts = lib.concatStringsSep "," (map (p: p.layout) profiles);
  variants = overrides: lib.concatStringsSep "," (map (p: overrides.${p.id} or p.variant) profiles);
  input = overrides: ''
    kb_layout = ${quote layouts},
    kb_variant = ${quote (variants overrides)},
    kb_options = ${quote policy.capsOptions},
  '';
in {
  _class = "homeManager";
  assertions = [
    {
      assertion = builtins.length profiles > 0 && builtins.length profiles <= 4 && builtins.length (lib.unique ids) == builtins.length ids && builtins.elem policy.defaultProfile ids;
      message = "Keyboard policy needs 1–4 unique layouts and a declared default (XKB supports four groups).";
    }
    {
      assertion = lib.all (overrides: lib.all (id: builtins.elem id ids) (builtins.attrNames overrides)) (builtins.attrValues policy.devices);
      message = "Keyboard device overrides must refer to declared layouts.";
    }
  ];
  home.packages = [keyboard];
  xdg.configFile."hypr/keyboard.lua".text = ''
    hl.config({ input = {
      ${input {}}
    } })
    ${lib.concatStringsSep "\n" (lib.mapAttrsToList (name: overrides: ''
        hl.device({ name = ${quote name},
          ${input overrides}
        })
      '')
      policy.devices)}
    keyboard_shortcut = ${quote policy.shortcut}
    keyboard_cycle = ${quote "${lib.getExe keyboard} next"}
    hl.on("hyprland.start", function()
      hl.exec_cmd("${pkgs.systemd}/bin/systemctl --user start instrument-keyboard.service")
    end)
  '';
  systemd.user.services.instrument-keyboard = {
    Unit = {
      Description = "Synchronized keyboard layouts";
      PartOf = ["graphical-session.target"];
      After = ["graphical-session.target"];
      ConditionEnvironment = ["WAYLAND_DISPLAY" "HYPRLAND_INSTANCE_SIGNATURE"];
    };
    Service = {
      ExecStart = "${lib.getExe keyboard} serve";
      Restart = "on-failure";
      RestartSec = 1;
      UMask = "0077";
    };
    Install.WantedBy = ["graphical-session.target"];
  };
}
