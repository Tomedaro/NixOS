let
  instrument = import ../../../../themes/instrument.nix;
  inherit (instrument) palette font geometry;
in ''
  * {
    font: "${font.mono} ${toString font.uiSize}";
    background-color: transparent;
    text-color: ${palette.textPrimary};
  }
  window {
    width: 640px;
    background-color: ${palette.canvas};
    border: ${toString geometry.borderWidth}px;
    border-color: ${palette.border};
    border-radius: ${toString geometry.rounding}px;
  }
  mainbox { padding: ${toString geometry.padding}px; spacing: ${toString geometry.spacing}px; }
  inputbar {
    children: [ prompt, entry ];
    spacing: ${toString geometry.spacing}px;
    padding: 8px;
    background-color: ${palette.surface};
    border: 1px;
    border-color: ${palette.controlBorder};
    border-radius: ${toString geometry.controlRadius}px;
  }
  prompt { text-color: ${palette.accent}; }
  entry { placeholder: "Search..."; placeholder-color: ${palette.textMuted}; }
  listview { lines: 9; columns: 1; fixed-height: false; spacing: 2px; scrollbar: false; }
  element { padding: 8px; spacing: 10px; border-radius: ${toString geometry.controlRadius}px; }
  element selected { background-color: ${palette.surfaceSelected}; text-color: ${palette.focus}; }
  element-icon { size: 24px; }
  element-text { vertical-align: 0.5; }
  message { padding: 8px; background-color: ${palette.surface}; }
  textbox { text-color: ${palette.textMuted}; }
''
