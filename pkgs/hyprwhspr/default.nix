{
  lib,
  upstreamPackage,
  wtype,
  hyprlandPackage,
}:
assert lib.assertMsg (lib.versionAtLeast wtype.version "0.5") "hyprwhspr requires wtype >= 0.5 for Unicode input";
  (upstreamPackage.override {
    version = "1.57.0";
    inherit wtype;
  }).overrideAttrs (old: {
    # Keep dictation out of cooperating clipboard history and use wtype for
    # layout-safe paste instead of Hyprland's layout-dependent shortcut.
    patches =
      (old.patches or [])
      ++ [
        ./sensitive-clipboard.patch
        ./layout-safe-paste.patch
      ];

    # The selected compositor's client must win over the session PATH.
    postFixup =
      (old.postFixup or "")
      + ''
        wrapProgram "$out/bin/hyprwhspr" --prefix PATH : ${lib.makeBinPath [hyprlandPackage]}
      '';
  })
