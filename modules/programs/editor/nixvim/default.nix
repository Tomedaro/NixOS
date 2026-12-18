{
  nixvimPackages,
  nvixSnacksModule,
  terminal,
}: {pkgs, ...}: let
  # nvix's snacks module hard-wires its image-preview tools (mermaid-cli pulls
  # in Chromium). Re-import it without them; image previews stay disabled.
  snacksWithoutImageTools = let
    snacks = import nvixSnacksModule;
  in
    pkgs.lib.setFunctionArgs
    (args: builtins.removeAttrs (snacks args) ["extraPackages"])
    (pkgs.lib.functionArgs snacks);
in {
  _class = "homeManager";
  home.packages = with pkgs; [
    # `core` omits nvix's TeX Live profile; Haskell LSP (ghc) is dropped too.
    (nixvimPackages.${stdenv.hostPlatform.system}.core.extend {
      disabledModules = [nvixSnacksModule];
      imports = [snacksWithoutImageTools];

      # snacks' dashboard shells out to `colorscript`.
      extraPackages = [dwt1-shell-color-scripts];

      opts = {
        relativenumber = pkgs.lib.mkForce false;
      };

      plugins = {
        hardtime.enable = pkgs.lib.mkForce false;
        lsp.servers.hls.enable = pkgs.lib.mkForce false;
        snacks.enable = true;
        snacks.settings.image.enabled = pkgs.lib.mkForce false;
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
