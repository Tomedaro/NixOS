{
  nixosConfigurationName,
  pkgs,
  ...
}:
# Keep the substantive script in a normal .sh file. Both CI and local preflight
# can run `bash -n` on it without first evaluating a generated Nix expression.
pkgs.writeShellScriptBin "rebuild" ''
  export SINGULARITY_HOST=${pkgs.lib.escapeShellArg nixosConfigurationName}
  export SINGULARITY_GIT=${pkgs.git}/bin/git
  export SINGULARITY_NIX=${pkgs.nix}/bin/nix
  export SINGULARITY_NIX_ENV=${pkgs.nix}/bin/nix-env
  export SINGULARITY_ALEJANDRA=${pkgs.alejandra}/bin/alejandra
  exec ${pkgs.bash}/bin/bash ${../../scripts/singularity-rebuild.sh} "$@"
''
