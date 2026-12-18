{terminal}: {
  pkgs,
  lib,
  config,
  ...
}: let
  inherit (lib) getExe;
in {
  _class = "homeManager";

  programs.rofi = {
    enable = true;
    plugins = with pkgs; [
      rofi-emoji # https://github.com/Mange/rofi-emoji 🤯
      rofi-games # https://github.com/Rolv-Apneseth/rofi-games 🎮
    ];
    theme = "${config.xdg.configHome}/rofi/instrument.rasi";
    # Workstation-selected terminal must override config.nix's fallback.
    settings =
      (import ./config.nix)
      // {
        terminal = "${getExe pkgs.${terminal}}";
      };
  };
  xdg.configFile."rofi/instrument.rasi".source = pkgs.writeText "instrument.rasi" (import ./theme.nix);
  xdg.configFile."rofi/launchers" = {
    source = ./launchers;
    recursive = true;
  };
  xdg.configFile."rofi/colors" = {
    source = ./colors;
    recursive = true;
  };
}
