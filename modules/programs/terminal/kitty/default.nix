{
  config,
  lib,
  ...
}: let
  instrument = import ../../../themes/instrument.nix;
  p = instrument.palette;
  # Reloading these native configs toggles the effect without a daemon or animation.
  defaultConfig = "${config.xdg.configHome}/kitty/kitty.conf";
  cleanConfig = "${config.xdg.configHome}/kitty/clean.conf";
  # Kitty cannot clear custom_shaders with "none" or an empty pipeline.
  # Derive the clean profile from HM's complete config so other settings cannot drift.
  cleanText = lib.concatMapStringsSep "\n" (
    line:
      if lib.hasPrefix "custom_shaders " line
      then ""
      else if lib.hasPrefix "map ctrl+shift+f8 " line
      then "map ctrl+shift+f8 load_config_file ${defaultConfig}"
      else line
  ) (lib.splitString "\n" config.xdg.configFile."kitty/kitty.conf".text);
in {
  _class = "homeManager";
  xdg.configFile."kitty/clean.conf".text = cleanText;
  programs.kitty = {
    enable = true;

    font = {
      size = instrument.font.terminalSize;
      name = instrument.font.mono;
    };

    settings = {
      foreground = p.textPrimary;
      background = p.canvas;
      background_opacity = "1.0";
      custom_shaders = "${./shaders}/instrument-crt.pipeline";
      cursor = p.accent;
      cursor_text_color = p.canvas;
      selection_foreground = p.textPrimary;
      selection_background = p.surfaceSelected;
      url_color = p.accent;
      active_border_color = p.accent;
      inactive_border_color = p.border;
      bell_border_color = p.warning;
      active_tab_foreground = p.canvas;
      active_tab_background = p.accent;
      inactive_tab_foreground = p.textMuted;
      inactive_tab_background = p.surface;
      tab_bar_background = p.canvas;
      window_padding_width = instrument.geometry.padding;
      # Warm ANSI colors, retaining distinct diagnostics and syntax colors.
      color0 = p.canvas;
      color1 = p.error;
      color2 = p.success;
      color3 = p.accent;
      color4 = "#8ca5ae";
      color5 = "#b4969f";
      color6 = "#a0b8a5";
      color7 = p.textPrimary;
      color8 = p.controlBorder;
      color9 = "#f0a194";
      color10 = "#d2dca8";
      color11 = p.focus;
      color12 = "#acc2c8";
      color13 = "#d0b2b8";
      color14 = "#c1d3bc";
      color15 = "#fff4df";
      # shell = "${pkgs.lib.getExe pkgs.tmux}";

      cursor_trail = 5;
      cursor_trail_decay = "0.03 0.2";
      strip_trailing_spaces = "smart";
      macos_option_as_alt = "yes";
      macos_quit_when_last_window_closed = true;
      copy_on_select = "yes";
      confirm_os_window_close = 0;
      scrollback_lines = 10000;
      enable_audio_bell = false;
      mouse_hide_wait = 60;
      update_check_interval = 0;
      # Hyprland tiles windows; a remembered "maximized" state makes every new
      # kitty request maximize and cover the tiled layout until moved.
      remember_window_size = "no";

      # Tabs
      tab_title_template = " {index}: {title} ";
      tab_title_max_length = 32;
      tab_bar_edge = "top";
      tab_bar_margin_width = instrument.geometry.spacing;
      tab_bar_margin_height = "0 6";
      active_tab_font_style = "bold";
      inactive_tab_font_style = "normal";
      tab_bar_style = "separator";
      tab_separator = " │ ";
    };

    # shellIntegration.mode = "no-sudo";

    keybindings = {
      "ctrl+alt+n" = "launch --cwd=current";
      "alt+w" = "copy_and_clear_or_interrupt";
      "ctrl+y" = "paste_from_clipboard";
      "ctrl+shift+f8" = "load_config_file ${cleanConfig}";

      "alt+1" = "goto_tab 1";
      "alt+2" = "goto_tab 2";
      "alt+3" = "goto_tab 3";
      "alt+4" = "goto_tab 4";
      "alt+5" = "goto_tab 5";
      "alt+6" = "goto_tab 6";
      "alt+7" = "goto_tab 7";
      "alt+8" = "goto_tab 8";
      "alt+9" = "goto_tab 9";
      "alt+0" = "goto_tab 10";

      # Tmux
      "ctrl+t" = "launch --cwd=current --type=overlay tmux-sessionizer";
      # "ctrl+t" = "launch --cwd=current --title tmux-sessionizer tmux-sessionizer";

      "ctrl+shift+left" = "no_op";
      "ctrl+shift+right" = "no_op";
    };
  };
}
