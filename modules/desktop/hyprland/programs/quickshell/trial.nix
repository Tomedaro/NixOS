{
  pkgs,
  lib,
  hyprlandPackage,
  launcher,
  toggle,
  arrange,
  appearance,
  layouts,
  workspaceLayouts,
}: let
  # Restrict Waybar handling to processes explicitly belonging to this compositor.
  waybarPids = ''
    waybar_pids=()
    while IFS= read -r pid; do
      display=false
      runtime_dir=false
      signature=false
      while IFS= read -r -d "" entry; do
        case "$entry" in
          "WAYLAND_DISPLAY=$WAYLAND_DISPLAY") display=true ;;
          "XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR") runtime_dir=true ;;
          "HYPRLAND_INSTANCE_SIGNATURE=$HYPRLAND_INSTANCE_SIGNATURE") signature=true ;;
        esac
      done < "/proc/$pid/environ" 2>/dev/null || continue
      if "$display" && "$runtime_dir" && "$signature"; then waybar_pids+=("$pid"); fi
    done < <(${pkgs.procps}/bin/pgrep -u "$(${pkgs.coreutils}/bin/id -u)" -x 'waybar|[.]waybar-wrapped' || true)
  '';
  restore = pkgs.writeShellScript "instrument-trial-restore" ''
    set -eu
    state_dir=$1
    # The setup process holds this lock until its changes are complete.  In
    # particular, an early service exit must not restore before hyprctl eval.
    [ -d "$state_dir" ] || exit 0
    exec 9>"$state_dir/lock" || exit 0
    ${pkgs.util-linux}/bin/flock -x 9
    [ -d "$state_dir" ] || exit 0
    cleanup() {
      ${pkgs.coreutils}/bin/rm -f -- "$state_dir/restore-waybar" "$state_dir/waybar-stopping" "$state_dir/reload" "$state_dir/runtime" "$state_dir/lock"
      ${pkgs.coreutils}/bin/rmdir -- "$state_dir" "$(${pkgs.coreutils}/bin/dirname -- "$state_dir")"
    }
    if ! ${pkgs.systemd}/bin/systemctl --user is-active --quiet graphical-session.target; then cleanup; exit 0; fi
    status=0
    if [ -f "$state_dir/reload" ] && ! ${hyprlandPackage}/bin/hyprctl reload config-only; then
      echo 'Instrument trial: compositor reload failed; inspect hyprctl configerrors.' >&2
      status=1
    fi
    if [ -f "$state_dir/waybar-stopping" ]; then
      # A signal or service expiry can interrupt setup after SIGTERM but
      # before Waybar exits. Do not mistake that process for a restored bar.
      for ((attempt=0; attempt<50; attempt++)); do
        ${waybarPids}
        [ "''${#waybar_pids[@]}" -eq 0 ] && break
        ${pkgs.coreutils}/bin/sleep 0.1
      done
      if [ "''${#waybar_pids[@]}" -gt 0 ]; then
        echo 'Instrument trial: Waybar is still present after termination; recovery needs attention.' >&2
        status=1
      else
        ${pkgs.coreutils}/bin/rm -f -- "$state_dir/waybar-stopping"
      fi
    else
      ${waybarPids}
    fi
    if [ -f "$state_dir/restore-waybar" ] && [ "''${#waybar_pids[@]}" -eq 0 ]; then
      if ! ${hyprlandPackage}/bin/hyprctl dispatch 'hl.dsp.exec_cmd("waybar")'; then
        echo 'Instrument trial: Waybar restore failed; run waybar from a terminal.' >&2
        status=1
      else
        # Dispatch acceptance is not startup success. Keep recovery state if
        # the requested Waybar exits or never creates a surface.
        restored=false
        for ((attempt=0; attempt<50; attempt++)); do
          ${waybarPids}
          for pid in "''${waybar_pids[@]}"; do
            if ${hyprlandPackage}/bin/hyprctl -j layers | ${pkgs.jq}/bin/jq -e --argjson pid "$pid" \
              '[.. | objects | select(.namespace? == "waybar" and .pid? == $pid)] | length > 0' >/dev/null; then
              restored=true
              break
            fi
          done
          "$restored" && break
          ${pkgs.coreutils}/bin/sleep 0.1
        done
        if ! "$restored"; then
          echo 'Instrument trial: Waybar did not create a surface; recovery state retained.' >&2
          status=1
        fi
      fi
    fi
    if [ "$status" -eq 0 ]; then
      cleanup
    else
      echo "Instrument trial: recovery state retained at $state_dir; retry with $state_dir/runtime/restore $state_dir in the same Hyprland session." >&2
    fi
    exit "$status"
  '';
  runtime = pkgs.linkFarm "instrument-trial-runtime" [
    {
      name = "bar";
      path = launcher;
    }
    {
      name = "toggle";
      path = toggle;
    }
    {
      name = "arrange";
      path = arrange;
    }
    {
      name = "restore";
      path = restore;
    }
    {
      name = "appearance.lua";
      path = appearance;
    }
    {
      name = "window-layouts.lua";
      path = layouts;
    }
    {
      name = "workspace-layouts.lua";
      path = workspaceLayouts;
    }
  ];
  initialize = ''
    dofile("${appearance}")
    hl.window_rule({ match = { class = ".*" }, opacity = "1.0 1.0" })
    package.loaded["window-layouts"] = dofile("${layouts}")
    package.loaded["workspace-layouts"] = dofile("${workspaceLayouts}")
    hl.unbind("SUPER + R")
    hl.bind("SUPER + R", hl.dsp.exec_cmd("${lib.getExe arrange}"))
    hl.unbind("CONTROL + ESCAPE")
    hl.bind("CONTROL + ESCAPE", hl.dsp.exec_cmd("${lib.getExe toggle}"))
  '';
in
  pkgs.writeShellApplication {
    name = "instrument-trial";
    runtimeInputs = [hyprlandPackage pkgs.systemd pkgs.procps pkgs.jq pkgs.coreutils pkgs.nix pkgs.util-linux];
    text = ''
      duration=''${1-15m}
      if [ "$#" -gt 1 ] || [[ ! "$duration" =~ ^[1-9][0-9]*(s|m|h)$ ]]; then
        echo 'Usage: instrument-trial [DURATION], a positive integer followed by s, m, or h (default: 15m).' >&2
        exit 2
      fi
      : "''${XDG_RUNTIME_DIR:?Run this inside the graphical session}"
      : "''${WAYLAND_DISPLAY:?Run this inside the graphical session}"
      : "''${HYPRLAND_INSTANCE_SIGNATURE:?Run this inside Hyprland}"
      exec 8>"$XDG_RUNTIME_DIR/instrument-trial-start.lock"
      flock -x 8
      if [ -e "$XDG_RUNTIME_DIR/instrument-layout-trial" ]; then
        echo 'Stop the layout trial before starting a bar/preset trial.' >&2
        exit 1
      fi
      state_root="$XDG_RUNTIME_DIR/instrument-trial"
      if ! mkdir -m 700 -- "$state_root"; then
        echo "Instrument trial state already exists at $state_root; refusing to take ownership." >&2
        exit 1
      fi
      state_dir=$(mktemp -d "$state_root/run.XXXXXX") || { rmdir -- "$state_root"; exit 1; }
      flock -u 8
      exec 9>"$state_dir/lock"
      flock -x 9
      handoff=false
      description="Temporary Instrument desktop trial: $state_dir"
      rollback() {
        # ExecStopPost needs the lock; never stop the unit while holding it.
        flock -u 9
        if [ "$(systemctl --user show instrument-bar.service -p Description --value 2>/dev/null || true)" = "$description" ]; then
          if ! systemctl --user stop instrument-bar.service; then
            echo "Instrument trial: could not stop the owned service; recovery state retained at $state_dir." >&2
            return 1
          fi
        fi
        ${restore} "$state_dir"
      }
      cleanup() { if ! "$handoff"; then rollback; fi; }
      trap cleanup EXIT
      trap 'exit 130' INT
      trap 'exit 143' TERM
      if [ "$(systemctl --user show instrument-bar.service -p LoadState --value)" != not-found ]; then
        echo 'instrument-bar.service already exists. Stop the current trial, or use the installed service.' >&2
        exit 1
      fi
      if hyprctl -j layers | jq -e '[.. | objects | select(.namespace? == "instrument-bar")] | length > 0' >/dev/null; then
        echo 'An Instrument bar already owns a surface; refusing to overlap it.' >&2
        exit 1
      fi
      systemctl --user is-active --quiet graphical-session.target
      nix-store --realise ${runtime} --add-root "$state_dir/runtime" --indirect >/dev/null
      # Do not wait for startup: ExecStopPost can be waiting for our lock if
      # startup fails, and waiting here would deadlock recovery.
      systemd-run --user --no-block --collect --unit=instrument-bar \
        --description="$description" \
        --property="RuntimeMaxSec=$duration" --property=Restart=no \
        --property=After=graphical-session.target --property=PartOf=graphical-session.target \
        --property="ExecStopPost=${restore} $state_dir" \
        --setenv="WAYLAND_DISPLAY=$WAYLAND_DISPLAY" \
        --setenv="HYPRLAND_INSTANCE_SIGNATURE=$HYPRLAND_INSTANCE_SIGNATURE" \
        ${lib.getExe launcher}
      outputs=$(hyprctl -j monitors | jq 'length')
      if [ "$outputs" -eq 0 ]; then
        echo 'Instrument trial requires at least one active monitor.' >&2
        exit 1
      fi
      ready=false
      for ((attempt=0; attempt<50; attempt++)); do
        pid=$(systemctl --user show instrument-bar.service -p MainPID --value)
        if [[ "$pid" =~ ^[1-9][0-9]*$ ]] && systemctl --user is-active --quiet instrument-bar.service &&
          hyprctl -j layers | jq -e --argjson pid "$pid" --argjson outputs "$outputs" \
            '[.. | objects | select(.namespace? == "instrument-bar" and .pid? == $pid)] | length == $outputs' >/dev/null; then
          ready=true
          break
        fi
        sleep 0.1
      done
      if ! "$ready"; then
        echo 'Instrument panels did not become ready; restoring the previous desktop.' >&2
        exit 1
      fi
      # Record recovery before either operation: eval may partially apply on
      # failure, and a signal can arrive immediately after terminating Waybar.
      systemctl --user is-active --quiet instrument-bar.service
      touch "$state_dir/reload"
      result=$(hyprctl eval ${lib.escapeShellArg initialize})
      if [ "$result" != ok ]; then printf '%s\n' "$result" >&2; exit 1; fi
      ${waybarPids}
      if [ "''${#waybar_pids[@]}" -gt 0 ]; then
        touch "$state_dir/restore-waybar"
        touch "$state_dir/waybar-stopping"
        for pid in "''${waybar_pids[@]}"; do kill -TERM "$pid" 2>/dev/null || true; done
        # Do not hand off while the old bar is still terminating: otherwise
        # an immediate expiry can mistake it for a successfully restored bar.
        for ((attempt=0; attempt<50; attempt++)); do
          ${waybarPids}
          [ "''${#waybar_pids[@]}" -eq 0 ] && break
          sleep 0.1
        done
        if [ "''${#waybar_pids[@]}" -gt 0 ]; then
          echo 'Waybar did not terminate; cancelling the trial.' >&2
          exit 1
        fi
        rm -f -- "$state_dir/waybar-stopping"
      fi
      systemctl --user is-active --quiet instrument-bar.service
      handoff=true
      printf 'Instrument trial running for %s. Super+R: arrange; Ctrl+Escape: hide/show.\n' "$duration"
      echo 'End early: systemctl --user stop instrument-bar.service'
      echo 'Expiry/stop restores deployed compositor settings and the previous Waybar presence.'
    '';
  }
