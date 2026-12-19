{
  config,
  pkgs,
  ...
}: {
  environment.systemPackages =
    (with pkgs; [
      # Remaining host-side tools and integrations; see docs/architecture.md.
      easyeffects
      captive-browser
      bleachbit
      android-tools
      woeusb
      sedutil

      # Coupled development integration
      lean-ctx
    ])
    ++ config.workstationInternal.browser.systemPackages;
}
