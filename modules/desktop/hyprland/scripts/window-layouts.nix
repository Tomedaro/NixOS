{
  pkgs,
  hyprlandPackage,
  ...
}: let
  theme = pkgs.writeText "instrument.rasi" (import ../programs/rofi/theme.nix);
in
  pkgs.writeShellScriptBin "instrument-arrange" ''
    set -eu
    usage() {
      echo 'Usage: instrument-arrange [mode-centered|mode-dwindle|zone-left|zone-right|zone-main|focus-main|swap-main|pair-enable|pair-disable|left|right|top|bottom|top-left|top-right|bottom-left|bottom-right|third-left|third-center|third-right|center|maximize|tile|restore] [--window 0xADDRESS]' >&2
    }

    operation=
    address=
    while [ "$#" -gt 0 ]; do
      case "$1" in
        --window)
          [ "$#" -ge 2 ] && [ -z "$address" ] || { usage; exit 2; }
          address=$2
          shift 2
          ;;
        -h|--help) usage; exit 0 ;;
        -*) usage; exit 2 ;;
        *) [ -z "$operation" ] || { usage; exit 2; }; operation=$1; shift ;;
      esac
    done

    if [ -n "$address" ]; then
      case "$address" in
        0x*) case "''${address#0x}" in ""|*[!0-9a-fA-F]*) echo 'instrument-arrange: invalid window address' >&2; exit 1 ;; esac ;;
        *) echo 'instrument-arrange: invalid window address' >&2; exit 1 ;;
      esac
      target="hl.get_window('address:$address')"
    else
      target='hl.get_active_window()'
    fi

    # Capture both window identity and workspace before Rofi changes focus.
    # Hex encoding keeps workspace names out of interpolated Lua source.
    captured=$(${hyprlandPackage}/bin/hyprctl repl "local w = $target; local ws = w and w.workspace or hl.get_active_special_workspace() or hl.get_active_workspace(); if not ws then return nil end; local key = ws.id and tostring(ws.id) or (ws.special and ws.addressable_name or 'name:' .. ws.addressable_name); local hex = key:gsub('.', function(c) return string.format('%02x', string.byte(c)) end); return (w and w.address or '-') .. ' ' .. (w and w.stable_id or '-') .. ' ' .. hex")
    read -r captured_address identity workspace_hex <<<"$captured"
    if [ -n "$address" ] && [ "$captured_address" = '-' ]; then
      echo 'instrument-arrange: target window no longer exists' >&2; exit 1
    fi
    address=$captured_address
    case "$address" in
      -) ;;
      0x*) case "''${address#0x}" in ""|*[!0-9a-fA-F]*) echo 'instrument-arrange: invalid window address' >&2; exit 1 ;; esac ;;
      *) echo 'instrument-arrange: no active workspace' >&2; exit 1 ;;
    esac
    case "$identity" in
      -) [ "$address" = '-' ] || { echo 'instrument-arrange: target window no longer exists' >&2; exit 1; } ;;
      ""|0|*[!0-9a-fA-F]*) echo 'instrument-arrange: target window no longer exists' >&2; exit 1 ;;
    esac
    case "$workspace_hex" in
      ""|*[!0-9a-fA-F]*) echo 'instrument-arrange: no active workspace' >&2; exit 1 ;;
    esac

    if [ -z "$operation" ]; then
      choice=$(printf '%s\n' \
        'Workspace: centered tiling' 'Workspace: Dwindle tiling' \
        'Centered: move window left' 'Centered: move window right' 'Centered: move window to main' \
        'Centered: focus main' 'Centered: swap window with main' \
        'Centered: allow this window to pair' 'Centered: disallow pairing for this window' \
        'Floating: left half' 'Floating: right half' 'Floating: top half' 'Floating: bottom half' \
        'Floating: top left quarter' 'Floating: top right quarter' 'Floating: bottom left quarter' 'Floating: bottom right quarter' \
        'Floating: left third' 'Floating: center third' 'Floating: right third' 'Floating: center comfortably' \
        'Floating: maximize usable area' 'Window: return to tiling' 'Window: restore previous state' |
        ${pkgs.rofi}/bin/rofi -dmenu -i -no-custom -format i -p 'Arrange workspace / window' \
          -theme ${theme}) || exit 0
      case "$choice" in
        0) operation=mode-centered ;; 1) operation=mode-dwindle ;;
        2) operation=zone-left ;; 3) operation=zone-right ;; 4) operation=zone-main ;;
        5) operation=focus-main ;; 6) operation=swap-main ;; 7) operation=pair-enable ;; 8) operation=pair-disable ;;
        9) operation=left ;; 10) operation=right ;; 11) operation=top ;; 12) operation=bottom ;;
        13) operation=top-left ;; 14) operation=top-right ;; 15) operation=bottom-left ;; 16) operation=bottom-right ;;
        17) operation=third-left ;; 18) operation=third-center ;; 19) operation=third-right ;;
        20) operation=center ;; 21) operation=maximize ;; 22) operation=tile ;; 23) operation=restore ;;
        *) exit 0 ;;
      esac
    fi

    case "$operation" in
      mode-centered|mode-dwindle|zone-left|zone-right|zone-main|focus-main|swap-main|pair-enable|pair-disable) module=workspace-layouts ;;
      left|right|top|bottom|top-left|top-right|bottom-left|bottom-right|third-left|third-center|third-right|center|maximize|tile|restore) module=window-layouts ;;
      *) usage; exit 2 ;;
    esac
    if [ "$address" = '-' ]; then
      case "$operation" in mode-centered|mode-dwindle) ;; *) echo 'instrument-arrange: this action requires a window' >&2; exit 1 ;; esac
    fi
    # Reject closed/reused windows and windows moved away from the captured workspace.
    # Only validated addresses, hex identity, hex workspace and fixed operation names enter Lua.
    if ! result=$(${hyprlandPackage}/bin/hyprctl eval "local key = ('$workspace_hex'):gsub('..', function(c) return string.char(tonumber(c, 16)) end); local ws; for _, candidate in ipairs(hl.get_workspaces()) do local k = candidate.id and tostring(candidate.id) or (candidate.special and candidate.addressable_name or 'name:' .. candidate.addressable_name); if k == key then ws = candidate; break end end; if not ws then error('the original workspace no longer exists') end; local address = '$address'; local w = address ~= '-' and hl.get_window('address:' .. address) or nil; if address ~= '-' and (not w or w.stable_id ~= '$identity' or w.workspace ~= ws) then error('the original window closed or moved; choose a window again') end; local ok, err = require('$module').apply('$operation', w and address or nil, ws); if not ok then error(err) end" 2>&1); then
      printf 'instrument-arrange: %s\n' "$result" >&2
      exit 1
    fi
    if [ "$result" != ok ]; then
      printf 'instrument-arrange: %s\n' "$result" >&2
      exit 1
    fi
  ''
