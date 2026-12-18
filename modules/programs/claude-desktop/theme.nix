# Instrument palette as a claude-desktop-extra theme (themes/README.md schema).
# Dark only: light mode keeps Claude's stock palette.
{
  lib,
  appearance,
}: let
  p = appearance.palette;
  inherit (builtins) elemAt floor;

  channels = hex: let
    h = lib.removePrefix "#" hex;
  in
    map (i: lib.fromHexString (builtins.substring i 2 h)) [0 2 4];
  toHex = cs: "#" + lib.concatMapStrings (c: lib.fixedWidthString 2 "0" (lib.toLower (lib.toHexString c))) cs;
  # Linear sRGB-space blend: t = 0 gives a, t = 1 gives b.
  mix = a: b: t: toHex (lib.zipListsWith (x: y: floor (x * (1 - t) + y * t + 0.5)) (channels a) (channels b));

  fmt = x: let
    t = floor (x * 10 + 0.5);
  in "${toString (t / 10)}.${toString (lib.mod t 10)}";
  abs = x:
    if x < 0
    then -x
    else x;
  # Claude's semantic tokens are bare "H S% L%" triplets.
  hsl = hex: let
    cs = map (c: c / 255.0) (channels hex);
    r = elemAt cs 0;
    g = elemAt cs 1;
    b = elemAt cs 2;
    hi = lib.max r (lib.max g b);
    lo = lib.min r (lib.min g b);
    d = hi - lo;
    l = (hi + lo) / 2;
    s =
      if d == 0
      then 0.0
      else d / (1 - abs (2 * l - 1));
    sector =
      if d == 0
      then 0.0
      else if hi == r
      then (g - b) / d
      else if hi == g
      then (b - r) / d + 2
      else (r - g) / d + 4;
    hue = let
      x = 60 * sector;
    in
      if x < 0
      then x + 360
      else x;
  in "${fmt hue} ${fmt (s * 100)}% ${fmt (l * 100)}%";

  textQuiet = mix p.textMuted p.controlBorder 0.5;
  tint = color: mix color p.canvas 0.75;
  ramp = name: color: {
    "--${name}-000" = hsl color;
    "--${name}-100" = hsl color;
    "--${name}-200" = hsl color;
    "--${name}-900" = hsl (tint color);
  };
in {
  inherit (appearance) name;
  dark =
    {
      "--bg-000" = hsl p.surfaceHover;
      "--bg-100" = hsl p.surface;
      "--bg-200" = hsl (mix p.surface p.canvas 0.5);
      "--bg-300" = hsl p.canvas;
      "--bg-400" = hsl p.canvas;
      "--bg-500" = hsl p.canvas;
      "--text-000" = hsl p.textPrimary;
      "--text-100" = hsl p.textPrimary;
      "--text-200" = hsl p.textMuted;
      "--text-300" = hsl p.textMuted;
      "--text-400" = hsl textQuiet;
      "--text-500" = hsl textQuiet;
      "--accent-brand" = hsl p.accent;
      "--accent-000" = hsl p.focus;
      "--accent-100" = hsl p.accent;
      "--accent-200" = hsl p.accent;
      "--accent-900" = hsl p.surfaceSelected;
      "--brand-000" = hsl p.accent;
      "--brand-100" = hsl p.accent;
      "--brand-200" = hsl p.accent;
      "--brand-900" = "0 0% 0%";
      # Dark-mode borders are a light colour; Claude applies alpha at use site.
      "--border-100" = hsl p.textPrimary;
      "--border-200" = hsl p.textPrimary;
      "--border-300" = hsl p.textPrimary;
      "--border-400" = hsl p.textPrimary;
      "--oncolor-100" = hsl p.canvas;
      "--oncolor-200" = hsl p.canvas;
      "--oncolor-300" = hsl p.canvas;
      "--pictogram-100" = hsl p.textPrimary;
      "--pictogram-200" = hsl p.textMuted;
      "--pictogram-300" = hsl textQuiet;
      "--pictogram-400" = hsl p.surfaceHover;
      "--claude-accent-clay" = p.accent;
      "--claude-background-color" = p.surface;
      "--claude-foreground-color" = p.textPrimary;
      "--claude-secondary-color" = p.textMuted;
      "--claude-border" = p.border;
      "--claude-border-300" = p.border;
      "--claude-border-300-more" = p.controlBorder;
      "--claude-text-100" = p.textPrimary;
      "--claude-text-200" = p.textMuted;
      "--claude-text-400" = textQuiet;
      "--claude-text-500" = textQuiet;
      "--claude-description-text" = p.textMuted;
    }
    // ramp "danger" p.error
    // ramp "warning" p.warning
    // ramp "success" p.success;
  chatFont = "'${appearance.font.body}', sans-serif";
  customCss = "code, pre, kbd, samp { font-family: '${appearance.font.mono}', monospace !important; }";
}
