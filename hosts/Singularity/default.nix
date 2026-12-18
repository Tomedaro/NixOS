{
  config,
  inputs,
  pkgs,
  self,
  ...
}: let
  username = "daniil";
  system = pkgs.stdenv.hostPlatform.system;
in {
  imports = [
    ../../modules/options/workstation.nix
    ../../modules/policy.nix
    ./hardware-configuration.nix
    ./storage.nix
    ./boot.nix
    ./network.nix
    ./host-packages.nix
    # Zen's package and native-messaging integration are system-owned. Its
    # profile module is deliberately not composed while mutable profile
    # adoption is deferred; see docs/browser-ownership.md.
    ../../modules/programs/browser/zen-beta/system.nix

    # Baseline modules
    ../../modules/scripts
    ../../modules/core/boot.nix
    ../../modules/core/fonts.nix
    ../../modules/core/hardware.nix
    ../../modules/core/network.nix
    ../../modules/core/dns.nix
    ../../modules/core/nh.nix
    ../../modules/core/packages.nix
    ../../modules/core/sddm.nix
    ../../modules/core/security.nix
    ../../modules/core/services.nix
    ../../modules/services/syncthing
    ../../modules/core/system.nix
    ../../modules/core/users.nix

    ../../modules/hardware/video/intel.nix
    ../../modules/desktop/hyprland/system.nix

    ../../modules/programs/cli/omp
    ../../modules/programs/claude-desktop/system.nix
    ../../modules/programs/misc/tlp
    ../../modules/programs/misc/thunar
    ../../modules/programs/misc/virt-manager
    ../../modules/programs/anki

    # Gated by workstation.features.gaming.
    ../../modules/programs/games
    ../../modules/core/flatpak.nix
    ../../modules/programs/games/geforce-now
  ];

  workstation = {
    user.name = username;
    desktop.bar = "quickshell";

    appearance = {
      sddmTheme = "astronaut"; # astronaut, black_hole, purple_leaves, jake_the_dog, hyprland_kath
      wallpaper = "instrument-cathode.webp"; # Change with SUPER + SHIFT + W
      lockWallpaper = "instrument-cathode.webp";
    };

    features.gaming = true;
    hardware.bluetooth = true;

    # Public DNS name used by the HTTPS reverse proxy for self-hosted Anki sync.
    network.ankiSyncHostname = "ankisync.ddns.net";

    localization = {
      timeZone = "Europe/Paris";
      locale = "en_GB.UTF-8";
      clock24h = true;
      xkbLayout = "us";
      xkbVariant = "colemak_dh_ortho";
      consoleKeymap = "colemak";
    };
  };

  # Concrete Home Manager installation for daniil on Singularity. The reusable
  # user module intentionally does not own compatibility state.
  home-manager.users.${username} = {
    imports = [
      (import ../../users/daniil {
        bzmenuPackage = inputs.bzmenu.packages.${system}.default;
        chatgptDesktopPackage = inputs.llm-agents.packages.${system}.chatgpt;
        claudeDesktopExtraSource = inputs.claude-desktop-extra;
        claudeDesktopOfficialPackage = inputs.llm-agents.packages.${system}.claude-desktop;
        hyprlandPackage = config.programs.hyprland.package;
        hyprwhsprPackage = pkgs.callPackage ../../pkgs/hyprwhspr {
          upstreamPackage = inputs.hyprwhspr.packages.${system}.hyprwhspr-qwen;
          hyprlandPackage = config.programs.hyprland.package;
        };
        devShellsPath = "${self}/dev-shells";
        nixvimPackages = inputs.nixvim.packages;
        nvixSnacksModule = inputs.nixvim.nvixPlugins.snacks;
        perseverancePlanPackage = inputs.perseverance-ai.packages.${system}.plan;
        perseverancePanelPackage = inputs.perseverance-ai.packages.${system}.panel;
        spicetifyModule = inputs.spicetify-nix.homeManagerModules.default;
        spicetifyPackages = inputs.spicetify-nix.legacyPackages;
        thunderbirdTheme = inputs.thunderbird-catppuccin;
        ytXPackage = inputs.yt-x.packages.${system}.default;
      })
    ];
    home.stateVersion = "26.05";
  };

  # Compatibility baseline belongs to this concrete NixOS installation.
  # Keep the migrated value stable; see docs/state-version-26.05.md.
  system.stateVersion = "26.05";

  programs.kdeconnect = {
    enable = true;
    package = pkgs.valent;
  };
}
