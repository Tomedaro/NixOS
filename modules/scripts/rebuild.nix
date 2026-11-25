{
  nixosConfigurationName,
  config,
  pkgs,
  ...
}: let
  entrypoint = name: args:
    pkgs.writeShellScriptBin name ''
      export REBUILD_HOST=${pkgs.lib.escapeShellArg nixosConfigurationName}
      export REBUILD_USER=${pkgs.lib.escapeShellArg config.workstation.user.name}
      export REBUILD_FLAKE=${pkgs.lib.escapeShellArg config.programs.nh.flake}
      export PATH=${pkgs.lib.makeBinPath [config.programs.nh.package pkgs.util-linux pkgs.systemd pkgs.coreutils]}:$PATH
      exec ${pkgs.bash}/bin/bash ${../../scripts/singularity-rebuild.sh} ${pkgs.lib.escapeShellArgs args} "$@"
    '';
in
  pkgs.symlinkJoin {
    name = "nixos-maintenance";
    paths = [
      (entrypoint "rebuild" [])
      (entrypoint "sysup" ["--update"])
    ];
    meta.mainProgram = "rebuild";
  }
