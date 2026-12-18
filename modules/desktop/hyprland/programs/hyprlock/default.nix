{
  lib,
  osConfig,
  ...
}: let
  inherit (osConfig.workstation.appearance) lockWallpaper;
  instrument = import ../../../../themes/instrument.nix;
  inherit (instrument) palette font;
  rgb = color: "rgb(${lib.removePrefix "#" color})";
in {
  _class = "homeManager";

  programs.hyprlock = {
    enable = true;
    settings = {
      general.hide_cursor = true;
      background = [
        {
          monitor = "";
          color = rgb palette.canvas;
          path = "${../../../../themes/wallpapers/${lockWallpaper}}";
          brightness = 0.3;
        }
      ];
      input-field = [
        {
          monitor = "";
          size = "300, 48";
          rounding = instrument.geometry.controlRadius;
          outline_thickness = 2;
          outer_color = rgb palette.accent;
          inner_color = rgb palette.surface;
          font_color = rgb palette.textPrimary;
          fail_color = rgb palette.error;
          font_family = font.mono;
          fail_text = "<i>$FAIL <b>($ATTEMPTS)</b></i>";
          fail_transition = 300;
          fade_on_empty = false;
          placeholder_text = "Password";
          dots_size = 0.2;
          dots_spacing = 0.64;
          dots_center = true;
          position = "0, 140";
          halign = "center";
          valign = "bottom";
        }
      ];
      label = [
        {
          monitor = "";
          text = "$TIME";
          font_family = font.mono;
          font_size = 64;
          color = rgb palette.textPrimary;
          position = "0, 16";
          valign = "center";
          halign = "center";
        }
        {
          monitor = "";
          text = "Locked";
          font_family = font.mono;
          color = rgb palette.accent;
          font_size = 18;
          position = "0, 100";
          halign = "center";
          valign = "center";
        }
        {
          monitor = "";
          text = "Layout: $LAYOUT";
          font_family = font.mono;
          color = rgb palette.textMuted;
          font_size = 14;
          position = "0, 20";
          halign = "center";
          valign = "bottom";
        }
      ];
    };
  };
}
