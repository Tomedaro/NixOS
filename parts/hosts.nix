{
  inputs,
  lib,
  self,
  ...
}: let
  mkHost = host:
    inputs.nixpkgs.lib.nixosSystem {
      # Only values needed while resolving imports belong in specialArgs.
      specialArgs = {inherit inputs;};
      modules = [
        ../hosts/${host}
        {
          networking.hostName = lib.mkDefault host;
          # `nixos-version --configuration-revision` names the commit of each generation.
          system.configurationRevision = self.rev or self.dirtyRev or null;
          nixpkgs.overlays = [self.overlays.default];
          _module.args = {
            inherit self;
            nixosConfigurationName = host;
          };
        }
      ];
    };
in {
  flake.nixosConfigurations = lib.genAttrs ["Singularity"] mkHost;
}
