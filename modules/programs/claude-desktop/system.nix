# System side of Claude Desktop. The app downloads and version-pins its own
# Claude Code engine (~/.config/Claude/claude-code/<version>/claude), a generic
# glibc binary that needs the FHS loader; without it the Code tab and local
# Cowork sessions fail with "Could not start dynamically linked executable".
{
  _class = "nixos";
  programs.nix-ld.enable = true;
}
