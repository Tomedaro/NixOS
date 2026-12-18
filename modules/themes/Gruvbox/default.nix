{
  config,
  lib,
  pkgs,
  ...
}: let
  instrument = import ../instrument.nix;
  p = instrument.palette;
  gtkColors = ''
    @define-color theme_bg_color ${p.surface};
    @define-color theme_fg_color ${p.textPrimary};
    @define-color theme_base_color ${p.canvas};
    @define-color theme_text_color ${p.textPrimary};
    @define-color theme_selected_bg_color ${p.surfaceSelected};
    @define-color theme_selected_fg_color ${p.textPrimary};
    @define-color theme_unfocused_bg_color ${p.surface};
    @define-color theme_unfocused_fg_color ${p.textMuted};
    @define-color borders ${p.border};
    @define-color accent_bg_color ${p.accent};
    @define-color accent_fg_color ${p.canvas};
    @define-color accent_color ${p.accent};
    @define-color window_bg_color ${p.canvas};
    @define-color window_fg_color ${p.textPrimary};
    @define-color view_bg_color ${p.canvas};
    @define-color view_fg_color ${p.textPrimary};
    @define-color card_bg_color ${p.surface};
    @define-color card_fg_color ${p.textPrimary};
    @define-color popover_bg_color ${p.surface};
    @define-color popover_fg_color ${p.textPrimary};
    tooltip {
      background-color: ${p.tooltipSurface};
      color: ${p.textPrimary};
      border: 1px solid ${p.border};
      border-radius: ${toString instrument.geometry.popupRadius}px;
    }
  '';
  gtkThemeName = "Gruvbox-Orange-Dark-Compact-Medium";

  gruvboxGtkBase = pkgs.gruvbox-gtk-theme.override {
    colorVariants = ["dark"];
    sizeVariants = ["compact"];
    themeVariants = ["orange"];
    tweakVariants = ["medium"];
    iconVariants = ["Dark"];
  };

  # GTK 3 rejects `border-spacing`; the upstream theme currently emits it in
  # gtk.css/gtk-dark.css, which makes Electron/Spotify print a warning on start.
  gruvboxGtk = gruvboxGtkBase.overrideAttrs (old: {
    postInstall =
      (old.postInstall or "")
      + ''
        substituteInPlace "$out/share/themes/${gtkThemeName}/gtk-3.0/gtk.css" \
          --replace-fail "  border-spacing: 4px;" ""
        substituteInPlace "$out/share/themes/${gtkThemeName}/gtk-3.0/gtk-dark.css" \
          --replace-fail "  border-spacing: 4px;" ""
      '';
  });

  kvantumThemeName = "Gruvbox-Dark-Brown";

  gruvboxKvantum = pkgs.gruvbox-kvantum.override {
    variant = kvantumThemeName;
  };

  instrumentKvantum = pkgs.runCommand "instrument-kvantum" {} ''
    mkdir -p "$out"
    cp -r "${gruvboxKvantum}/share/Kvantum/${kvantumThemeName}/." "$out/"
    chmod -R u+w "$out"
    substituteInPlace "$out/${kvantumThemeName}.kvconfig" \
      --replace "#232323" "${p.surface}" \
      --replace "#282828" "${p.canvas}" \
      --replace "#2e2e2e" "${p.surfaceHover}" \
      --replace "#504945" "${p.controlBorder}" \
      --replace "#3f3f3f" "${p.border}" \
      --replace "#1d2021" "${p.canvas}" \
      --replace "#665c54cc" "${p.surfaceSelected}" \
      --replace "#665c54bb" "${p.surfaceSelected}" \
      --replace "#ebdbb2" "${p.textPrimary}" \
      --replace "#a89984" "${p.textMuted}" \
      --replace "#fbf1c7" "${p.focus}" \
      --replace "#c2af8d" "${p.textPrimary}" \
      --replace "#b8bb26" "${p.accent}" \
      --replace "#98971a" "${p.warning}"
  '';

  gruvboxIcons = pkgs.gruvbox-plus-icons.override {
    folder-color = "orange";
  };
in {
  _class = "homeManager";

  home.packages =
    [
      gruvboxGtk
      gruvboxKvantum
      gruvboxIcons

      # Qt5 Kvantum engine
      pkgs.libsForQt5.qtstyleplugin-kvantum
    ]
    ++ lib.optionals
    ((pkgs ? kdePackages) && (pkgs.kdePackages ? qtstyleplugin-kvantum))
    [
      # Qt6 / KDE Frameworks 6 Kvantum engine, if available in your nixpkgs
      pkgs.kdePackages.qtstyleplugin-kvantum
    ];

  qt = {
    enable = true;
    platformTheme.name = "gtk3";
    style.name = "kvantum";
  };

  gtk = {
    enable = true;
    gtk2.force = true;

    theme = {
      name = gtkThemeName;
      package = gruvboxGtk;
    };

    iconTheme = {
      package = gruvboxIcons;
      name = "Gruvbox-Plus-Dark";
    };
    font = {
      name = instrument.font.body;
      size = instrument.font.bodySize;
    };

    gtk3.extraCss = gtkColors;

    gtk3.extraConfig = {
      "gtk-application-prefer-dark-theme" = "1";
    };

    gtk4.extraConfig = {
      "gtk-application-prefer-dark-theme" = "1";
    };
  };

  home.sessionVariables = {
    ADW_COLOR_SCHEME = "prefer-dark";
    GTK_THEME = gtkThemeName;

    # Helps some Qt apps under Hyprland actually pick Kvantum.
    QT_STYLE_OVERRIDE = "kvantum";
  };

  dconf.settings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
      gtk-theme = gtkThemeName;
      icon-theme = "Gruvbox-Plus-Dark";
    };
  };

  home.pointerCursor = {
    enable = true;
    gtk.enable = true;
    x11.enable = true;
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Classic";
    size = 24;
  };

  xdg.configFile = {
    "gtk-4.0/assets" = {
      force = true;
      source = "${config.gtk.theme.package}/share/themes/${config.gtk.theme.name}/gtk-4.0/assets";
    };

    "gtk-4.0/gtk.css" = {
      force = true;
      text = ''
        @import url("file://${config.gtk.theme.package}/share/themes/${config.gtk.theme.name}/gtk-4.0/gtk.css");
        ${gtkColors}
      '';
    };

    "gtk-4.0/gtk-dark.css" = {
      force = true;
      text = ''
        @import url("file://${config.gtk.theme.package}/share/themes/${config.gtk.theme.name}/gtk-4.0/gtk-dark.css");
        ${gtkColors}
      '';
    };

    "Kvantum/${kvantumThemeName}".source = instrumentKvantum;

    "Kvantum/kvantum.kvconfig".source = (pkgs.formats.ini {}).generate "kvantum.kvconfig" {
      General.theme = kvantumThemeName;
    };
  };
}
