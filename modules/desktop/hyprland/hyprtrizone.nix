{
  pkgs,
  lib,
  hyprlandPackage,
}:
# Reuse the compositor's compiler and complete header dependency cohort. Mixing
# the host nixpkgs Hyprland libraries into a plugin can compile but fail at load.
hyprlandPackage.stdenv.mkDerivation {
  pname = "hyprtrizone";
  version = "0-unstable-be59226";
  src = pkgs.fetchFromGitHub {
    owner = "nyrda";
    repo = "hyprtrizone";
    rev = "be59226f898552ba053927d70c94169d711628da";
    sha256 = "1jsag7wvxxgj0l221va9xvlz8sxxwk8cxrj6g6rxfihnz8453ild";
  };
  patches = [./hyprtrizone-compat.patch];
  nativeBuildInputs = [pkgs.pkg-config];
  buildInputs = [hyprlandPackage.dev] ++ hyprlandPackage.buildInputs;
  strictDeps = true;
  enableParallelBuilding = true;
  installPhase = ''
    runHook preInstall
    install -Dm755 hyprtrizoneLayout.so "$out/lib/hyprtrizoneLayout.so"
    runHook postInstall
  '';
  meta = {
    description = "Centered tiled workspace with independent scrolling side rows";
    homepage = "https://github.com/nyrda/hyprtrizone";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
}
