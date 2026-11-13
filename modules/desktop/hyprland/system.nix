{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: let
  hyprlandPackage = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
  hyprlandPkgs = inputs.hyprland.inputs.nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system};
  monitorBrightness = pkgs.callPackage ./scripts/monitor-brightness.nix {inherit hyprlandPackage;};
in {
  # Hyprland's pinned Mesa userspace must match the drivers loaded at runtime.
  # Keep 64-bit and Steam/Proton 32-bit drivers together, and only affect Intel+Hyprland.
  hardware.graphics = lib.mkIf (config.workstation.hardware.videoDriver == "intel") {
    package = hyprlandPkgs.mesa;
    package32 = hyprlandPkgs.pkgsi686Linux.mesa;
  };

  environment.systemPackages = with pkgs; [
    pavucontrol
    swappy
    cliphist
    wl-clipboard
    wl-clip-persist
    brightnessctl
    ddcutil
    monitorBrightness
    playerctl
    pamixer
    hyprsunset
    hyprpicker
    # Runtime dialogs must follow the compositor's pinned dependency cohort.
    inputs.hyprland.inputs.hyprland-guiutils.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  systemd.user.services.hyprpolkitagent = {
    description = "Hyprpolkitagent - Polkit authentication agent";
    wantedBy = ["graphical-session.target"];
    wants = ["graphical-session.target"];
    after = ["graphical-session.target"];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.hyprpolkitagent}/libexec/hyprpolkitagent";
      Restart = "on-failure";
      RestartSec = 1;
      TimeoutStopSec = 10;
    };
  };

  services.displayManager.defaultSession = "hyprland";

  programs.hyprland = {
    enable = true;
    package = hyprlandPackage;
    portalPackage = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.xdg-desktop-portal-hyprland;
    # withUWSM = true;
  };
}
