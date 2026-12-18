{
  lib,
  plugin,
}: let
  appearance = import ../../themes/instrument.nix;
in ''
  -- Registered with Hyprland's config lifecycle, not another daemon.
  hl.plugin.load(${builtins.toJSON "${plugin}/lib/hyprtrizoneLayout.so"})
  -- Plugin loads are deferred; Hyprland reloads this file after registration.
  if hl.get_config("plugin.hyprtrizone.master_factor") ~= nil then
  hl.config({ plugin = { hyprtrizone = {
    master_factor = 0.5,
    side_bias = "right",
    scrolling_enabled = true,
    side_visible_windows = 3,
    wheel_scroll_mods = "SUPER",
    pairing_left = true,
    pairing_right = true,
    pairing_tag_only = true,
    pairing_tags = "instrument-pair",
    indicator_width = 64,
    indicator_height = 24,
    indicator_font_size = ${toString appearance.font.uiSize},
    indicator_padding = ${toString appearance.geometry.spacing},
    indicator_text_color = "rgba(${lib.removePrefix "#" appearance.palette.textPrimary}ff)",
  } } })
  end
  return true
''
