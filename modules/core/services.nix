{
  pkgs,
  lib,
  ...
}: {
  # Services to start
  services = {
    libinput.enable = true; # Input Handling
    fstrim.enable = true; # SSD Optimizer
    fwupd.enable = true; # Firmware updates (fwupdmgr)
    devmon.enable = true; # For Mounting USB & More
    gvfs.enable = true; # For Mounting USB & More

    openssh.enable = false;
    blueman.enable = true; # Bluetooth Support
    tumbler.enable = true; # Image/video preview

    pulseaudio.enable = false;
    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;

      # Keep the ALC289 capture preamp at a sane fixed hardware gain and let
      # PipeWire handle the user-facing microphone level in software. This
      # avoids stacking +23.25 dB of ALSA capture gain with browser/WebRTC AGC.
      # 100% in PipeWire is then unity gain, not another hardware boost.
      wireplumber.extraConfig."20-internal-mic-gain" = {
        "wireplumber.settings"."device.routes.default-source-volume" = 1.0;
        "monitor.alsa.rules" = [
          {
            matches = [
              {
                "node.name" = "alsa_input.pci-0000_00_1f.3.analog-stereo";
              }
            ];
            actions.update-props."api.alsa.soft-mixer" = true;
          }
        ];
      };
    };
  };
  # The codec exposes a separate analog Capture control. It was at +23.25 dB,
  # which can clip before PipeWire volume attenuation. Set it once whenever
  # WirePlumber starts; the soft-mixer rule above then leaves it untouched.
  systemd.user.services.internal-mic-gain = {
    description = "Set safe analog gain for the built-in microphone";
    after = ["wireplumber.service"];
    wantedBy = ["wireplumber.service"];
    serviceConfig.Type = "oneshot";
    script = ''
      ${pkgs.alsa-utils}/bin/amixer -q -c PCH sset Capture 15dB
      ${pkgs.alsa-utils}/bin/amixer -q -c PCH sset 'Internal Mic Boost' 0dB
    '';
  };

  systemd.user.services.blueman-applet.serviceConfig.ExecStart = lib.mkForce [
    ""
    "${pkgs.blueman}/bin/blueman-applet"
  ];
}
