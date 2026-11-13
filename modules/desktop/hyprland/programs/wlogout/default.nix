{
  osConfig,
  pkgs,
  ...
}: let
  instrument = import ../../../../themes/instrument.nix;
  inherit (instrument) palette font geometry;

  icon = name: paths: let
    svg = pkgs.writeText "instrument-power-${name}.svg" ''
      <svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48" fill="none" stroke="${palette.accent}" stroke-width="3" stroke-linecap="round" stroke-linejoin="round">
        ${paths}
      </svg>
    '';
  in
    pkgs.runCommand "instrument-power-${name}.png" {nativeBuildInputs = [pkgs.librsvg];} ''
      rsvg-convert --width 96 --height 96 ${svg} > "$out"
    '';
  logoutIcon = icon "logout" ''
    <path d="M21 8H11v32h10M27 16l8 8-8 8M16 24h19"/>
  '';
  powerIcon = icon "power" ''
    <path d="M24 6v18M14 11a17 17 0 1 0 20 0"/>
  '';
  suspendIcon = icon "suspend" ''
    <path d="M35 32A17 17 0 0 1 16 9a17 17 0 1 0 19 23Z"/>
  '';
  rebootIcon = icon "reboot" ''
    <path d="M38 20A15 15 0 0 0 12 13L8 17M8 9v8h8M10 28a15 15 0 0 0 26 7l4-4M40 39v-8h-8"/>
  '';
  launcher = pkgs.writeShellScriptBin "instrument-power-menu" ''
    # wlogout stretches its grid across the screen; margins give it a fixed,
    # centered footprint in the focused monitor's logical coordinates.
    if read -r monitor width height < <(${osConfig.programs.hyprland.package}/bin/hyprctl -j monitors | ${pkgs.jq}/bin/jq -r '
      to_entries[] | select(.value.focused) | .key as $monitor | .value |
      (if ((.transform // 0) % 2) == 1 then [.height, .width] else [.width, .height] end) as $size |
      [$monitor, ($size[0] / .scale | round), ($size[1] / .scale | round)] | @tsv
    '); then
      horizontal=$(( (width - 720) / 2 ))
      vertical=$(( (height - 200) / 2 ))
      (( horizontal < 0 )) && horizontal=0
      (( vertical < 0 )) && vertical=0
      exec ${pkgs.wlogout}/bin/wlogout -n -P "$monitor" -b 4 -L "$horizontal" -R "$horizontal" -T "$vertical" -B "$vertical"
    fi
    exec ${pkgs.wlogout}/bin/wlogout -n -b 4
  '';
in {
  _class = "homeManager";

  home.packages = [launcher];

  programs.wlogout = {
    enable = true;
    layout = [
      {
        label = "logout";
        action = "hyprshutdown";
        text = "Log out  [E]";
        keybind = "e";
      }
      {
        label = "shutdown";
        action = "systemctl poweroff";
        text = "Power off  [S]";
        keybind = "s";
      }
      {
        label = "suspend";
        action = "systemctl suspend";
        text = "Suspend  [U]";
        keybind = "u";
      }
      {
        label = "reboot";
        action = "systemctl reboot";
        text = "Reboot  [R]";
        keybind = "r";
      }
    ];
    style = ''
      window {
        font-family: "${font.mono}", monospace;
        font-size: 14px;
        color: ${palette.textPrimary};
        background-color: alpha(${palette.canvas}, 0.94);
      }
      button {
        color: ${palette.textPrimary};
        background-color: ${palette.surface};
        background-repeat: no-repeat;
        background-position: center 38px;
        background-size: 48px 48px;
        border: 1px solid ${palette.controlBorder};
        border-radius: ${toString geometry.controlRadius}px;
        margin: 6px;
        padding: 12px 4px 18px;
        box-shadow: none;
        text-shadow: none;
      }
      #logout { background-image: url("${logoutIcon}"); }
      #shutdown { background-image: url("${powerIcon}"); }
      #suspend { background-image: url("${suspendIcon}"); }
      #reboot { background-image: url("${rebootIcon}"); }
      button:hover {
        background-color: ${palette.surfaceHover};
        border-color: ${palette.accent};
      }
      button:focus {
        background-color: ${palette.surfaceSelected};
        color: ${palette.focus};
        border-color: ${palette.accent};
      }
    '';
  };
}
