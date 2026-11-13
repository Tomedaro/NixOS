{
  pkgs,
  lib,
}:
pkgs.buildGoModule rec {
  pname = "engram";
  version = "3.7.0";
  src = pkgs.fetchFromGitHub {
    owner = "Gentleman-Programming";
    repo = "engram";
    rev = "v${version}";
    hash = "sha256-RuNg8m+zspKQy5m10ay+Y7dWKCJrDPOGAD0TRPGFSm0=";
  };
  vendorHash = "sha256-hkwwuqar4ngDUWM2XctkiVm8TpfQWnUws/sDxDyvQxU=";
  subPackages = ["cmd/engram"];
  ldflags = ["-s" "-w" "-X main.version=${version}"];
  doCheck = false;
  meta = with lib; {
    description = "Persistent memory system for AI coding agents";
    homepage = "https://github.com/Gentleman-Programming/engram";
    license = licenses.mit;
    mainProgram = "engram";
  };
}
