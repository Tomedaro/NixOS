{lib, ...}: let
  inherit (lib) mkOption types;
  choices = import ../../lib/choices.nix;
  supportedChoiceNames = set:
    builtins.attrNames (lib.filterAttrs (_: choice: choice.status == "supported") set);
  selectableBarNames = set:
    builtins.attrNames (lib.filterAttrs (_: choice:
        choice.status
        == "supported"
        || (choice.status == "experimental" && (choice.selectable or false)))
      set);
in {
  options.workstation = {
    user.name = mkOption {
      type = types.str;
      description = "Primary workstation user name.";
    };

    network.trustedConnectionUuids = mkOption {
      type = types.listOf (types.strMatching "^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}$");
      default = [];
      description = ''
        Existing NetworkManager connection UUIDs that should receive the
        firewalld home zone at runtime. Profiles not listed here remain in
        firewalld's default zone.
      '';
    };

    network.ankiSyncHostname = mkOption {
      type = types.str;
      description = "Public DNS hostname for the self-hosted Anki HTTPS endpoint.";
    };

    desktop = {
      environment = mkOption {
        type = types.enum (supportedChoiceNames choices.desktops);
        description = "Supported desktop/window-manager selection.";
      };

      bar = mkOption {
        type = types.enum (selectableBarNames choices.hyprlandBars);
        description = "Hyprland shell/bar selection; selectable experimental entries are explicit opt-ins.";
      };

      waybarTheme = mkOption {
        type = types.enum (supportedChoiceNames choices.waybarThemes);
        description = "Waybar configuration variant.";
      };
    };

    appearance = {
      sddmTheme = mkOption {
        type = types.enum [
          "astronaut"
          "black_hole"
          "purple_leaves"
          "jake_the_dog"
          "hyprland_kath"
        ];
        description = "Embedded SDDM Astronaut theme.";
      };

      wallpaper = mkOption {
        type = types.str;
        description = "Default wallpaper filename.";
      };

      lockWallpaper = mkOption {
        type = types.str;
        description = "Lock-screen wallpaper filename.";
      };
    };

    apps = {
      terminal = mkOption {
        type = types.enum (supportedChoiceNames choices.terminals);
        description = "Default terminal selection.";
      };

      editor = mkOption {
        type = types.enum (supportedChoiceNames choices.editors);
        description = "Default editor selection.";
      };

      browser = mkOption {
        type = types.enum (supportedChoiceNames choices.browsers);
        description = "Default browser selection.";
      };

      fileManager = mkOption {
        type = types.enum (supportedChoiceNames choices.fileManagers);
        description = "Default terminal file manager selection.";
      };

      shell = mkOption {
        type = types.enum (supportedChoiceNames choices.shells);
        description = "Login shell selection.";
      };
    };

    features.gaming = mkOption {
      type = types.bool;
      description = "Whether gaming support is included in the host configuration.";
    };

    hardware = {
      videoDriver = mkOption {
        type = types.enum (supportedChoiceNames choices.videoDrivers);
        description = "GPU driver module selection.";
      };

      bluetooth = mkOption {
        type = types.bool;
        description = "Whether Bluetooth hardware support is enabled.";
      };
    };

    keyboard = mkOption {
      description = "Ordered keyboard layouts and hardware-specific variants.";
      default = import ../desktop/hyprland/keyboard-policy.nix;
      type = types.submodule {
        options = {
          defaultProfile = mkOption {type = types.str;};
          capsOptions = mkOption {type = types.str;};
          shortcut = mkOption {type = types.str;};
          profiles = mkOption {
            type = types.listOf (types.submodule {
              options = {
                id = mkOption {type = types.strMatching "[a-z][a-z0-9-]*";};
                label = mkOption {type = types.str;};
                short = mkOption {type = types.str;};
                layout = mkOption {type = types.str;};
                variant = mkOption {
                  type = types.str;
                  default = "";
                };
              };
            });
          };
          devices = mkOption {
            type = types.attrsOf (types.attrsOf types.str);
            default = {};
          };
        };
      };
    };

    localization = {
      timeZone = mkOption {
        type = types.str;
        description = "IANA timezone.";
      };

      locale = mkOption {
        type = types.str;
        description = "Default locale.";
      };

      clock24h = mkOption {
        type = types.bool;
        description = "Whether desktop clocks use 24-hour formatting.";
      };

      xkbLayout = mkOption {
        type = types.str;
        description = "XKB keyboard layout.";
      };

      xkbVariant = mkOption {
        type = types.str;
        description = "XKB keyboard variant.";
      };

      consoleKeymap = mkOption {
        type = types.str;
        description = "Linux console keymap.";
      };
    };
  };

  options.workstationInternal.browser.systemPackages = mkOption {
    type = types.listOf types.package;
    default = [];
    internal = true;
    description = ''
      System packages supplied by the selected browser integration. The host
      package aggregator appends this list at its stable browser boundary.
    '';
  };
}
