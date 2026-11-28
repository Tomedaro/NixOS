# Local-only activity tracking for Perseverance AI (Phase 2 observation).
# aw-server-rust listens on 127.0.0.1:5600 and stores data under
# ~/.local/share/activitywatch; awatcher records the active window and AFK
# state on Hyprland/Wayland.
{
  lib,
  pkgs,
  ...
}: {
  services.activitywatch = {
    enable = true;
    package = pkgs.aw-server-rust;
    watchers.awatcher.package = pkgs.awatcher;
  };

  # The watcher needs the Wayland/Hyprland session environment, so it must
  # start with the graphical session rather than with the user manager.
  systemd.user.services.activitywatch-watcher-awatcher = {
    Unit = {
      PartOf = ["graphical-session.target"];
      After = ["graphical-session.target"];
    };
    Service = {
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = lib.mkForce ["graphical-session.target"];
  };
}
