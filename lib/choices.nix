let
  supported = module: extra:
    {
      inherit module;
      status = "supported";
    }
    // extra;

  # User-facing choices expose a dependency constructor. Most simply return a
  # module path; choices with external dependencies bind only what they need.
  supportedHome = homeModulePath: extra:
    {
      homeModule = _: homeModulePath;
      status = "supported";
    }
    // extra;

  supportedHomeWith = homeModule: extra:
    {
      inherit homeModule;
      status = "supported";
    }
    // extra;

  supportedHybridWith = module: homeModule: extra:
    {
      inherit module homeModule;
      status = "supported";
    }
    // extra;

  supportedBrowserWith = module: profileModule: profileReason: extra:
    {
      inherit module profileModule profileReason;
      packageOwner = "system";
      profileStatus = "deferred";
      status = "supported";
    }
    // extra;
in {
  desktops = {
    hyprland =
      supportedHybridWith
      ../modules/desktop/hyprland/system.nix
      (
        {
          bar,
          browser,
          choices,
          clock24h,
          fileManager,
          lockWallpaper,
          terminal,
          wallpaper,
          waybarTheme,
          ...
        }:
          import ../modules/desktop/hyprland {
            inherit
              bar
              browser
              choices
              clock24h
              fileManager
              lockWallpaper
              terminal
              wallpaper
              waybarTheme
              ;
          }
      )
      {};
  };

  hyprlandBars = {
    waybar =
      supportedHomeWith
      (
        {
          choices,
          clock24h,
          terminal,
          waybarTheme,
          ...
        }:
          import ../modules/desktop/hyprland/programs/waybar {
            inherit choices clock24h terminal waybarTheme;
          }
      )
      {
        providesNotifications = false;
      };
    quickshell =
      supportedHomeWith
      (
        {clock24h, ...}:
          import ../modules/desktop/hyprland/programs/quickshell {inherit clock24h;}
      )
      {
        providesNotifications = false;
      };
  };

  waybarThemes = {
    minimal =
      supportedHomeWith
      (
        {clock24h, ...}:
          import ../modules/desktop/hyprland/programs/waybar/minimal.nix {inherit clock24h;}
      )
      {};
  };

  terminals = {
    kitty = supportedHome ../modules/programs/terminal/kitty {command = "kitty";};
  };

  editors = {
    nixvim =
      supportedHomeWith
      (
        {
          nixvimPackages,
          nvixSnacksModule,
          terminal,
          ...
        }:
          import ../modules/programs/editor/nixvim {
            inherit nixvimPackages nvixSnacksModule terminal;
          }
      )
      {command = "nvim";};
  };

  browsers = {
    zen-beta =
      supportedBrowserWith
      ../modules/programs/browser/zen-beta/system.nix
      (
        {
          betterfoxSource,
          zenBrowserModule,
          ...
        }:
          import ../modules/programs/browser/zen-beta {
            inherit betterfoxSource zenBrowserModule;
          }
      )
      "The existing mutable Zen profile and XDG MIME/default state must be inventoried, backed up, and validated before Home Manager may write profiles.ini or profile files."
      {command = "zen-beta";};
  };

  fileManagers = {
    yazi = supportedHome ../modules/programs/cli/yazi {};
  };

  shells = {
    zsh =
      supportedHomeWith
      (
        {devShellsPath, ...}:
          import ../modules/programs/shell/zsh {inherit devShellsPath;}
      )
      {packageName = "zsh";};
  };

  videoDrivers = {
    intel = supported ../modules/hardware/video/intel.nix {};
  };
}
