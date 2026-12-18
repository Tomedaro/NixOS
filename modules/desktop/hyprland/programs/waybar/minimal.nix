{
  pkgs,
  osConfig,
  ...
}: let
  inherit (osConfig.workstation.localization) clock24h;
  gpuinfo = pkgs.callPackage ../../scripts/gpuinfo.nix {};
  keyboard = pkgs.callPackage ../../scripts/keyboard.nix {
    hyprlandPackage = osConfig.programs.hyprland.package;
    policy = osConfig.workstation.keyboard;
  };
  waybarcava = pkgs.callPackage ../../scripts/waybarcava.nix {};
in {
  _class = "homeManager";

  programs.waybar = {
    enable = true;
    settings = {
      mainBar = {
        layer = "top";
        position = "top";
        mode = "dock";
        height = 36;
        exclusive = true;
        passthrough = false;
        gtk-layer-shell = true;
        ipc = true;
        fixed-center = true;
        margin-top = 10;
        margin-left = 10;
        margin-right = 10;
        margin-bottom = 0;

        modules-left = [
          "hyprland/workspaces"
          "cava"
        ];
        # modules-center = ["clock" "custom/notification"];
        modules-center = [
          "idle_inhibitor"
          "clock"
        ];
        modules-right = [
          "custom/gpuinfo"
          "cpu"
          "memory"
          "backlight"
          "pulseaudio"
          "pulseaudio#microphone"
          "privacy"
          "network"
          "bluetooth"
          "tray"
          "battery"
        ];

        "custom/notification" = {
          tooltip = false;
          format = "{icon}";
          format-icons = {
            notification = "<span foreground='red'><sup></sup></span>";
            none = "";
            dnd-notification = "<span foreground='red'><sup></sup></span>";
            dnd-none = "";
            inhibited-notification = "<span foreground='red'><sup></sup></span>";
            inhibited-none = "";
            dnd-inhibited-notification = "<span foreground='red'><sup></sup></span>";
            dnd-inhibited-none = "";
          };
          return-type = "json";
          exec-if = "which swaync-client";
          exec = "swaync-client -swb";
          on-click = "swaync-client -t -sw";
          on-click-right = "swaync-client -d -sw";
          escape = true;
        };

        "custom/colour-temperature" = {
          format = "{} ";
          exec = "wl-gammarelay-rs watch {t}";
          on-scroll-up = "busctl --user -- call rs.wl-gammarelay / rs.wl.gammarelay UpdateTemperature n +100";
          on-scroll-down = "busctl --user -- call rs.wl-gammarelay / rs.wl.gammarelay UpdateTemperature n -100";
        };
        "custom/cava_mviz" = {
          exec = "${waybarcava}/bin/waybarcava";
          format = "{}";
        };
        "cava" = {
          hide_on_silence = false;
          framerate = 60;
          bars = 10;
          format-icons = [
            "▁"
            "▂"
            "▃"
            "▄"
            "▅"
            "▆"
            "▇"
            "█"
          ];
          input_delay = 1;
          # "noise_reduction" = 0.77;
          sleep_timer = 5;
          bar_delimiter = 0;
          on-click = "${pkgs.playerctl}/bin/playerctl play-pause";
        };
        "custom/gpuinfo" = {
          exec = "${gpuinfo}/bin/gpuinfo";
          return-type = "json";
          format = "{0}";
          on-click = "${gpuinfo}/bin/gpuinfo --toggle";
          interval = 5; # once every 5 seconds
          tooltip = true;
          max-length = 1000;
        };
        "custom/icon" = {
          # format = " ";
          exec = "echo ' '";
          format = "{}";
        };
        "mpris" = {
          format = "{player_icon} {title} - {artist}";
          format-paused = "{status_icon} <i>{title} - {artist}</i>";
          player-icons = {
            default = "▶";
            spotify = "";
            mpv = "󰐹";
            vlc = "󰕼";
            firefox = "";
            chromium = "";
            kdeconnect = "";
            mopidy = "";
          };
          status-icons = {
            paused = "⏸";
            playing = "";
          };
          ignored-players = [
            "firefox"
            "chromium"
          ];
          max-length = 30;
        };
        "temperature" = {
          hwmon-path = "/sys/class/hwmon/hwmon1/temp1_input";
          critical-threshold = 83;
          format = "{icon} {temperatureC}°C";
          format-icons = [
            ""
            ""
            ""
          ];
          interval = 10;
        };
        "hyprland/language" = {
          format = "{short}"; # can use {short} and {variant}
          on-click = "${keyboard}/bin/instrument-keyboard next";
        };
        "hyprland/workspaces" = {
          # Hyprland owns persistence. Waybar renders only real compositor workspaces.
          # Avoid a second synthetic persistent-workspace source entirely.
          all-outputs = true;
          active-only = false;
          sort-by = "number";
          show-special = true;
          special-visible-only = true;
          tooltip = false;
          format = "{icon}";
          format-icons = {
            "1" = "1";
            "2" = "2";
            "3" = "3";
            "4" = "4";
            "5" = "5";
            "6" = "6";
            "7" = "7";
            "8" = "8";
            "9" = "9";
            "10" = "10";
            special = "󰊠";
            default = "•";
          };
          on-scroll-up = "hyprctl dispatch 'hl.dsp.focus({ workspace = \"e-1\" })'";
          on-scroll-down = "hyprctl dispatch 'hl.dsp.focus({ workspace = \"e+1\" })'";
        };

        "hyprland/window" = {
          format = "{}";
          separate-outputs = true;
          rewrite = {
            "" = "Desktop";
            "kitty" = "Terminal";
            "zsh" = "Terminal";
            "~" = "Terminal";
          };
          max-length = 1000;
        };

        "idle_inhibitor" = {
          format = "{icon}";
          format-icons = {
            activated = "󰥔";
            deactivated = "";
          };
        };

        "clock" = {
          format =
            if clock24h == true
            then "{:%a %d %b %R}"
            else "{:%a %d %b %I:%M %p}";
          format-alt =
            if clock24h == true
            then "{:%a %d %b %I:%M %p}"
            else "{:%a %d %b %R}";
          # format = "{:%a %d %b %R}";
          # format = "{:%R 󰃭 %d·%m·%y}"; # Inverted
          # format-alt = "{:%I:%M %p}";
          tooltip-format = "<tt>{calendar}</tt>";
          calendar = {
            mode = "month";
            mode-mon-col = 3;
            on-scroll = 1;
            on-click-right = "mode";
            format = {
              months = "<span color='#ffead3'><b>{}</b></span>";
              weekdays = "<span color='#ffcc66'><b>{}</b></span>";
              today = "<span color='#ff6699'><b>{}</b></span>";
            };
          };
          actions = {
            on-click-right = "mode";
            on-click-forward = "tz_up";
            on-click-backward = "tz_down";
            on-scroll-up = "shift_up";
            on-scroll-down = "shift_down";
          };
        };

        "cpu" = {
          interval = 10;
          format = "󰍛 {usage}%";
          format-alt = "{icon0}{icon1}{icon2}{icon3}";
          format-icons = [
            "▁"
            "▂"
            "▃"
            "▄"
            "▅"
            "▆"
            "▇"
            "█"
          ];
        };

        "memory" = {
          interval = 30;
          format = "󰾆 {percentage}%";
          format-alt = "󰾅 {used}GB";
          max-length = 10;
          tooltip = true;
          tooltip-format = " {used:.1f}GB/{total:.1f}GB";
        };

        "backlight" = {
          format = "{icon} {percent}%";
          format-icons = [
            ""
            ""
            ""
            ""
            ""
            ""
            ""
            ""
            ""
          ];
          on-scroll-up = "${pkgs.brightnessctl}/bin/brightnessctl set 2%+";
          on-scroll-down = "${pkgs.brightnessctl}/bin/brightnessctl set 2%-";
        };

        "network" = {
          # on-click = "nm-connection-editor";
          # "interface" = "wlp2*"; # (Optional) To force the use of this interface
          format-wifi = "󰤨 Wi-Fi";
          # format-wifi = " {bandwidthDownBits}  {bandwidthUpBits}";
          # format-wifi = "󰤨 {essid}";
          format-ethernet = "󱘖 Wired";
          # format-ethernet = " {bandwidthDownBits}  {bandwidthUpBits}";
          format-linked = "󰤪 Secure";
          # format-linked = "󱘖 {ifname} (No IP)";
          format-disconnected = "󰤮 Off";
          # format-disconnected = "󰤮 Disconnected";
          format-alt = "󰤨 {signalStrength}%";
          tooltip-format = "󱘖 {ipaddr}  {bandwidthUpBytes}  {bandwidthDownBytes}";
        };

        "bluetooth" = {
          format = "";
          # format-disabled = ""; # an empty format will hide the module
          format-connected = " {num_connections}";
          tooltip-format = " {device_alias}";
          tooltip-format-connected = "{device_enumerate}";
          tooltip-format-enumerate-connected = " {device_alias}";
          on-click = "blueman-manager";
        };

        "pulseaudio" = {
          format = "{icon} {volume}";
          format-muted = " ";
          max-volume = 100;
          on-click = "${pkgs.pavucontrol}/bin/pavucontrol -t 3";
          on-click-middle = "${pkgs.wireplumber}/bin/wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
          tooltip-format = "{icon} {desc} // {volume}%";
          scroll-step = 4;
          format-icons = {
            headphone = "";
            hands-free = "";
            headset = "";
            phone = "";
            portable = "";
            car = "";
            default = [
              ""
              ""
              ""
            ];
          };
        };

        "pulseaudio#microphone" = {
          format = "{format_source}";
          format-source = " {volume}%";
          format-source-muted = "";
          max-volume = 100;
          on-click = "${pkgs.wireplumber}/bin/wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
          on-click-right = "${pkgs.pavucontrol}/bin/pavucontrol -t 4";
          on-scroll-up = "${pkgs.wireplumber}/bin/wpctl set-volume @DEFAULT_AUDIO_SOURCE@ 2%+ --limit 1.0";
          on-scroll-down = "${pkgs.wireplumber}/bin/wpctl set-volume @DEFAULT_AUDIO_SOURCE@ 2%- --limit 1.0";
          tooltip-format = "Mic: {source_desc} // {source_volume}%\nLeft: mute • Right: mixer • Scroll: software level";
        };

        # Appears only while an application is using the microphone or sharing
        # the screen, giving an always-visible privacy signal with zero clutter
        # when nothing is capturing.
        "privacy" = {
          icon-spacing = 5;
          icon-size = 14;
          transition-duration = 150;
          modules = [
            {
              type = "screenshare";
              tooltip = true;
            }
            {
              type = "audio-in";
              tooltip = true;
            }
          ];
          # The bar's visualizer listens to the output monitor; it must not
          # masquerade as a real microphone capture indicator.
          ignore = [
            {
              type = "audio-in";
              name = "cava";
            }
          ];
        };

        "tray" = {
          icon-size = 14; # 12
          spacing = 6; # 5
        };

        "battery" = {
          states = {
            good = 95;
            warning = 30;
            critical = 20;
          };
          format = "{icon} {capacity}%";
          # format-charging = " {capacity}%";
          format-charging = " {capacity}%";
          format-plugged = " {capacity}%";
          format-alt = "{time} {icon}";
          format-icons = [
            "󰂎"
            "󰁺"
            "󰁻"
            "󰁼"
            "󰁽"
            "󰁾"
            "󰁿"
            "󰂀"
            "󰂁"
            "󰂂"
            "󰁹"
          ];
        };

        "custom/power" = {
          format = "{}";
          on-click = "instrument-power-menu";
          interval = 86400; # once every day
          tooltip = true;
        };
      };
    };
    style = ''
      * {
        font-family: "monospace";
        font-size: 15px;
        margin: 0px;
        padding: 0px;
      }

      @define-color base   #1e1e2e;
      @define-color mantle #181825;
      @define-color crust  #11111b;

      @define-color text     #cdd6f4;
      @define-color subtext0 #a6adc8;
      @define-color subtext1 #bac2de;

      @define-color surface0 #313244;
      @define-color surface1 #45475a;
      @define-color surface2 #585b70;

      @define-color overlay0 #6c7086;
      @define-color overlay1 #7f849c;
      @define-color overlay2 #9399b2;

      @define-color blue      #89b4fa;
      @define-color lavender  #b4befe;
      @define-color sapphire  #74c7ec;
      @define-color sky       #89dceb;
      @define-color teal      #94e2d5;
      @define-color green     #a6e3a1;
      @define-color yellow    #f9e2af;
      @define-color peach     #fab387;
      @define-color maroon    #eba0ac;
      @define-color red       #f38ba8;
      @define-color mauve     #cba6f7;
      @define-color pink      #f5c2e7;
      @define-color flamingo  #f2cdcd;
      @define-color rosewater #f5e0dc;

      window#waybar {
        transition-property: background-color;
        transition-duration: 0.5s;
        background: transparent;
        border-radius: 11px;
      }

      window#waybar.hidden {
        opacity: 0.2;
      }

      tooltip {
        background: @theme_base_color;
        border-radius: 9px;
      }

      tooltip label {
        color: #cad3f5;
        margin-right: 6px;
        margin-left: 6px;
      }

      /* This section can be use if you want to separate waybar modules */
      .modules-left {
        background: @theme_base_color;
        border: 1px solid @blue;
        padding-right: 16px;
        padding-left: 3px;
        border-radius: 11px;
      }
      .modules-center {
        background: @theme_base_color;
        border: 1px solid @overlay0;
        padding-right: 6px;
        padding-left: 6px;
        border-radius: 11px;
      }
      .modules-right {
        background: @theme_base_color;
        border: 1px solid @blue;
        padding-right: 16px;
        padding-left: 16px;
        border-radius: 11px;
      }

      #backlight,
      #backlight-slider,
      #battery,
      #bluetooth,
      #clock,
      #cpu,
      #disk,
      #idle_inhibitor,
      #keyboard-state,
      #memory,
      #mode,
      #mpris,
      #network,
      #pulseaudio,
      #pulseaudio-slider,
      #taskbar button,
      #taskbar,
      #temperature,
      #tray,
      #window,
      #wireplumber,
      #workspaces,
      #custom-backlight,
      #custom-cycle_wall,
      #custom-gpuinfo,
      #custom-keybinds,
      #custom-keyboard,
      #custom-light_dark,
      #custom-lock,
      #custom-menu,
      #custom-power_vertical,
      #custom-power,
      #custom-swaync,
      #custom-updater,
      #custom-weather,
      #custom-weather.clearNight,
      #custom-weather.cloudyFoggyDay,
      #custom-weather.cloudyFoggyNight,
      #custom-weather.default,
      #custom-weather.rainyDay,
      #custom-weather.rainyNight,
      #custom-weather.severe,
      #custom-weather.showyIcyDay,
      #custom-weather.snowyIcyNight,
      #custom-weather.sunnyDay {
        padding-top: 3px;
        padding-bottom: 3px;
        padding-right: 6px;
        padding-left: 6px;
      }

      #idle_inhibitor {
        color: @blue;
      }

      #bluetooth,
      #backlight {
        color: @blue;
      }

      #battery {
        color: @green;
      }

      @keyframes blink {
        to {
          color: @surface0;
        }
      }

      #battery.critical:not(.charging) {
        background-color: @red;
        color: @theme_text_color;
        animation-name: blink;
        animation-duration: 0.5s;
        animation-timing-function: linear;
        animation-iteration-count: infinite;
        animation-direction: alternate;
        box-shadow: inset 0 -3px transparent;
      }

      #custom-updates {
        color: @blue
      }
      #custom-notification {
        color: #dfdfdf;
        padding: 0px 6px;
        border-radius: 5px;
      }

      #language {
        color: @blue
      }
      #clock {
        color: @yellow;
      }

      #custom-icon {
        font-size: 16px;
        color: #cba6f7;
      }

      #custom-gpuinfo {
        color: @maroon;
      }

      #cpu {
        color: @yellow;
      }

      #custom-keyboard,
      #memory {
        color: @green;
      }

      #disk {
        color: @sapphire;
      }

      #temperature {
        color: @teal;
      }

      #temperature.critical {
        background-color: @red;
      }

      #tray > .passive {
        -gtk-icon-effect: dim;
      }
      #tray > .needs-attention {
        -gtk-icon-effect: highlight;
      }

      #keyboard-state {
        color: @flamingo;
      }

      /* Workspaces are deliberately quiet when empty, readable when occupied,
         and become a solid pill only for the focused workspace. */
      #workspaces {
        padding-left: 3px;
        padding-right: 3px;
      }

      #workspaces button {
        min-width: 19px;
        margin: 3px 1px;
        padding: 0 5px;
        border: none;
        border-radius: 8px;
        box-shadow: none;
        text-shadow: none;
        background: transparent;
        color: @surface2;
        transition: background-color 120ms ease, color 120ms ease, padding 120ms ease;
      }

      #workspaces button:not(.empty) {
        color: @subtext1;
      }

      /* A workspace visible on the other monitor is distinct from the focused one. */
      #workspaces button.visible:not(.active) {
        color: @sapphire;
        background: @surface0;
      }

      #workspaces button:hover {
        color: @text;
        background: @surface1;
      }

      #workspaces button.active {
        min-width: 23px;
        padding-left: 8px;
        padding-right: 8px;
        color: @base;
        background: @peach;
        font-weight: bold;
      }

      #workspaces button.special:not(.active) {
        color: @mauve;
      }

      #workspaces button.urgent {
        color: @base;
        background: @red;
      }

      #taskbar button.active {
        padding-left: 9px;
        padding-right: 9px;
        animation: gradient_f 20s ease-in infinite;
        transition: all 0.3s cubic-bezier(.55,-0.68,.48,1.682);
      }

      #taskbar button:hover {
        padding-left: 3px;
        padding-right: 3px;
        animation: gradient_f 20s ease-in infinite;
        transition: all 0.3s cubic-bezier(.55,-0.68,.48,1.682);
      }

      #custom-cava_mviz {
        color: @pink;
      }

      #cava {
        color: @pink;
      }

      #mpris {
        color: @pink;
      }

      #custom-menu {
        color: @rosewater;
      }

      #custom-power {
        color: @red;
      }

      #custom-updater {
        color: @red;
      }

      #custom-light_dark {
        color: @blue;
      }

      #custom-weather {
        color: @lavender;
      }

      #custom-lock {
        color: @maroon;
      }

      #pulseaudio {
        color: @lavender;
      }

      #pulseaudio.bluetooth {
        color: @pink;
      }
      #pulseaudio.muted {
        color: @red;
      }
      #pulseaudio.microphone {
        color: @teal;
      }
      #pulseaudio.microphone.source-muted {
        color: @overlay0;
      }

      #privacy-item.screenshare {
        color: @yellow;
      }
      #privacy-item.audio-in {
        color: @red;
      }

      #window {
        color: @mauve;
      }

      #custom-waybar-mpris {
        color:@lavender;
      }

      #network {
        color: @blue;
      }
      #network.disconnected,
      #network.disabled {
        background-color: @surface0;
        color: @text;
      }

      #pulseaudio-slider slider {
        min-width: 0px;
        min-height: 0px;
        opacity: 0;
        background-image: none;
        border: none;
        box-shadow: none;
      }

      #pulseaudio-slider trough {
        min-width: 90px;
        min-height: 6px;
        border-radius: 6px;
      }

      #pulseaudio-slider highlight {
        min-height: 11px;
        border-radius: 6px;
      }

      #backlight-slider slider {
        min-width: 0px;
        min-height: 0px;
        opacity: 0;
        background-image: none;
        border: none;
        box-shadow: none;
      }

      #backlight-slider trough {
        min-width: 90px;
        min-height: 11px;
        border-radius: 6px;
      }

      #backlight-slider highlight {
        min-width: 11px;
        border-radius: 6px;
      }
    '';
  };
}
