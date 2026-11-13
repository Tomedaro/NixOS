{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  libgcc,
}:
stdenv.mkDerivation rec {
  pname = "lean-ctx";
  version = "3.12.2";
  target = stdenv.hostPlatform.linuxArch + "-unknown-linux-gnu";

  src = fetchurl {
    url = "https://github.com/yvgude/lean-ctx/releases/download/v${version}/lean-ctx-${target}.tar.gz";
    hash =
      {
        x86_64 = "sha256-UBpMIJ6S5uI0Xvh1RAlEqgRthrFqjC8t+AmfI0p1oHg=";
        aarch64 = "sha256-qli8pGnrRKK/pbHourXVFk3qwaKOdTQ+dFqrBRQsO08=";
      }.${
        stdenv.hostPlatform.linuxArch
      };
  };

  nativeBuildInputs = [autoPatchelfHook];
  sourceRoot = ".";
  buildInputs = [libgcc];

  installPhase = ''
    install -Dm755 lean-ctx $out/bin/lean-ctx
  '';

  meta = {
    description = "Context OS for AI coding agents — compresses, remembers, routes, and verifies tokens";
    homepage = "https://leanctx.com";
    license = lib.licenses.asl20;
    platforms = ["x86_64-linux" "aarch64-linux"];
    mainProgram = "lean-ctx";
  };
}
