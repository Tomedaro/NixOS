{pkgs, ...}: {
  boot = {
    supportedFilesystems = ["ntfs" "exfat" "ext4" "fat32" "btrfs"];
    tmp.cleanOnBoot = true;
    kernelPackages = pkgs.linuxPackages_latest;
    kernelParams = ["preempt=full"];
    loader = {
      efi.canTouchEfiVariables = true;
      efi.efiSysMountPoint = "/boot";
      timeout = null;
      grub = {
        enable = true;
        device = "nodev";
        efiSupport = true;
        useOSProber = false; # Explicit foreign-OS entries are host-owned.
        gfxmodeEfi = "1920x1080"; # Change to 2715x1527 if you have HiDPI
        gfxmodeBios = "1920x1080";
        theme = pkgs.stdenv.mkDerivation {
          pname = "distro-grub-themes";
          version = "3.2";
          src = pkgs.fetchFromGitHub {
            owner = "AdisonCavani";
            repo = "distro-grub-themes";
            rev = "v3.2";
            hash = "sha256-U5QfwXn4WyCXvv6A/CYv9IkR/uDx4xfdSgbXDl5bp9M=";
          };
          installPhase = "mkdir -p $out; tar -xf themes/nixos.tar -C $out";
        };
      };
    };
    # binfmt.registrations.appimage = {
    #   wrapInterpreterInShell = false;
    #   interpreter = "${pkgs.appimage-run}/bin/appimage-run";
    #   recognitionType = "magic";
    #   offset = 0;
    #   mask = ''\\xff\\xff\\xff\\xff\\x00\\x00\\x00\\x00\\xff\\xff\\xff'';
    #   magicOrExtension = ''\\x7fELF....AI\\x02'';
    # };
  };
}
