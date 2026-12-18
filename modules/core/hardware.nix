{
  config,
  lib,
  ...
}: let
  hostname = config.networking.hostName;
  bluetoothSupport = config.workstation.hardware.bluetooth;
in {
  hardware = {
    # External monitor DDC/CI: loads i2c-dev and grants local-seat access to /dev/i2c-*.
    i2c.enable = true;

    logitech.wireless.enable = false;
    graphics.enable = true;
    enableRedistributableFirmware = true;
    keyboard.qmk.enable = true;
    bluetooth = {
      enable = bluetoothSupport;
      powerOnBoot = bluetoothSupport;
      # Keep only the user-visible adapter name. BlueZ's current defaults are
      # sufficient for transport mode, security, reconnect policy and GATT.
      settings.General.Name = hostname;
    };
  };
}
