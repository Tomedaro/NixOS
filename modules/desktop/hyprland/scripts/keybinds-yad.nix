{
  pkgs,
  lib,
  browser,
  terminal,
  fileManager,
  keyboardShortcut,
}:
pkgs.writeShellScriptBin "keybinds-yad" ''
  # Curated help for lua/binds.lua; commands remain defined only in the bindings.
  # Use the selected Nix values, never parse a second mutable checkout.
  browser=${lib.escapeShellArg browser}
  terminal=${lib.escapeShellArg terminal}
  file_manager=${lib.escapeShellArg fileManager}

  exec ${pkgs.yad}/bin/yad \
    --center \
    --title="Hyprland Keybinds" \
    --no-buttons \
    --list \
    --width=745 \
    --height=920 \
    --column=Key: \
    --column=Action: \
    "SUPER Return / T" "Launch terminal ($terminal)" \
    "SUPER O" "Launch OMP in the workstation project" \
    "SUPER I" "Perseverance: today's plan (Plan / Ctrl+P opens the planner)" \
    "SUPER E" "Launch file manager ($file_manager)" \
    "SUPER ALT C" "Launch editor" \
    "SUPER C" "Start / stop dictation (hyprwhspr service must be running)" \
    "SUPER CTRL C" "Cancel dictation" \
    "SUPER SHIFT C" "Focus Claude Desktop (start or raise it if hidden)" \
    "SUPER SHIFT I" "Focus ChatGPT Desktop (start or raise it if hidden)" \
    "SUPER ALT I" "Pause / resume ActivityWatch recording" \
    "CTRL ALT SPACE" "Toggle Claude Quick Entry" \
    "SUPER F" "Launch browser ($browser)" \
    "SUPER SHIFT S" "Launch Spotify" \
    "CTRL ALT Delete" "Open system monitor" \
    "SUPER A / SPACE" "Launch application menu" \
    "SUPER SHIFT W" "Choose wallpaper" \
    "SUPER SHIFT T" "Choose tmux session" \
    "SUPER G" "Launch game menu" \
    "SUPER F9 / F10" "Enable / disable night mode" \
    "SUPER CTRL SHIFT C" "Pick and copy a color" \
    "SUPER + left-drag" "Move window; align near edges" \
    "SUPER + right-drag" "Resize window" \
    "SUPER R" "Arrange workspace: centered / Dwindle, zones, main and pair eligibility; floating presets" \
    "SUPER ALT ← / → / ↑ / ↓" "Float window in left / right / top / bottom half" \
    "SUPER ALT 1 / 2 / 3" "Float window in left / center / right third" \
    "SUPER ALT 4 / 5 / 6 / 7" "Float window in top-left / top-right / bottom-left / bottom-right quarter" \
    "SUPER ALT SHIFT ↑ / ↓" "Float maximized in usable area / restore prior state" \
    "SUPER SHIFT ← / → / ↑ / ↓" "Resize window" \
    "SUPER SHIFT H / L / K / J" "Resize window using HJKL" \
    "XF86MonBrightnessDown / Up" "Decrease / increase backlight" \
    "SUPER ALT SHIFT mouse_up / down" "Adjust physical monitor brightness under pointer" \
    "XF86AudioLowerVolume / RaiseVolume" "Decrease / increase output volume" \
    "XF86AudioMicMute" "Toggle microphone mute" \
    "XF86AudioMute" "Toggle output mute" \
    "XF86AudioPlay / Pause" "Play or pause media" \
    "XF86AudioNext / Prev" "Next / previous media track" \
    "SUPER Delete" "Exit Hyprland gracefully" \
    "SUPER W" "Detach without resizing / return to tiling" \
    "SUPER SHIFT G" "Toggle window group" \
    "ALT Return" "Toggle fullscreen" \
    "SUPER ALT L" "Lock screen" \
    "SUPER Backspace" "Open power menu" \
    "CTRL Escape" "Toggle selected bar" \
    "SUPER CTRL mouse_down / up" "Zoom in / out" \
    "SUPER SHIFT N / Q" "Open notification center" \
    "SUPER Q" "Close active window" \
    "ALT F4" "Force kill active window" \
    "SUPER Z" "Choose emoji" \
    ${lib.escapeShellArg keyboardShortcut} "Next keyboard layout; click the keyboard indicator to choose directly" \
    "SUPER U" "Rebuild and switch the system with NH" \
    "SUPER SHIFT U" "Update dependencies, rebuild and switch the system with NH" \
    "SUPER ALT G" "Toggle game mode" \
    "SUPER V" "Open clipboard history" \
    "SUPER M" "Choose online music" \
    "SUPER SHIFT R" "Toggle external monitor rotation" \
    "SUPER ALT R / CTRL R" "Record selected area / monitor" \
    "SUPER P / CTRL P" "Capture selected area / frozen screen" \
    "SUPER Print / ALT P" "Capture focused monitor / all monitors" \
    "SUPER SHIFT CTRL ← / → / ↑ / ↓" "Move window within workspace" \
    "SUPER SHIFT CTRL H / L / K / J" "Move window within workspace" \
    "SUPER CTRL S / ALT S" "Move window to scratchpad without following" \
    "SUPER S" "Toggle scratchpad workspace" \
    "SUPER Tab" "Cycle and raise the next window" \
    "SUPER CTRL → / ←" "Switch to next / previous relative workspace" \
    "SUPER CTRL ↓" "Go to first empty workspace" \
    "SUPER ← / → / ↑ / ↓" "Move focus" \
    "SUPER H / L / K / J" "Move focus using HJKL" \
    "ALT Tab" "Move focus down" \
    "SUPER 1–0" "Switch to workspace 1–10" \
    "SUPER SHIFT 1–0" "Move window to workspace 1–10" \
    "SUPER CTRL 1–0" "Move window to workspace 1–10 without following" \
    "SUPER ? / slash / CTRL K" "Open shortcut help"
''
