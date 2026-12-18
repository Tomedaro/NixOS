{pkgs, ...}: let
  instrument = import ../../../../themes/instrument.nix;
  inherit (instrument) palette font geometry;
  gamemode = pkgs.callPackage ../../scripts/gamemode.nix {};
  togglepowermode = pkgs.callPackage ../../scripts/togglepowermode.nix {};
in {
  _class = "homeManager";

  #  use later
  services.swaync = {
    enable = true;
    settings = {
      "$schema" = "/etc/xdg/swaync/configSchema.json";
      positionX = "right";
      positionY = "top";
      cssPriority = "user";
      control-center-margin-top = 10;
      control-center-margin-bottom = 10;
      control-center-margin-right = 10;
      control-center-margin-left = 0;
      notification-icon-size = 64;
      notification-body-image-height = 100;
      notification-body-image-width = 200;
      timeout = 6;
      timeout-low = 3;
      timeout-critical = 0;
      fit-to-screen = true;
      control-center-width = 400;
      control-center-height = 940;
      notification-window-width = 375;
      keyboard-shortcuts = true;
      image-visibility = "when-available";
      transition-time = 200;
      hide-on-clear = false;
      hide-on-action = true;
      script-fail-notify = true;
      widgets = [
        "title"
        "dnd"
        "menubar#desktop"
        "volume"
        "mpris"
        "notifications"
        "buttons-grid"
      ];
      widget-config = {
        title = {
          text = " Quick settings";
          clear-all-button = true;
          button-text = "";
        };
        "menubar#desktop" = {
          "backlight" = {
            label = "       󰃟  ";
          };
          "menu#screenshot" = {
            label = "󰄀  Screenshot";
            position = "left";
            actions = [
              {
                label = "Whole screen";
                command = "sh -c 'swaync-client -cp; sleep 1; ${pkgs.grimblast}/bin/grimblast copysave output \"/tmp/screenshot.png\"; ${pkgs.swappy}/bin/swappy -f \"/tmp/screenshot.png\"'";
              }
              {
                label = "Whole window / Select region";
                command = "sh -c 'swaync-client -cp; ${pkgs.grimblast}/bin/grimblast copysave area \"/tmp/screenshot.png\"; ${pkgs.swappy}/bin/swappy -f \"/tmp/screenshot.png\"'";
              }
            ];
          };
          "menu#power" = {
            label = "  Power Menu";
            position = "left";
            actions = [
              {
                label = "  Shut down";
                command = "systemctl poweroff";
              }
              {
                label = "  Reboot";
                command = "systemctl reboot";
              }
              {
                label = "󰤄  Suspend";
                command = "systemctl suspend";
              }
              {
                label = "  Logout";
                command = "hyprshutdown";
              }
              {
                label = "  Lock";
                command = "hyprlock";
              }
            ];
          };
        };
        volume = {
          label = "";
          expand-button-label = "";
          collapse-button-label = "";
          show-per-app = true;
          show-per-app-icon = true;
          show-per-app-label = true;
        };
        dnd = {
          text = " Do Not Disturb";
        };
        mpris = {
          image-size = 96;
          image-radius = geometry.controlRadius;
        };
        notifications = {
          text = "Notifications";
          clear-all-button = true;
          button-text = " Clear";
        };

        "buttons-grid" = {
          actions = [
            {
              label = "󰝟";
              type = "toggle";
              command = "${pkgs.pamixer}/bin/pamixer -t";
              update-command = "sh -c '${pkgs.pamixer}/bin/pamixer --get-mute | grep -q true && echo true || echo false'";
            }
            {
              label = "󰍭";
              type = "toggle";
              command = "${pkgs.pamixer}/bin/pamixer --default-source -t";
              update-command = "sh -c '${pkgs.pamixer}/bin/pamixer --get-mute --default-source | grep true && echo true || echo false'";
            }

            {
              label = "";
              type = "toggle";
              command = "blueman-manager";
              update-command = "sh -c 'bluetoothctl show | grep -q \\\"Powered: yes\\\" && echo true || echo false'";
            }

            {
              label = "󰤨";
              type = "toggle";
              command = "sh -c '[ \"$SWAYNC_TOGGLE_STATE\" = true ] && nmcli radio wifi on || nmcli radio wifi off'";
              update-command = "sh -c 'nmcli radio wifi | grep -q enabled && echo true || echo false'";
            }

            {
              label = "🎮";
              type = "toggle";
              command = "${gamemode}/bin/gamemode";
              update-command = "hyprctl getoption animations:enabled | grep -q 'int: 1' && echo false || echo true";
            }

            {
              label = "󰤄";
              type = "toggle";
              command = "sh -c '${pkgs.procps}/bin/pgrep -x hyprsunset >/dev/null && ${pkgs.procps}/bin/pkill hyprsunset || nohup ${pkgs.hyprsunset}/bin/hyprsunset --temperature 3500 > /tmp/hyprsunset_output.log 2>&1 &'";
              update-command = "sh -c 'pgrep -x hyprsunset >/dev/null && echo true || echo false'";
            }

            {
              label = "☕";
              command = "systemctl --user is-active --quiet hypridle.service && systemctl --user stop hypridle.service || systemctl --user start hypridle.service";
              type = "toggle";
              update-command = "pgrep -x hypridle > /dev/null && echo false || echo true";
            }

            {
              label = "";
              type = "toggle";

              command = "${togglepowermode}/bin/togglepowermode";
              update-command = "test -f \"$HOME/.config/hypr/power_mode\" && grep -q \"^powersave$\" \"$HOME/.config/hypr/power_mode\" && echo true || echo false";
            }
          ];
        };
      };
      scripts = {
        example-script = {
          exec = "echo 'Do something...'";
          urgency = "Normal";
        };
      };
      notification-visibility = {
        spotify = {
          state = "enabled";
          urgency = "Low";
          app-name = "Spotify";
        };
        youtube-music = {
          state = "enabled";
          urgency = "Low";
          app-name = "com.github.th_ch.youtube_music";
        };
      };
    };
    style = ''
      * {
        font-family: "${font.mono}", monospace;
        font-size: ${toString font.uiSize}px;
        color: ${palette.textPrimary};
        text-shadow: none;
        box-shadow: none;
      }
      notificationwindow, blankwindow, .blank-window, .floating-notifications {
        background: transparent;
        border: none;
      }
      .control-center {
        background: ${palette.canvas};
        border: ${toString geometry.borderWidth}px solid ${palette.border};
        border-radius: ${toString geometry.rounding}px;
        padding: ${toString geometry.padding}px;
      }
      .notification-row, .notification-group {
        background: transparent;
        border: none;
      }
      .notification {
        background: ${palette.surface};
        border: 1px solid ${palette.border};
        border-radius: ${toString geometry.controlRadius}px;
        margin: 4px;
      }
      .notification-row:focus .notification, .notification-row:hover .notification {
        border-color: ${palette.focus};
      }
      .notification.critical { border-color: ${palette.error}; }
      .summary { color: ${palette.textPrimary}; font-weight: bold; }
      .body {
        font-family: "${font.body}", sans-serif;
        color: ${palette.textPrimary};
      }
      .time { color: ${palette.textMuted}; margin-right: 12px; }
      .close-button, button {
        background: ${palette.surface};
        color: ${palette.textPrimary};
        border: 1px solid ${palette.controlBorder};
        border-radius: ${toString geometry.controlRadius}px;
        padding: 5px 8px;
      }
      button:hover { background: ${palette.surfaceHover}; }
      button:focus { border-color: ${palette.focus}; }
      button:checked, .toggle:checked {
        background: ${palette.surfaceSelected};
        color: ${palette.focus};
        border-color: ${palette.accent};
      }
      button:disabled { background: ${palette.disabledSurface}; color: ${palette.textMuted}; }
      .notification-action { margin: 3px; }
      .widget-title, .widget-dnd, .widget-menubar, .widget-volume,
      .widget-backlight, .widget-mpris, .widget-buttons-grid {
        margin: 4px 0;
      }
      .widget-title > label { color: ${palette.accent}; font-weight: bold; font-size: 16px; }
      .widget-menubar button, .widget-buttons-grid button { margin: 3px; }
      .widget-mpris-player {
        background: ${palette.surface};
        border: 1px solid ${palette.border};
        border-radius: ${toString geometry.controlRadius}px;
        padding: 8px;
      }
      .widget-mpris-album-art { border-radius: ${toString geometry.controlRadius}px; }
      scale trough {
        min-height: 6px;
        background: ${palette.surfaceHover};
        border-radius: ${toString geometry.controlRadius}px;
      }
      scale highlight { background: ${palette.accent}; }
      scale slider {
        min-height: 14px;
        min-width: 14px;
        background: ${palette.textPrimary};
        border-radius: ${toString geometry.controlRadius}px;
      }
      switch {
        background: ${palette.surfaceHover};
        border: 1px solid ${palette.controlBorder};
        border-radius: ${toString geometry.controlRadius}px;
      }
      switch:checked { background: ${palette.accent}; }
      switch slider { background: ${palette.textPrimary}; border-radius: ${toString geometry.controlRadius}px; }
      tooltip {
        background: ${palette.tooltipSurface};
        border: 1px solid ${palette.controlBorder};
        border-radius: ${toString geometry.controlRadius}px;
      }
      tooltip label { color: ${palette.textPrimary}; }
    '';
  };
}
