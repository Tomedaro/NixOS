{
  extraSource,
  officialPackage,
  hyprland,
}: {
  _class = "homeManager";
  imports = [
    (import ../../modules/programs/claude-desktop {inherit extraSource officialPackage;})
  ];

  programs.claude-desktop = {
    enable = true;
    # "official" drops the Extra patch layer, theme and Quick Entry binding.
    provider = "extra";
    computerUse = false;
    hyprland.enable = hyprland;
  };
}
