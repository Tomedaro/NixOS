{
  officialPackage,
  hyprland,
}: {
  _class = "homeManager";
  imports = [(import ../../modules/programs/chatgpt-desktop {inherit officialPackage;})];

  programs.chatgpt-desktop = {
    enable = true;
    hyprland.enable = hyprland;
  };
}
