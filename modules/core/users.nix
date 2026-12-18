{
  config,
  pkgs,
  inputs,
  ...
}: let
  username = config.workstation.user.name;
in {
  imports = [inputs.home-manager.nixosModules.home-manager];

  assertions = [
    {
      assertion = builtins.length config.home-manager.sharedModules == 0;
      message = ''
        Home Manager ownership: home-manager.sharedModules must stay empty.
        Import personal features into the intended user's composition instead.
        Shared modules would silently apply personal policy to every managed account.
      '';
    }
  ];

  programs.dconf.enable = true;

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    overwriteBackup = true;
    backupFileExtension = "backup";
  };

  users = {
    mutableUsers = true;
    users.${username} = {
      isNormalUser = true;
      extraGroups = [
        "wheel" # sudo access
        "input"
        "networkmanager"
        "video"
        "audio"
        "libvirtd"
        "kvm"
      ];
      shell = pkgs.zsh;
      ignoreShellProgramCheck = true;
    };
  };

  nix.settings.allowed-users = [username];
}
