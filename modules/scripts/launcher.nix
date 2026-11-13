{
  lib,
  pkgs,
  terminal,
  ...
}: let
  wallpaperDir = "${../themes/wallpapers}";
  wallpaperThumbs =
    pkgs.runCommand "wallpaper-thumbnails"
    {
      buildInputs = [pkgs.imagemagick];
    }
    ''
      mkdir -p $out
      for wallpaper in "${wallpaperDir}"/*.{webp,jxl,jpg,jpeg,png,gif}; do
        if [ -f "$wallpaper" ]; then
          wallpaper_name=$(basename "$wallpaper")
          wallpaper_name="''${wallpaper_name%.*}"
          thumbnail_size="320x180"
          if [ ! -f "$out/''${wallpaper_name}.jpg" ]; then
            magick "$wallpaper[0]" -strip -gravity center -thumbnail "''${thumbnail_size}^" -extent "$thumbnail_size" "$out/''${wallpaper_name}.jpg"
          fi
        fi
      done
    '';
in
  pkgs.writeShellScriptBin "launcher" ''
    # check if rofi is already running
    if pidof rofi >/dev/null; then
      pkill rofi
      exit 0
    fi
    rofi_theme="''${XDG_CONFIG_HOME:-$HOME/.config}/rofi/instrument.rasi"


    case $1 in
    drun)
      r_override="entry{placeholder:'Search Applications...';}listview{lines:9;}"

      rofi -show drun -theme "$rofi_theme" -theme-str "$r_override"
      ;;
    window)
      r_override="entry{placeholder:'Search Windows...';}listview{lines:9;}"

      rofi -show window -theme "$rofi_theme" -theme-str "$r_override"
      ;;
    file)
      r_override="entry{placeholder:'Search Files...';}listview{lines:9;}"

      rofi -show filebrowser -theme "$rofi_theme" -theme-str "$r_override"
      ;;
    tmux)
      r_override="entry{placeholder:'Search Tmux Sessions...';}listview{lines:9;}"

      sessions=$(tmux ls -F '#{session_name}: #{session_path} (#{session_windows} windows)' |
        rofi -dmenu -i -theme "$rofi_theme" -theme-str "$r_override" | cut -d: -f1)
      if [[ $sessions ]]; then
        ${terminal} --hold -e tmux attach -t $sessions
      fi
      ;;
    wallpaper)
      r_override="entry{placeholder:'Search Wallpapers...';}"

      CACHE_DIR=${wallpaperThumbs}
      WALLPAPER_DIR="${wallpaperDir}"

      rofi_cmd() {
        rofi -dmenu \
          -i \
          -theme "$rofi_theme" \
          -theme-str "$r_override"
      }

      CHOICE=$(${lib.getExe pkgs.fd} --type f . "''${WALLPAPER_DIR}" \
        | sed 's/.*\///' \
        | while read -r A ; do echo -en "$A\x00icon\x1f""''${CACHE_DIR}"/"''${A%.*}.jpg\n" ; done \
        | rofi_cmd)
      [ -z "$CHOICE" ] && exit 0

      awww img "$WALLPAPER_DIR/$CHOICE" --transition-step 90 --transition-duration 1 --transition-fps 60 --transition-type wipe
      ;;
    emoji)
      r_override="entry{placeholder:'Search Emojis...';}listview{lines:9;}"

      rofi -modi emoji -show emoji -theme "''${rofi_theme}" -theme-str "$r_override"
      ;;
    games)
      r_override="entry{placeholder:'Search Games...';}listview{lines:9;}"

      rofi -show games -modi games -theme "''${rofi_theme}" -theme-str "$r_override"
      ;;
    help | --help | -h)
      echo "Usage: launcher [ACTION]"
      echo "Launch various rofi modes with custom themes and settings."
      echo ""
      echo "Actions:"
      echo "  drun         Launch application search mode"
      echo "  window       Switch between open windows"
      echo "  file         Browse and search files"
      echo "  tmux         Search active tmux sessions"
      echo "  wallpaper    Search and set wallpapers"
      echo "  emoji        Search and insert emojis"
      echo "  games        Launch games menu"
      echo "  help         Display this help message"
      echo "  --help       Same as 'help'"
      echo ""
      echo "If no action is specified, defaults to 'drun' mode."
      exit 0
      ;;
    *) exec "$0" drun ;;
    esac
  ''
