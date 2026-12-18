# Callable as import ./package.nix { inherit pkgs lib; hyprlandPackage = ...; clock24h = true; }.
{
  pkgs,
  lib,
  hyprlandPackage,
  clock24h ? true,
  keyboardPolicy ? import ../../keyboard-policy.nix,
}: let
  # v0.3.2 omits Audio/Source/Virtual, including EasyEffects microphones.
  # Drop this patch when the pinned upstream classifier handles that class.
  quickshell = pkgs.quickshell.overrideAttrs (previous: {
    patches =
      (previous.patches or [])
      ++ [
        ./pipewire-virtual-source.patch
      ];
  });
  appearance = import ../../../../themes/amber-cathode.nix;
  theme = pkgs.replaceVars ./Theme.qml.in (appearance.palette
    // {
      fontFamily = appearance.font.mono;
      uiSize = toString appearance.font.uiSize;
      spacing = toString appearance.geometry.spacing;
      padding = toString appearance.geometry.padding;
      controlHeight = toString appearance.geometry.controlHeight;
      barHeight = toString appearance.geometry.barHeight;
      cornerRadius = toString appearance.geometry.controlRadius;
      popupRadius = toString appearance.geometry.popupRadius;
    });
  gpuinfo = pkgs.callPackage ../../scripts/gpuinfo.nix {};
  arrange = pkgs.callPackage ../../scripts/window-layouts.nix {inherit hyprlandPackage;};
  keyboard = pkgs.callPackage ../../scripts/keyboard.nix {
    inherit hyprlandPackage;
    policy = keyboardPolicy;
  };
  plugin = import ../../hyprtrizone.nix {inherit pkgs lib hyprlandPackage;};
  layoutPlugin = pkgs.writeText "instrument-layout-plugin.lua" (import ../../layout-plugin.nix {inherit lib plugin;});
  systemStatus = pkgs.writeShellScriptBin "instrument-system-status" ''
    exec ${lib.getExe pkgs.python3} ${./bar/system-status.py}
  '';
  configDirectory = pkgs.runCommand "instrument-bar-config" {} ''
    mkdir -p "$out/bar" "$out/gallery"
    cp ${./shell.qml} "$out/shell.qml"
    cp ${./preview.qml} "$out/preview.qml"
    cp ${theme} "$out/Theme.qml"
    cp ${./HyprlandState.qml} "$out/HyprlandState.qml"
    cp -r ${./components} "$out/components"
    cp -r ${./bar}/. "$out/bar/"
    cp ${./gallery/Gallery.qml} "$out/gallery/Gallery.qml"
  '';
  configPath = "${configDirectory}/shell.qml";
  launcher = pkgs.writeShellScriptBin "instrument-bar" ''
    export PATH=${lib.makeBinPath [
      hyprlandPackage
      quickshell
      pkgs.swaynotificationcenter
      pkgs.pavucontrol
      pkgs.systemd
      pkgs.python3
      pkgs.pipewire
      pkgs.cava
      pkgs.playerctl
      pkgs.networkmanager
      pkgs.networkmanagerapplet
      pkgs.bluez
      pkgs.blueman
      pkgs.brightnessctl
      gpuinfo
      arrange
      systemStatus
      keyboard
    ]}:$PATH
    # Native tray menus use QWidget palettes; QML colors do not affect them.
    export QT_QPA_PLATFORMTHEME=gtk3
    export QT_STYLE_OVERRIDE=Fusion
    export INSTRUMENT_CLOCK_24H=${
      if clock24h
      then "1"
      else "0"
    }
    exec ${lib.getExe quickshell} --path ${lib.escapeShellArg configPath}
  '';
  toggle = pkgs.writeShellScriptBin "instrument-bar-toggle" ''
    exec ${lib.getExe quickshell} --path ${lib.escapeShellArg configPath} ipc call bar toggle
  '';
  preview = pkgs.writeShellScriptBin "instrument-preview" ''
    export PATH=${lib.makeBinPath [hyprlandPackage quickshell]}:$PATH
    exec ${lib.getExe quickshell} --path ${lib.escapeShellArg "${configDirectory}/preview.qml"}
  '';
  check = pkgs.writeShellApplication {
    name = "instrument-check";
    runtimeInputs = [hyprlandPackage quickshell pkgs.python3 pkgs.pipewire pkgs.wireplumber];
    text = ''
      export QUICKSHELL_BINARY=${lib.getExe quickshell}
      export INSTRUMENT_SOURCE=${configDirectory}
      exec python3 -m unittest discover --start-directory ${./tests} --pattern 'test_*.py' --verbose
    '';
  };
  compositorAppearance = pkgs.writeText "instrument-appearance.lua" (import ../../appearance.nix {inherit lib;});
  trial = pkgs.callPackage ./trial.nix {
    inherit lib hyprlandPackage launcher toggle arrange;
    appearance = compositorAppearance;
    layouts = ../../lua/window-layouts.lua;
    workspaceLayouts = ../../lua/workspace-layouts.lua;
  };
  layoutTrial = pkgs.callPackage ./layout-trial.nix {
    inherit lib hyprlandPackage plugin layoutPlugin arrange;
    layouts = ../../lua/window-layouts.lua;
    workspaceLayouts = ../../lua/workspace-layouts.lua;
  };
in {
  inherit configDirectory configPath launcher toggle quickshell preview check arrange trial plugin layoutPlugin layoutTrial keyboard;
}
