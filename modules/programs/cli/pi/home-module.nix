{
  mkMcpNixos,
  piPackage,
}: {
  config,
  pkgs,
  lib,
  ...
}: let
  paths = import ./lib/paths.nix {inherit config;};
  package = import ./package.nix {
    inherit pkgs mkMcpNixos paths piPackage;
  };
  scripts = import ./scripts.nix {
    inherit pkgs lib paths;
    inherit
      (package)
      piWrapped
      piNpm
      engramPackage
      generatedMcpGlobal
      generatedMcpNixos
      ;
  };
  wrappers = import ./wrappers.nix {
    inherit
      pkgs
      lib
      paths
      scripts
      ;
    inherit (package) piWrapped piNpm engramPackage;
  };
in {
  home.packages = [
    package.engramPackage
    package.piNpm
    scripts.piBootstrap
    scripts.piStudyInit
    scripts.piStudyTutorInit
    scripts.piWorkInit
    scripts.piDoctor
    scripts.piHermesDoctor
    scripts.piDriftCheck
    scripts.piCompatCheck
    scripts.piSourceCheck
    scripts.ankiSafeWriter
    scripts.piTestAnkiSafeWriter
    scripts.piResourceInventory
    wrappers.piSmart
    wrappers.piRaw
    wrappers.piAdmin
    wrappers.piReadonly
    wrappers.piCautious
    wrappers.piSafe
    wrappers.piNixos
    wrappers.piStudy
    wrappers.piStudyTutor
    wrappers.piWork
    wrappers.piResearch
    wrappers.piTrusted
    wrappers.piAw
  ];

  home.sessionPath = [
    paths.piNpmBin
  ];
}
