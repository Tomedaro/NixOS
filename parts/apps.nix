{
  lib,
  self,
  ...
}: {
  perSystem = _: let
    singularity = self.nixosConfigurations.Singularity;
    instrument = import ../modules/desktop/hyprland/programs/quickshell/package.nix {
      inherit lib;
      inherit (singularity) pkgs;
      hyprlandPackage = singularity.config.programs.hyprland.package;
      clock24h = singularity.config.workstation.localization.clock24h;
      keyboardPolicy = singularity.config.workstation.keyboard;
    };
    app = package: description: {
      type = "app";
      program = lib.getExe package;
      meta.description = description;
    };
  in {
    packages.hyprwhspr =
      singularity.config.home-manager.users.${singularity.config.workstation.user.name}.programs.hyprwhspr.package;

    apps = {
      instrument-keyboard = app instrument.keyboard "Select synchronized keyboard layouts";
      instrument-preview = app instrument.preview "Preview the Instrument shell components without replacing the desktop";
      instrument-check = app instrument.check "Check packaged Instrument models against isolated service fixtures";
      instrument-trial = app instrument.trial "Try the Instrument bar and compositor preset with automatic Waybar recovery";
      instrument-layout-trial = app instrument.layoutTrial "Try centered workspace layouts without restarting the bar or changing Hyprland";
    };
  };
}
