{...}: let
  instrument = import ../../../themes/instrument.nix;
  p = instrument.palette;
in {
  _class = "homeManager";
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
      window_padding_width = 8;
      color0 = p.canvas;
      color1 = p.error;
      color2 = p.success;
      color3 = p.warning;
      color4 = "#86a9bf";
      color5 = "#bd9ac2";
      color6 = "#8abdb0";
      color7 = p.textPrimary;
      color8 = p.controlBorder;
      color9 = "#f29a90";
      color10 = "#ccdda3";
      color11 = p.focus;
      color12 = "#a3c6dc";
      color13 = "#d9b5dd";
      color14 = "#a8d9cc";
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

      # Tabs
      tab_title_template = "{index}";
      active_tab_font_style = "normal";
      inactive_tab_font_style = "normal";
      tab_bar_style = "separator";
      tab_separator = " │ ";
    };

    # shellIntegration.mode = "no-sudo";

    keybindings = {
      "ctrl+alt+n" = "launch --cwd=current";
      "alt+w" = "copy_and_clear_or_interrupt";
      "ctrl+y" = "paste_from_clipboard";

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
