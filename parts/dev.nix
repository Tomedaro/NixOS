{
  perSystem = {pkgs, ...}: {
    # `nix fmt` formats the tree; `nix flake check` runs checks.treefmt.
    treefmt = {
      projectRootFile = "flake.nix";
      programs = {
        alejandra.enable = true;
        deadnix.enable = true;
        statix.enable = true;
      };
    };

    devShells.default = pkgs.mkShellNoCC {
      packages = [
        pkgs.git
        pkgs.nix
      ];
    };
  };
}
