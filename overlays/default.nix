{inputs, ...}: {
  default = final: prev:
    (import ../pkgs {pkgs = final;})
    // {
      # Hyprland is pinned close to upstream and uses the Lua config/dispatcher API.
      # Pin Waybar from upstream as well so its Hyprland module tracks that API.
      waybar = inputs.waybar.packages.${final.stdenv.hostPlatform.system}.default;

      sedutil = prev.sedutil.overrideAttrs (old: {
        postPatch =
          (old.postPatch or "")
          + ''
            # Automake 1.19 owns .INTERMEDIATE. BUILT_SOURCES and CLEANFILES
            # already generate and clean Version.h without redefining that target.
            substituteInPlace Makefile.am \
              --replace-fail '.INTERMEDIATE: linux/Version.h' ""
          '';
      });

      vesktop = prev.vesktop.override {
        withSystemVencord = false;
        withMiddleClickScroll = true;
      };
      discord = prev.discord.override {
        withVencord = true;
        withOpenASAR = true;
        enableAutoscroll = true;
      };
    };
}
