{
  perSystem = {pkgs, ...}: {
    # `nix fmt` formats the tree; `nix flake check` runs checks.treefmt.
    treefmt = {
      projectRootFile = "flake.nix";
      programs = {
        alejandra.enable = true;
        deadnix.enable = true;
        statix.enable = true;
        shellcheck = {
          enable = true;
          severity = "warning";
        };
        shfmt.enable = true;
        stylua.enable = true;
        qmlformat.enable = true;
        ruff-check.enable = true;
        ruff-format.enable = true;
      };
      settings.formatter = {
        # Lint fixes first, then layout, so one pass is idempotent.
        alejandra.priority = 1;
        ruff-format.priority = 1;
        shellcheck = {
          includes = ["scripts/nixos-assist"];
          # direnv's `use flake` files are not standalone shell scripts.
          excludes = ["*.envrc"];
        };
        shfmt = {
          includes = ["scripts/nixos-assist"];
          options = [
            "-i"
            "2"
            "-ci"
          ];
        };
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
