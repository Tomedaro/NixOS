{
  lib,
  appimageTools,
  fetchurl,
}: let
  pname = "learnharness";
  version = "0.6.1";
  src = fetchurl {
    url = "https://github.com/amosblomqvist/learnharness/releases/download/v${version}/LearnHarness-${version}-x86_64.AppImage";
    hash = "sha256-uKAz63QhZ3iT2W5JiLMBU/3+T8bw3EVveUcWG7oEG5g=";
  };
  appimageContents = appimageTools.extract {
    inherit pname version src;
    postExtract = ''
      # electron-updater skips AppImage updates when APPIMAGE is unset.
      # Do not let AppRun substitute its immutable store path as an update target.
      substituteInPlace $out/AppRun \
        --replace-fail '  APPIMAGE="$APPDIR/AppRun"' '  unset APPIMAGE'
    '';
  };
in
  appimageTools.wrapType2 {
    inherit pname version src;
    contents = appimageContents;
    profile = ''
      unset APPIMAGE
    '';
    extraInstallCommands = ''
      install -Dm644 ${appimageContents}/learnharness.desktop $out/share/applications/learnharness.desktop
      substituteInPlace $out/share/applications/learnharness.desktop \
        --replace-fail 'Exec=AppRun --no-sandbox %U' 'Exec=learnharness %U'
      install -Dm644 ${appimageContents}/usr/share/icons/hicolor/512x512/apps/learnharness.png \
        $out/share/icons/hicolor/512x512/apps/learnharness.png
    '';
    meta = {
      description = "Agent harness for adaptive teaching and practice";
      homepage = "https://github.com/amosblomqvist/learnharness";
      license = lib.licenses.agpl3Only;
      platforms = ["x86_64-linux"];
      mainProgram = "learnharness";
    };
  }
