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
      lact = prev.lact.overrideAttrs (old: {
        postPatch =
          (old.postPatch or "")
          + ''
            # libdisplay-info 0.4.0 breaks the vendored libdisplay-info-sys 0.3.0 version constraint.
            # Keep this compatibility patch only while the pinned package still needs it.
            sed -i 's|< 0.4.0|< 0.5.0|g' "$cargoDepsCopy/source-registry-0/libdisplay-info-sys-0.3.0/Cargo.toml"
          '';
      });
    };
}
