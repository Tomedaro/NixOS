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
    --text="EurKEY shortcuts; Colemak-DH labels in parentheses refer to the same physical keys." \
    --no-buttons \
    --list \
    --width=745 \
    --height=920 \
    --column=Key: \
    --column=Action: \
    "SUPER Return / F (T)" "Launch terminal ($terminal)" \
    "SUPER K (E)" "Launch file manager ($file_manager)" \
    "SUPER E (F)" "Launch browser ($browser)" \
    "SUPER SHIFT D (S)" "Launch Spotify" \
    "CTRL ALT Delete" "Open system monitor" \
    "SUPER A / SPACE" "Launch application menu" \
    "SUPER SHIFT W" "Choose wallpaper" \
    "SUPER SHIFT F (T)" "Choose tmux session" \
    "SUPER G" "Launch game menu" \
    "SUPER F9 / F10" "Enable / disable night mode" \
    "SUPER CTRL X (C)" "Pick and copy a color" \
    "SUPER + left-drag" "Move window; align near edges" \
    "SUPER + right-drag" "Resize window" \
    "SUPER S (R)" "Arrange workspace: centered / Dwindle, zones, main and pair eligibility; floating presets" \
    "SUPER ALT ← / → / ↑ / ↓" "Float window in left / right / top / bottom half" \
    "SUPER ALT 1 / 2 / 3" "Float window in left / center / right third" \
    "SUPER ALT 4 / 5 / 6 / 7" "Float window in top-left / top-right / bottom-left / bottom-right quarter" \
    "SUPER ALT SHIFT ↑ / ↓" "Float maximized in usable area / restore prior state" \
    "SUPER SHIFT ← / → / ↑ / ↓" "Resize window" \
    "SUPER SHIFT M / U / N / Y (H / L / K / J)" "Resize window" \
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
    "SUPER ALT U (L)" "Lock screen" \
    "SUPER Backspace" "Open power menu" \
    "CTRL Escape" "Toggle selected bar" \
    "SUPER CTRL mouse_down / up" "Zoom in / out" \
    "SUPER SHIFT J (N) / Q" "Open notification center" \
    "SUPER Q" "Close active window" \
    "ALT F4" "Force kill active window" \
    "SUPER B (Z)" "Choose emoji" \
    ${lib.escapeShellArg keyboardShortcut} "Next keyboard layout; click the keyboard indicator to choose directly" \
    "SUPER I (U)" "Rebuild and switch the system with NH" \
    "SUPER SHIFT I (U)" "Update dependencies, rebuild and switch the system with NH" \
    "SUPER ALT G" "Toggle game mode" \
    "SUPER V" "Open clipboard history" \
    "SUPER H (M)" "Choose online music" \
    "SUPER SHIFT S (R)" "Toggle external monitor rotation" \
    "SUPER ALT S / CTRL S (R)" "Record selected area / monitor" \
    "SUPER R / CTRL R (P)" "Capture selected area / frozen screen" \
    "SUPER Print / ALT R (P)" "Capture focused monitor / all monitors" \
    "SUPER SHIFT CTRL ← / → / ↑ / ↓" "Move window within workspace" \
    "SUPER SHIFT CTRL M / U / N / Y (H / L / K / J)" "Move window within workspace" \
    "SUPER CTRL D / ALT D (S)" "Move window to scratchpad without following" \
    "SUPER D (S)" "Toggle scratchpad workspace" \
    "SUPER Tab" "Cycle and raise the next window" \
    "SUPER CTRL → / ←" "Switch to next / previous relative workspace" \
    "SUPER CTRL ↓" "Go to first empty workspace" \
    "SUPER ← / → / ↑ / ↓" "Move focus" \
    "SUPER M / U / N / Y (H / L / K / J)" "Move focus" \
    "ALT Tab" "Move focus down" \
    "SUPER 1–0" "Switch to workspace 1–10" \
    "SUPER SHIFT 1–0" "Move window to workspace 1–10" \
    "SUPER CTRL 1–0" "Move window to workspace 1–10 without following" \
    "SUPER ? / slash / CTRL N (K)" "Open shortcut help"
''
