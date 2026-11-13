{
  nixvimPackages,
  terminal,
}: {pkgs, ...}: {
  _class = "homeManager";
  home.packages = with pkgs; [
    (nixvimPackages.${stdenv.hostPlatform.system}.full.extend {
      opts = {
        relativenumber = pkgs.lib.mkForce false;
      };

      plugins = {
        hardtime.enable = pkgs.lib.mkForce false;
        snacks.enable = true;
      };

      extraPlugins = [
        (pkgs.vimUtils.buildVimPlugin {
          pname = "vim-coach.nvim";
          version = "unstable-2026-01-23";

          src = pkgs.fetchFromGitHub {
            owner = "shahshlok";
            repo = "vim-coach.nvim";
            rev = "de32ff4b04dadcf21286b7ed6337427e5c53b738";
            hash = "sha256-gXrTWq8pA7T2h4fSpx1F5fFVKbCSQ0VD1fK24q/tMIc=";
          };

          dependencies = with pkgs.vimPlugins; [
            snacks-nvim
          ];
        })
      ];

      extraConfigLua = ''
        require("vim-coach").setup()
      '';
    })
  ];

  xdg.desktopEntries = {
    "nvim" = {
      name = "Neovim wrapper";
      genericName = "Text Editor";
      comment = "Edit text files";
      exec = "${pkgs.${terminal}}/bin/${terminal} --class \"nvim-wrapper\" -e nvim %F";
      icon = "nvim";
      mimeType = [
        "text/plain"
        "text/x-makefile"
      ];
      categories = [
        "Development"
        "TextEditor"
      ];
      terminal = false;
    };
  };
}
