{
  pkgs,
  lib,
  hyprlandPackage,
  policy,
}:
pkgs.writeShellScriptBin "instrument-keyboard" ''
  export INSTRUMENT_KEYBOARD_POLICY=${lib.escapeShellArg (builtins.toJSON policy)}
  export INSTRUMENT_HYPRCTL=${lib.escapeShellArg "${hyprlandPackage}/bin/hyprctl"}
  exec ${pkgs.python3}/bin/python3 ${./keyboard.py} "$@"
''
