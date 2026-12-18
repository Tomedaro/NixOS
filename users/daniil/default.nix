{
  bzmenuPackage,
  chatgptDesktopPackage,
  claudeDesktopExtraSource,
  claudeDesktopOfficialPackage,
  choices,
  devShellsPath,
  hyprlandPackage,
  hyprwhsprPackage,
  nixpkgsSource,
  nixvimPackages,
  nvixSnacksModule,
  nvchadModule,
  perseverancePlanPackage,
  perseverancePanelPackage,
  spicetifyModule,
  spicetifyPackages,
  thunderbirdTheme,
  userSelections,
  ytXPackage,
}: let
  selectChoice = kind: set: name: let
    choice = set.${name} or (throw "Unknown ${kind} choice: ${name}");
  in
    if choice.status == "supported"
    then choice
    else throw "${kind} choice '${name}' is ${choice.status}: ${choice.reason}";

  terminalChoice = selectChoice "terminal" choices.terminals userSelections.terminal;
  editorChoice = selectChoice "editor" choices.editors userSelections.editor;
  browserChoice = selectChoice "browser" choices.browsers userSelections.browser;
  fileManagerChoice = selectChoice "file manager" choices.fileManagers userSelections.fileManager;
  shellChoice = selectChoice "shell" choices.shells userSelections.shell;
  desktopChoice = selectChoice "desktop" choices.desktops userSelections.desktop;

  homeModuleArgs = {
    inherit choices devShellsPath nixpkgsSource nixvimPackages nvchadModule nvixSnacksModule;
    inherit
      (userSelections)
      bar
      browser
      clock24h
      fileManager
      kbdLayout
      lockWallpaper
      terminal
      wallpaper
      waybarTheme
      ;
  };
in {
  _class = "homeManager";

  imports =
    [
      (import ./packages.nix {inherit bzmenuPackage ytXPackage;})
      (import ./chatgpt-desktop.nix {
        officialPackage = chatgptDesktopPackage;
        hyprland = userSelections.desktop == "hyprland";
      })
      (import ./claude-desktop.nix {
        extraSource = claudeDesktopExtraSource;
        officialPackage = claudeDesktopOfficialPackage;
        hyprland = userSelections.desktop == "hyprland";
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
      (terminalChoice.homeModule homeModuleArgs)
      (editorChoice.homeModule homeModuleArgs)
      (fileManagerChoice.homeModule homeModuleArgs)
      (shellChoice.homeModule homeModuleArgs)
      (desktopChoice.homeModule homeModuleArgs)
    ]
    ++ (
      if userSelections.desktop == "hyprland"
      then [(import ./hyprwhspr.nix {inherit hyprlandPackage hyprwhsprPackage;})]
      else []
    )
    ++ (
      if userSelections.games
      then [../../modules/programs/games/mangohud.nix]
      else []
    );

  home.sessionVariables = {
    EDITOR = editorChoice.command;
    VISUAL = editorChoice.command;
    BROWSER = browserChoice.command;
    TERMINAL = terminalChoice.command;
  };

  # Reusable personal Home Manager baseline. Installation-specific compatibility
  # state (home.stateVersion) belongs to the concrete user@host integration.
  programs.home-manager.enable = true;
  xdg.enable = true;
}
