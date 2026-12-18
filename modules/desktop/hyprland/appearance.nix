{lib}: let
  appearance = import ../../themes/instrument.nix;
  rgba = color: "rgba(${lib.removePrefix "#" color}ff)";
in ''
  -- Generated from modules/themes/instrument.nix.
  hl.config({
    general = {
      gaps_in = ${toString appearance.geometry.gapsIn},
      gaps_out = ${toString appearance.geometry.gapsOut},
      border_size = ${toString appearance.geometry.borderWidth},
      snap = { enabled = true, respect_gaps = true },
      col = {
        active_border = { colors = { "${rgba appearance.palette.accent}" }, angle = 0 },
        inactive_border = { colors = { "${rgba appearance.palette.border}" }, angle = 0 },
      },
    },
    decoration = {
      rounding = ${toString appearance.geometry.rounding},
      active_opacity = 1.0,
      inactive_opacity = 1.0,
      blur = { enabled = false, special = false },
    },
    group = {
      col = {
        border_active = { colors = { "${rgba appearance.palette.accent}" }, angle = 0 },
        border_inactive = { colors = { "${rgba appearance.palette.border}" }, angle = 0 },
        border_locked_active = { colors = { "${rgba appearance.palette.focus}" }, angle = 0 },
        border_locked_inactive = { colors = { "${rgba appearance.palette.controlBorder}" }, angle = 0 },
      },
    },
  })
''
