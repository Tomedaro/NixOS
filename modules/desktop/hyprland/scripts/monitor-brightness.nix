{
  hyprlandPackage,
  pkgs,
  ...
}:
pkgs.writeShellScriptBin "monitor-brightness" ''
  set -euo pipefail

  notify_error() {
    local message="$1"
    printf 'monitor-brightness: %s\n' "$message" >&2
    ${pkgs.libnotify}/bin/notify-send \
      -a "Monitor brightness" \
      -r 98231 \
      -t 3000 \
      "Brightness control failed" \
      "$message" >/dev/null 2>&1 || true
  }

  monitor_under_cursor() {
    local cursor_json monitors_json cx cy

    cursor_json="$(${hyprlandPackage}/bin/hyprctl cursorpos -j)"
    monitors_json="$(${hyprlandPackage}/bin/hyprctl monitors -j)"

    cx="$(printf '%s' "$cursor_json" | ${pkgs.jq}/bin/jq -er '.x')"
    cy="$(printf '%s' "$cursor_json" | ${pkgs.jq}/bin/jq -er '.y')"

    # Hyprland lays monitors out in logical coordinates. Its JSON width/height
    # are pixel dimensions, so account for scale and odd (90/270 degree)
    # transforms before testing which logical rectangle contains the cursor.
    printf '%s' "$monitors_json" | ${pkgs.jq}/bin/jq -er \
      --argjson cx "$cx" --argjson cy "$cy" '
        [
          .[]
          | select((.width // 0) > 0 and (.height // 0) > 0)
          | . as $m
          | ($m.scale // 1) as $scale
          | (if (($m.transform // 0) % 2) == 1
             then (($m.height / $scale) | round)
             else (($m.width  / $scale) | round)
             end) as $logical_width
          | (if (($m.transform // 0) % 2) == 1
             then (($m.width  / $scale) | round)
             else (($m.height / $scale) | round)
             end) as $logical_height
          | select(
              $cx >= $m.x and $cx < ($m.x + $logical_width) and
              $cy >= $m.y and $cy < ($m.y + $logical_height)
            )
          | $m.name
        ][0]
      '
  }

  drm_connector_for_monitor() {
    local monitor="$1" candidate found=""

    for candidate in /sys/class/drm/card*-"$monitor"; do
      [[ -e "$candidate" ]] || continue
      [[ -r "$candidate/status" ]] || continue
      [[ "$(cat "$candidate/status")" == "connected" ]] || continue

      if [[ -n "$found" ]]; then
        printf 'Multiple connected DRM connectors match Hyprland output %s: %s and %s\n' \
          "$monitor" "$found" "$candidate" >&2
        return 1
      fi
      found="$candidate"
    done

    [[ -n "$found" ]] || return 1
    printf '%s\n' "$found"
  }

  i2c_bus_for_monitor() {
    local monitor="$1" connector candidate target bus_name bus

    connector="$(drm_connector_for_monitor "$monitor")" || return 1

    # Kernel/driver sysfs layouts vary: some expose a connector/ddc link,
    # others expose connector/i2c-N directly. Try both without scanning every
    # display, because this function runs on mouse-wheel events.
    for candidate in "$connector/ddc" "$connector"/i2c-*; do
      [[ -e "$candidate" ]] || continue
      target="$(${pkgs.coreutils}/bin/readlink -f "$candidate" 2>/dev/null || true)"
      [[ -n "$target" ]] || continue
      bus_name="$(${pkgs.coreutils}/bin/basename "$target")"
      [[ "$bus_name" =~ ^i2c-[0-9]+$ ]] || continue
      bus="''${bus_name#i2c-}"
      [[ -e "/dev/i2c-$bus" ]] || continue
      printf '%s\n' "$bus"
      return 0
    done

    return 1
  }

  diagnose() {
    local monitor="" connector="" bus=""

    echo "=== Hyprland cursor ==="
    ${hyprlandPackage}/bin/hyprctl cursorpos -j || true
    echo

    echo "=== Hyprland monitors ==="
    ${hyprlandPackage}/bin/hyprctl monitors -j \
      | ${pkgs.jq}/bin/jq '[.[] | {name, description, width, height, x, y, scale, transform, focused, disabled}]' || true
    echo

    echo "=== Monitor under cursor ==="
    if monitor="$(monitor_under_cursor 2>/dev/null)"; then
      echo "$monitor"
    else
      echo "UNRESOLVED"
    fi
    echo

    echo "=== i2c-dev kernel module ==="
    if [[ -d /sys/module/i2c_dev ]]; then
      echo "loaded"
    else
      echo "NOT LOADED"
    fi
    echo

    echo "=== /dev/i2c devices ==="
    local -a i2c_devices=(/dev/i2c-*)
    if [[ -e "''${i2c_devices[0]}" ]]; then
      ls -l "''${i2c_devices[@]}"
    else
      echo "NONE"
    fi
    echo

    echo "=== Connected DRM connectors and DDC mapping ==="
    local candidate target
    for candidate in /sys/class/drm/card*-*; do
      [[ -e "$candidate/status" ]] || continue
      [[ "$(cat "$candidate/status")" == "connected" ]] || continue
      printf '%s' "$candidate"
      if [[ -e "$candidate/ddc" ]]; then
        target="$(${pkgs.coreutils}/bin/readlink -f "$candidate/ddc" 2>/dev/null || true)"
        printf ' -> ddc:%s' "''${target:-unresolved}"
      else
        local child=""
        for child in "$candidate"/i2c-*; do
          [[ -e "$child" ]] || continue
          target="$(${pkgs.coreutils}/bin/readlink -f "$child" 2>/dev/null || true)"
          printf ' -> %s:%s' "$(${pkgs.coreutils}/bin/basename "$child")" "''${target:-unresolved}"
          break
        done
        [[ -n "$child" && -e "$child" ]] || printf ' -> no DDC/I2C link'
      fi
      printf '\n'
    done
    echo

    if [[ -n "$monitor" && "$monitor" != eDP-* && "$monitor" != LVDS-* && "$monitor" != DSI-* ]]; then
      echo "=== Pointer monitor DDC route ==="
      if connector="$(drm_connector_for_monitor "$monitor" 2>/dev/null)"; then
        echo "DRM connector: $connector"
      else
        echo "DRM connector: UNRESOLVED"
      fi
      if bus="$(i2c_bus_for_monitor "$monitor" 2>/dev/null)"; then
        echo "I2C bus: /dev/i2c-$bus"
        echo
        echo "=== Pointer monitor brightness read ==="
        ${pkgs.ddcutil}/bin/ddcutil getvcp --bus "$bus" 10 || true
      else
        echo "I2C bus: UNRESOLVED"
      fi
      echo
    fi

    echo "=== ddcutil version ==="
    ${pkgs.ddcutil}/bin/ddcutil --version || true
    echo

    echo "=== ddcutil detect ==="
    ${pkgs.ddcutil}/bin/ddcutil detect || true
  }

  if [[ "''${1:-}" == "diagnose" ]]; then
    diagnose
    exit 0
  fi

  direction="''${1:-}"
  step="''${2:-5}"

  case "$direction" in
    up) operator="+" ;;
    down) operator="-" ;;
    *)
      echo "Usage: monitor-brightness {up|down} [step]" >&2
      echo "       monitor-brightness diagnose" >&2
      exit 2
      ;;
  esac

  if [[ ! "$step" =~ ^[0-9]+$ ]] || (( step < 1 || step > 100 )); then
    echo "Step must be an integer from 1 to 100." >&2
    exit 2
  fi

  # Do not queue a backlog of DDC commands when the wheel is spun quickly.
  runtime_dir="''${XDG_RUNTIME_DIR:-/tmp}"
  exec 9>"$runtime_dir/monitor-brightness-$UID.lock"
  ${pkgs.util-linux}/bin/flock -n 9 || exit 0

  if ! monitor="$(monitor_under_cursor)"; then
    notify_error "Could not determine which monitor contains the mouse cursor."
    exit 1
  fi

  case "$monitor" in
    eDP-*|LVDS-*|DSI-*)
      if [[ "$direction" == "up" ]]; then
        ${pkgs.brightnessctl}/bin/brightnessctl set "+$step%" >/dev/null
      else
        ${pkgs.brightnessctl}/bin/brightnessctl set "$step%-" >/dev/null
      fi
      ;;

    *)
      if ! bus="$(i2c_bus_for_monitor "$monitor")"; then
        notify_error "No DDC/I2C route for $monitor. Run: monitor-brightness diagnose"
        exit 1
      fi

      if [[ ! -r "/dev/i2c-$bus" || ! -w "/dev/i2c-$bus" ]]; then
        notify_error "No permission for /dev/i2c-$bus. Re-login/reboot after enabling hardware.i2c, or inspect udev permissions."
        exit 1
      fi

      # Selecting --bus already targets one display and avoids a global scan in
      # current ddcutil.  Do not pass the removed --nodetect option.
      if ! ddc_output="$(${pkgs.ddcutil}/bin/ddcutil \
        setvcp \
        --bus "$bus" \
        --noverify \
        10 "$operator" "$step" 2>&1)"; then
        [[ -n "$ddc_output" ]] || ddc_output="ddcutil exited unsuccessfully without diagnostic output"
        notify_error "DDC/CI write failed on $monitor (/dev/i2c-$bus): $ddc_output"
        exit 1
      fi
      ;;
  esac
''
