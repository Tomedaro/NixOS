{
  spicetifyModule,
  spicetifyPackages,
}: {pkgs, ...}: let
  spicePkgs = spicetifyPackages.${pkgs.stdenv.hostPlatform.system};
  termspot = pkgs.fetchFromGitHub {
    owner = "fdeox";
    repo = "termspot";
    rev = "5b1ded9948009bbe32e4e6d05295114a339a600d";
    hash = "sha256-XMHzmc5iiRyIXKDmzsMad9mneCwOvK+oDdJAoYpKqNs=";
  };
in {
  _class = "homeManager";

  imports = [spicetifyModule];
  home.file.".local/share/licenses/termspot/LICENSE".source = "${termspot}/LICENSE";

  programs.spicetify = {
    enable = true;
    wayland = true;

    # Preserve TermSpot's own layout, typography, CRT effects and settings.
    theme = {
      name = "termspot";
      src = termspot;
      injectThemeJs = true;
    };
    colorScheme = "FdeoxAmber";

    # spotifywm is X11-only and noisy under Hyprland/Wayland; Hyprland
    # already matches Spotify without LD_PRELOAD window-class patching.
    windowManagerPatch = false;

    enabledExtensions = with spicePkgs.extensions; [
      adblockify
      hidePodcasts
      shuffle
      beautifulLyrics
      sleepTimer
      volumePercentage
    ];

    # Marketplace is browse/discover only in this flake-managed setup:
    # extensions must stay declared here to persist reproducibly.
    enabledCustomApps = with spicePkgs.apps; [
      marketplace
      newReleases
      lyricsPlus
    ];
  };
}
