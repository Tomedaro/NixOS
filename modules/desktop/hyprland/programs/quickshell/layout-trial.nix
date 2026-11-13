{
  pkgs,
  lib,
  hyprlandPackage,
  plugin,
  layoutPlugin,
  arrange,
  layouts,
  workspaceLayouts,
}: let
  pluginPath = "${plugin}/lib/hyprtrizoneLayout.so";
  stateHelper = ./layout-trial-state.lua;
  reloadConfig = ''
    result=$(hyprctl reload config-only)
    [ "$result" = ok ]
    errors=$(hyprctl -j configerrors)
    if ! jq -e 'type == "array" and all(.[]; . == "")' <<<"$errors" >/dev/null; then
      printf 'Deployed compositor configuration did not reload cleanly: %s\n' "$errors" >&2
      exit 1
    fi
  '';
  restore = pkgs.writeShellScript "instrument-layout-restore" ''
    set -eu
    export PATH=${lib.makeBinPath [hyprlandPackage pkgs.systemd pkgs.coreutils pkgs.util-linux pkgs.jq]}
    state_dir=$1
    [ -d "$state_dir" ] || exit 0
    exec 9>"$state_dir/lock"
    flock -x 9
    [ -d "$state_dir" ] || exit 0
    trap 'status=$?; if [ "$status" -ne 0 ]; then echo "Layout recovery retained: $state_dir/runtime/restore $state_dir" >&2; fi' EXIT
    mapfile -t session < "$state_dir/session"
    if [ "''${session[0]}" != "$HYPRLAND_INSTANCE_SIGNATURE" ] ||
       [ "''${session[1]}" != "$WAYLAND_DISPLAY" ] || [ "''${session[2]}" != "$XDG_RUNTIME_DIR" ]; then
      echo 'Layout recovery must run in the originating Hyprland session; state retained.' >&2
      exit 1
    fi
    cleanup() {
      rm -f -- "$state_dir/loaded" "$state_dir/plugin" "$state_dir/loading" "$state_dir/baseline.lua" "$state_dir/session" "$state_dir/runtime" "$state_dir/lock"
      rmdir -- "$state_dir" "$(dirname -- "$state_dir")"
    }
    if ! systemctl --user is-active --quiet graphical-session.target; then cleanup; exit 0; fi
    inventory=$(hyprctl -j plugin list)
    jq -e 'type == "array"' <<<"$inventory" >/dev/null
    if [ -f "$state_dir/loading" ] && [ ! -f "$state_dir/plugin" ]; then
      if jq -e 'any(.[]; .name == "hyprtrizone")' <<<"$inventory" >/dev/null; then
        echo 'Plugin load was interrupted before ownership was confirmed; inspect the loaded plugin before recovery.' >&2
        exit 1
      fi
    fi
    replay() {
      result=$(hyprctl eval "dofile('${stateHelper}').restore('$state_dir/baseline.lua')")
      [ "$result" = ok ] || { printf '%s\n' "$result" >&2; return 1; }
      native=false
      for ((attempt=0; attempt<50; attempt++)); do
        result=$(hyprctl repl "for _, ws in ipairs(hl.get_workspaces()) do if ws.tiled_layout == 'hyprtrizone' then return false end end; return true")
        if [ "$result" = true ]; then native=true; break; fi
        sleep 0.1
      done
      "$native" || { echo 'Workspace layouts did not release the plugin; state retained.' >&2; return 1; }
    }
    if [ -f "$state_dir/loaded" ]; then replay; fi
    if [ -f "$state_dir/plugin" ]; then
      # Reset Lua registrations before unloading; plugin unload can trigger another reload.
      ${reloadConfig}
      inventory=$(hyprctl -j plugin list)
      jq -e 'type == "array"' <<<"$inventory" >/dev/null
      if jq -e 'any(.[]; .name == "hyprtrizone")' <<<"$inventory" >/dev/null; then
        result=$(hyprctl plugin unload ${lib.escapeShellArg pluginPath})
        [ "$result" = ok ] || { printf '%s\n' "$result" >&2; exit 1; }
      fi
      ${reloadConfig}
      inventory=$(hyprctl -j plugin list)
      jq -e 'type == "array" and all(.[]; .name != "hyprtrizone")' <<<"$inventory" >/dev/null
      replay
    fi
    cleanup
  '';
  runtime = pkgs.linkFarm "instrument-layout-trial-runtime" [
    {
      name = "plugin";
      path = plugin;
    }
    {
      name = "layout-plugin.lua";
      path = layoutPlugin;
    }
    {
      name = "window-layouts.lua";
      path = layouts;
    }
    {
      name = "workspace-layouts.lua";
      path = workspaceLayouts;
    }
    {
      name = "state.lua";
      path = stateHelper;
    }
    {
      name = "arrange";
      path = arrange;
    }
    {
      name = "restore";
      path = restore;
    }
  ];
in
  pkgs.writeShellApplication {
    name = "instrument-layout-trial";
    runtimeInputs = [hyprlandPackage pkgs.systemd pkgs.coreutils pkgs.util-linux pkgs.jq pkgs.nix];
    text = ''
      duration=''${1-15m}
      if [ "$#" -gt 1 ] || [[ ! "$duration" =~ ^[1-9][0-9]*(s|m|h)$ ]]; then
        echo 'Usage: instrument-layout-trial [DURATION], a positive integer with s, m, or h (default: 15m).' >&2
        exit 2
      fi
      : "''${XDG_RUNTIME_DIR:?Run inside the graphical session}"
      : "''${WAYLAND_DISPLAY:?Run inside the graphical session}"
      : "''${HYPRLAND_INSTANCE_SIGNATURE:?Run inside Hyprland}"
      exec 8>"$XDG_RUNTIME_DIR/instrument-trial-start.lock"
      flock -x 8
      if [ -e "$XDG_RUNTIME_DIR/instrument-trial" ]; then
        echo 'Stop the bar/preset trial before starting a layout trial.' >&2
        exit 1
      fi
      state_root="$XDG_RUNTIME_DIR/instrument-layout-trial"
      mkdir -m 700 -- "$state_root" || { echo 'A layout trial or retained recovery already exists.' >&2; exit 1; }
      state_dir=$(mktemp -d "$state_root/run.XXXXXX") || { rmdir -- "$state_root"; exit 1; }
      flock -u 8
      printf '%s\n' "$HYPRLAND_INSTANCE_SIGNATURE" "$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR" > "$state_dir/session"
      exec 9>"$state_dir/lock"
      flock -x 9
      description="Temporary Instrument layout trial: $state_dir"
      handoff=false
      rollback() {
        flock -u 9
        if [ "$(systemctl --user show instrument-layout-trial.service -p Description --value 2>/dev/null || true)" = "$description" ]; then
          systemctl --user stop instrument-layout-trial.service || return 1
        fi
        ${restore} "$state_dir"
      }
      cleanup() { if ! "$handoff"; then rollback; fi; }
      trap cleanup EXIT
      trap 'exit 130' INT
      trap 'exit 143' TERM
      if [ "$(systemctl --user show instrument-layout-trial.service -p LoadState --value)" != not-found ]; then
        echo 'instrument-layout-trial.service already exists; refusing to take ownership.' >&2
        exit 1
      fi
      inventory=$(hyprctl -j plugin list)
      jq -e 'type == "array"' <<<"$inventory" >/dev/null
      if jq -e 'any(.[]; .name == "hyprtrizone")' <<<"$inventory" >/dev/null; then
        echo 'hyprtrizone is already loaded; use its installed Arrange controls instead.' >&2
        exit 1
      fi
      systemctl --user is-active --quiet graphical-session.target
      nix-store --realise ${runtime} --add-root "$state_dir/runtime" --indirect >/dev/null
      hyprctl repl "return dofile('${stateHelper}').capture()" > "$state_dir/baseline.lua"
      systemd-run --user --no-block --collect --unit=instrument-layout-trial \
        --description="$description" --property="RuntimeMaxSec=$duration" --property=Restart=no \
        --property=After=graphical-session.target --property=PartOf=graphical-session.target \
        --property="ExecStopPost=${restore} $state_dir" \
        --setenv="WAYLAND_DISPLAY=$WAYLAND_DISPLAY" \
        --setenv="HYPRLAND_INSTANCE_SIGNATURE=$HYPRLAND_INSTANCE_SIGNATURE" \
        --setenv="XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR" \
        ${pkgs.coreutils}/bin/sleep infinity
      touch "$state_dir/loading"
      result=$(hyprctl plugin load ${lib.escapeShellArg pluginPath})
      if [ "$result" != ok ]; then
        rm -f -- "$state_dir/loading"
        printf '%s\n' "$result" >&2
        exit 1
      fi
      touch "$state_dir/plugin"
      rm -f -- "$state_dir/loading"
      inventory=$(hyprctl -j plugin list)
      jq -e 'type == "array" and any(.[]; .name == "hyprtrizone")' <<<"$inventory" >/dev/null
      # Loading a plugin schedules a config reload. Finish it before installing trial modules.
      ${reloadConfig}
      touch "$state_dir/loaded"
      result=$(hyprctl eval "dofile('${stateHelper}').restore('$state_dir/baseline.lua'); package.loaded['layout-plugin'] = dofile('${layoutPlugin}'); package.loaded['window-layouts'] = dofile('${layouts}'); package.loaded['workspace-layouts'] = dofile('${workspaceLayouts}'); hl.unbind('SUPER + R'); hl.bind('SUPER + R', hl.dsp.exec_cmd('${lib.getExe arrange}')); hl.unbind('SUPER + W'); hl.bind('SUPER + W', function() local ok, err = require('window-layouts').toggle_floating(); if not ok then error(err) end end)")
      [ "$result" = ok ] || { printf '%s\n' "$result" >&2; exit 1; }
      errors=$(hyprctl -j configerrors)
      jq -e 'type == "array" and all(.[]; . == "")' <<<"$errors" >/dev/null
      systemctl --user is-active --quiet instrument-layout-trial.service
      handoff=true
      echo "Layout trial running for $duration. Super+R: choose a workspace layout; Super+W: detach/retile."
      echo 'End early: systemctl --user stop instrument-layout-trial.service'
      echo 'Stop/expiry restores prior workspace layout choices and pairing tags, reloads deployed shortcuts, and unloads the trial plugin. The bar is not restarted.'
    '';
  }
