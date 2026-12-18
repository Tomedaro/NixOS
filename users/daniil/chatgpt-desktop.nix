{officialPackage}: {
  _class = "homeManager";
  imports = [(import ../../modules/programs/chatgpt-desktop {inherit officialPackage;})];

  programs.chatgpt-desktop = {
    enable = true;
    hyprland.enable = true;
  };
}
