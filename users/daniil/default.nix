{
  bzmenuPackage,
  chatgptDesktopPackage,
  claudeDesktopExtraSource,
  claudeDesktopOfficialPackage,
  devShellsPath,
  hyprlandPackage,
  hyprwhsprPackage,
  nixvimPackages,
  nvixSnacksModule,
  perseverancePlanPackage,
  perseverancePanelPackage,
  spicetifyModule,
  spicetifyPackages,
  thunderbirdTheme,
  ytXPackage,
}: {
  lib,
  osConfig,
  ...
}: {
  _class = "homeManager";

  imports =
    [
      (import ./packages.nix {inherit bzmenuPackage ytXPackage;})
      (import ./chatgpt-desktop.nix {officialPackage = chatgptDesktopPackage;})
      (import ./claude-desktop.nix {
        extraSource = claudeDesktopExtraSource;
        officialPackage = claudeDesktopOfficialPackage;
      })
      ../../modules/programs/media/discord
      ../../modules/programs/cli/starship
      ../../modules/programs/cli/tmux
      ../../modules/programs/cli/lazygit
      ../../modules/programs/cli/cava
      ../../modules/programs/cli/direnv
      ../../modules/programs/cli/btop
      ../../modules/programs/media/obs-studio
      ../../modules/programs/media/mpv
      ../../modules/services/activitywatch
      (import ../../modules/services/perseverance {
        planPackage = perseverancePlanPackage;
        panelPackage = perseverancePanelPackage;
      })
      (import ../../modules/programs/media/spicetify {
        inherit spicetifyModule spicetifyPackages;
      })
      (import ../../modules/programs/media/thunderbird {
        inherit thunderbirdTheme;
      })
      ../../modules/programs/terminal/kitty
      (import ../../modules/programs/editor/nixvim {inherit nixvimPackages nvixSnacksModule;})
      ../../modules/programs/cli/yazi
      (import ../../modules/programs/shell/zsh {inherit devShellsPath;})
      ../../modules/desktop/hyprland
      (import ./hyprwhspr.nix {inherit hyprlandPackage hyprwhsprPackage;})
    ]
    ++ lib.optional osConfig.workstation.features.gaming ../../modules/programs/games/mangohud.nix;

  home.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
    BROWSER = "zen-beta";
    TERMINAL = "kitty";
  };

  # Reusable personal Home Manager baseline. Installation-specific compatibility
  # state (home.stateVersion) belongs to the concrete user@host integration.
  programs.home-manager.enable = true;
  xdg.enable = true;
}
