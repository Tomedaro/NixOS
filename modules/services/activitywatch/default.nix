# Local-only activity tracking for Perseverance AI (Phase 2 observation).
# aw-server-rust listens on 127.0.0.1:5600 and stores data under
# ~/.local/share/activitywatch; awatcher records the active window and AFK
# state on Hyprland/Wayland.
#
# Super+Alt+I (activitywatch-toggle) pauses or resumes recording. A pause is a
# flag file, so it survives logout and reboot until resumed; the server keeps
# running and readers see the data as stale ("unknown"), never as idle.
{
  lib,
  pkgs,
  ...
}: let
  pausedFlag = ".local/state/activitywatch-paused";
  toggle = pkgs.writeShellApplication {
    name = "activitywatch-toggle";
    runtimeInputs = [pkgs.libnotify];
    text = ''
      flag="$HOME/${pausedFlag}"
      unit=activitywatch-watcher-awatcher.service
      if [ -e "$flag" ]; then
        rm -f "$flag"
        systemctl --user start "$unit"
        notify-send --app-name=ActivityWatch --expire-time=4000 "Activity recording resumed"
      else
        mkdir -p "$(dirname "$flag")"
        touch "$flag"
        systemctl --user stop "$unit"
        notify-send --app-name=ActivityWatch --expire-time=4000 "Activity recording paused" \
          "Stays paused after logout and reboot. Super+Alt+I resumes."
      fi
    '';
  };
in {
  home.packages = [toggle];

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
      # Paused with activitywatch-toggle: skip starting at login or on rebuild.
      ConditionPathExists = "!%h/${pausedFlag}";
    };
    Service = {
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = lib.mkForce ["graphical-session.target"];
  };
}
