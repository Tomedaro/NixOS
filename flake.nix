{
  description = "NixOS and Home Manager configuration for the Singularity workstation";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hyprland.url = "github:hyprwm/Hyprland/df680d40f81fb72b4f222a427088ff643279b89f";
    # Hyprland is built against its own upstream nixpkgs; Mesa from the same
    # revision is selected in modules/desktop/hyprland/system.nix.
    hyprland.inputs.nixpkgs.url = "github:NixOS/nixpkgs/f4a03c008967841f2a0b3cb7c436fc6fc31671f6";
    # Keep the tested Qwen/Python sidecar cohort pinned with upstream.
    hyprwhspr.url = "github:goodroot/hyprwhspr/9ba73fd35e312ba1a486fba8f2ee409a7ed6adec";
    waybar = {
      url = "github:Alexays/Waybar";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Declarative Flatpak state. `latest` is pinned by flake.lock, so updates
    # remain explicit while following stable nix-flatpak releases.
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";

    # Editors
    nixvim = {
      url = "github:semi710/nvix/e38e8737b2d98abf12465973ddfffc3daa4f48ae";
      inputs.nixpkgs.follows = "nixpkgs";
      # nvix's nixvim must evaluate with the same nixpkgs release as `pkgs`.
      inputs.nixvim.inputs.nixpkgs.follows = "nixpkgs";
      # Image previews stay off; see pkgs/no-vellum/flake.nix.
      inputs.vellum.url = "path:./pkgs/no-vellum";
    };

    # Browser
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake"; # upstream: updated URL
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };

    # Theming / Media
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    betterfox = {
      url = "github:yokoffing/Betterfox";
      flake = false;
    };
    thunderbird-catppuccin = {
      url = "github:catppuccin/thunderbird";
      flake = false;
    };

    # MCP tooling
    mcp-nixos = {
      url = "github:utensils/mcp-nixos";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # AI agent packages
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Claude Desktop: Anthropic's .deb plus the Extra patch layer. Consumed as
    # a plain source pin; see docs/claude-desktop.md before updating.
    claude-desktop-extra = {
      url = "github:patrickjaja/claude-desktop-extra";
      flake = false;
    };

    # Personal inputs
    yt-x = {
      url = "github:Benexl/yt-x";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    bzmenu = {
      url = "github:e-tho/bzmenu";
      inputs.rust-overlay.inputs.nixpkgs.follows = "nixpkgs";
    };
    # Perseverance AI planner, pinned by flake.lock with its own tested nixpkgs.
    # Deploy a new planner commit by pushing it to GitHub, then
    # `nix flake update perseverance-ai` and a rebuild.
    perseverance-ai.url = "github:Tomedaro/perseverance-ai";
  };

  outputs = inputs @ {flake-parts, ...}:
    flake-parts.lib.mkFlake {inherit inputs;} {
      systems = ["x86_64-linux"];

      imports = [
        inputs.treefmt-nix.flakeModule
        ./parts/hosts.nix
        ./parts/apps.nix
        ./parts/checks.nix
        ./parts/dev.nix
      ];

      flake = {
        overlays = import ./overlays {inherit inputs;};
        templates = import ./dev-shells;
      };
    };
}
