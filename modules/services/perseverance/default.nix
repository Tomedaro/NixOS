# Perseverance AI: Super+I opens the read-only Today window (`perseverance-launch`);
# its Plan button and the morning/evening reminders open the planner
# (`perseverance-open`). Both are pinned packages (flake input `perseverance-ai`),
# so launching never evaluates, downloads or builds anything and works offline;
# the system generation keeps them from being garbage-collected. Updating them
# needs a lock update and a rebuild.
# Reminders are deterministic (no model call) and are skipped when a planning
# session already happened in that part of the day.
{
  planPackage,
  todayPackage,
}: {pkgs, ...}: let
  plan = "${planPackage}/bin/perseverance-plan";
  open = pkgs.writeShellScriptBin "perseverance-open" ''
    exec kitty --class perseverance-plan --title Perseverance -e sh -c \
      '${plan} || { printf "\nPress Enter to close."; read -r _; }'
  '';
  # Single-instance GTK window (a second launch raises it); the planner if it cannot start.
  launch = pkgs.writeShellScriptBin "perseverance-launch" ''
    ${todayPackage}/bin/perseverance-today --plan-command ${open}/bin/perseverance-open \
      || exec ${open}/bin/perseverance-open
  '';
  reminder = kind: time: {
    services."perseverance-remind-${kind}" = {
      Unit = {
        Description = "Perseverance ${kind} planning reminder";
        # A running reminder is a oneshot still waiting (up to 60 minutes) on its
        # notification. Restarting it on a definition change would block Home
        # Manager activation until it exits and re-show the notification; the
        # new definition takes effect on the next timer run instead.
        X-SwitchMethod = "keep-old";
      };
      Service = {
        Type = "oneshot";
        # kitty and the session's notification daemon come from the user profile.
        Environment = "PATH=${open}/bin:/run/current-system/sw/bin:/etc/profiles/per-user/%u/bin";
        ExecStart = "${plan} --remind ${kind} --open perseverance-open";
        # The notification waits up to 60 minutes for a click.
        TimeoutStartSec = "75min";
      };
    };
    timers."perseverance-remind-${kind}" = {
      Unit.Description = "Perseverance ${kind} planning reminder";
      # Persistent: a reminder missed while asleep still fires on wake, and is skipped if no longer useful.
      Timer = {
        OnCalendar = time;
        Persistent = true;
      };
      Install.WantedBy = ["timers.target"];
    };
  };
  morning = reminder "morning" "*-*-* 09:00:00";
  evening = reminder "evening" "*-*-* 19:00:00";
in {
  home.packages = [launch open planPackage];
  systemd.user.services = morning.services // evening.services;
  systemd.user.timers = morning.timers // evening.timers;
}
