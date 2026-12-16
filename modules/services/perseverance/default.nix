# Perseverance AI: Super+I switches to workspace 5 and toggles the resident Quickshell home
# panel there (`perseverance-launch`, change 0014, Amber Cathode); leaving workspace 5 hides
# it. Its Plan key and the morning/evening reminders open the
# planner (`perseverance-open`). All are pinned packages (flake input `perseverance-ai`),
# so launching never evaluates, downloads or builds anything and works offline; the
# system generation keeps them from being garbage-collected. Updating them needs a lock
# update and a rebuild.
# Reminders are deterministic (no model call) and are skipped when a planning
# session already happened in that part of the day.
{
  planPackage,
  panelPackage,
}: {pkgs, ...}: let
  plan = "${planPackage}/bin/perseverance-plan";
  open = pkgs.writeShellScriptBin "perseverance-open" ''
    exec kitty --class perseverance-plan --title Perseverance -e sh -c \
      '${plan} || { printf "\nPress Enter to close."; read -r _; }'
  '';
  # Workspace 5 (where Obsidian lives), then the panel on that workspace's monitor; the planner
  # if the panel service is not running.
  workspace = "5";
  launch = pkgs.writeShellScriptBin "perseverance-launch" ''
    hyprctl dispatch 'hl.dsp.focus({ workspace = ${workspace} })' >/dev/null 2>&1
    monitor=$(hyprctl workspaces -j 2>/dev/null \
      | ${pkgs.jq}/bin/jq -r '.[] | select(.id == ${workspace}) | .monitor' 2>/dev/null)
    ${panelPackage}/bin/perseverance-panel-toggle "$monitor" ${workspace} >/dev/null 2>&1 \
      || exec ${open}/bin/perseverance-open
  '';
  # hyprctl, kitty and the session's notification daemon come from the system and user profiles.
  sessionPath = "${open}/bin:/run/current-system/sw/bin:/etc/profiles/per-user/%u/bin";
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
        Environment = "PATH=${sessionPath}";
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
  systemd.user.services =
    morning.services
    // evening.services
    // {
      perseverance-panel = {
        Unit = {
          Description = "Perseverance home panel";
          PartOf = ["graphical-session.target"];
          After = ["graphical-session.target"];
          ConditionEnvironment = ["WAYLAND_DISPLAY" "HYPRLAND_INSTANCE_SIGNATURE"];
        };
        Service = {
          ExecStart = "${panelPackage}/bin/perseverance-panel";
          Environment = [
            "PATH=${sessionPath}"
            "PERSEVERANCE_PLAN_CMD=${open}/bin/perseverance-open"
            # Panel size for easier reading: Qt renders at this factor (on top of the monitor's
            # own scale), so text stays sharp. 1 = original size.
            "QT_SCALE_FACTOR=1.25"
          ];
          Restart = "on-failure";
        };
        Install.WantedBy = ["graphical-session.target"];
      };
    };
  systemd.user.timers = morning.timers // evening.timers;
}
