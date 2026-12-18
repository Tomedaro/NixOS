# Claude Desktop Extra: Anthropic's official Linux app (app.asar from the
# signed .deb) plus the claude-desktop-extra patch layer, repackaged by the
# pinned upstream expression. See docs/claude-desktop.md.
{
  lib,
  callPackage,
  # The Electron major Anthropic ships in the .deb; preInstall checks it.
  # Bump this attribute when that check fails after an update.
  electron_45,
  # Pinned claude-desktop-extra checkout (flake input, flake = false).
  source,
  # Keep the bundled Computer Use bridges (wlroots/X11/GNOME/KDE).
  computerUse ? false,
}: let
  electron = electron_45;
in
  (callPackage "${source}/packaging/nix/package.nix" {
    inherit electron;
    # The app installs and pins its own Claude Code engine for the Code tab.
    claude-code = null;
    # Fallbacks for other desktops, MCP runtimes and the GNOME search provider.
    # callPackage would otherwise auto-fill these optional arguments.
    gjs = null;
    imagemagick = null;
    nodejs = null;
    spectacle = null;
    ydotool = null;
  }).overrideAttrs (old: {
    preInstall =
      (old.preInstall or "")
      + ''
        # Anthropic's .deb records the Electron it was built for. Running the
        # app on another major has broken features before; fail the build and
        # move the call-site Electron instead.
        expected="$(cut -d. -f1 claude-desktop/version)"
        if [ "$expected" != "${lib.versions.major electron.version}" ]; then
          echo "claude-desktop: app expects Electron $expected, got ${electron.version}" >&2
          exit 1
        fi
      '';

    postInstall =
      (old.postInstall or "")
      + lib.optionalString (!computerUse) ''
        # Without a bridge the patched executor has no screenshot or input
        # backend on this host, so Computer Use stays unavailable.
        rm -f $out/lib/claude-desktop/resources/{x11,wlroots,gnome-portal,kwin-portal}-bridge
      '';
  })
