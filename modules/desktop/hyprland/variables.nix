{
  bar,
  browser,
  capslockAsEscape,
  clock24h,
  fileManager,
  kbdLayout,
  kbdVariant,
  terminal,
}: {
  lib,
  osConfig,
  pkgs,
  ...
}: let
  inherit (lib) getExe;
  capslockAsESC = capslockAsEscape;
  windowLayouts = pkgs.callPackage ./scripts/window-layouts.nix {
    hyprlandPackage = osConfig.programs.hyprland.package;
  };
  # Import script modules
  # autowaybar = pkgs.callPackage ./scripts/autowaybar.nix { };
  autoclicker = pkgs.callPackage ./scripts/autoclicker.nix {};
  batterynotify = pkgs.callPackage ./scripts/batterynotify.nix {};
  clipmanager = pkgs.callPackage ./scripts/clipmanager.nix {};
  fileManagerScript = pkgs.callPackage ./scripts/file-manager.nix {inherit terminal;};
  gamemode = pkgs.callPackage ./scripts/gamemode.nix {};
  keyboardswitch = pkgs.callPackage ./scripts/keyboardswitch.nix {};
  keybinds-yad = pkgs.callPackage ./scripts/keybinds-yad.nix {
    inherit browser terminal fileManager;
  };
  # keybinds-rofi = pkgs.callPackage ./scripts/keybinds-yad.nix { };
  # mediactrl = pkgs.callPackage ./scripts/mediactrl.nix { };
  launcher = pkgs.callPackage ../../scripts/launcher.nix {inherit lib pkgs terminal;};
  rofimusic = pkgs.callPackage ./scripts/rofimusic.nix {};
  rotate-monitor = pkgs.callPackage ./scripts/rotate-monitor.nix {};
  screen-record = pkgs.callPackage ./scripts/screen-record.nix {};
  screenshot = pkgs.callPackage ./scripts/screenshot.nix {};
  zoom = pkgs.callPackage ./scripts/zoom.nix {};
  quickshellBar = import ./programs/quickshell/package.nix {
    inherit lib pkgs clock24h;
    hyprlandPackage = osConfig.programs.hyprland.package;
  };
  barStart =
    if bar == "quickshell"
    then "${pkgs.systemd}/bin/systemctl --user start instrument-bar.service"
    else bar;
  barToggle =
    if bar == "quickshell"
    then getExe quickshellBar.toggle
    else "${pkgs.procps}/bin/pkill -x 'waybar|[.]waybar-wrapped' || waybar";
in {
  _class = "homeManager";
  home.packages = [windowLayouts];

  xdg.configFile."hypr/appearance.lua".text = import ./appearance.nix {inherit lib;};
  xdg.configFile."hypr/layout-plugin.lua".source = quickshellBar.layoutPlugin;

  xdg.configFile."hypr/variables.lua" = {
    text = ''
      -- Scripts
      autoclicker = "${getExe autoclicker}"
      batterynotify = "${getExe batterynotify}"
      clipmanager = "${getExe clipmanager}"
      fileManagerScript = "${getExe fileManagerScript}"
      gamemode = "${getExe gamemode}"
      keyboardswitch = "${getExe keyboardswitch}"
      keybinds_yad = "${getExe keybinds-yad}"
      rofimusic = "${getExe rofimusic}"
      rotate_monitor = "${getExe rotate-monitor}"
      screen_record = "${getExe screen-record}"
      screenshot = "${getExe screenshot}"
      zoom = "${getExe zoom}"
      instrument_arrange = "${getExe windowLayouts}"

      mainMod = "SUPER"
      launcher = "${getExe launcher}"
      bar = "${barStart}"
      bar_toggle = "${barToggle}"
      term = "${terminal}"
      editor = "code --disable-gpu"
      browser = "${browser}"
      fileManager = "${fileManager}"
      capslockAsESC = ${lib.boolToString capslockAsESC}
      kbdLayout = "${kbdLayout}"
      kbdVariant = "${kbdVariant}"
    '';
  };
}
