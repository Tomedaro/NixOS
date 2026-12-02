# Perseverance AI planning: one launcher shared by the Super+I hotkey and the
# morning/evening reminders. The planner itself lives in ~/perseverance-ai and
# is run with `nix run`, so its updates do not need a NixOS rebuild.
# Reminders are deterministic (no model call) and are skipped when a planning
# session already happened in that part of the day.
{pkgs, ...}: let
  open = pkgs.writeShellScriptBin "perseverance-open" ''
    exec kitty --class perseverance-plan --title Perseverance -e sh -c \
      'nix run "$HOME/perseverance-ai" || { printf "\nPress Enter to close."; read -r _; }'
  '';
  reminder = kind: time: {
    services."perseverance-remind-${kind}" = {
      Unit.Description = "Perseverance ${kind} planning reminder";
      Service = {
        Type = "oneshot";
        # nix, kitty and the session's notification daemon come from the user profile.
        Environment = "PATH=${open}/bin:/run/current-system/sw/bin:/etc/profiles/per-user/%u/bin";
        ExecStart = "/run/current-system/sw/bin/nix run %h/perseverance-ai -- --remind ${kind} --open perseverance-open";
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
  home.packages = [open];
  systemd.user.services = morning.services // evening.services;
  systemd.user.timers = morning.timers // evening.timers;
}
