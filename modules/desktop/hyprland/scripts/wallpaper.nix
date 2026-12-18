{
  pkgs,
  defaultWallpaper,
  awwwPackage ? pkgs.awww,
  ...
}: let
  awww = "${awwwPackage}/bin/awww";
in
  pkgs.writeShellScriptBin "wallpaper" ''
    # The HM service starts asynchronously. Probe its actual IPC response and
    # wait for at least one output, rather than assuming a startup delay.
    ready=false
    deadline=$((SECONDS + 10))
    while [ "$SECONDS" -lt "$deadline" ]; do
      if outputs="$(${pkgs.coreutils}/bin/timeout 1 ${awww} query 2>/dev/null)" && [ -n "$outputs" ]; then
        ready=true
        break
      fi
      ${pkgs.coreutils}/bin/sleep 0.1
    done
    if [ "$ready" != true ]; then
      echo "awww did not become ready with an output" >&2
      exit 1
    fi

    # A missing cache is normal on first login; use the default in that case.
    if ! restored="$(${pkgs.coreutils}/bin/timeout 5 ${awww} restore 2>&1)"; then
      printf 'Cached wallpaper restore failed; checking whether a default is needed: %s\n' "$restored" >&2
    fi
    if ! outputs="$(${pkgs.coreutils}/bin/timeout 5 ${awww} query)"; then
      echo "awww became unavailable during wallpaper restore" >&2
      exit 1
    fi
    if ! printf '%s\n' "$outputs" | ${pkgs.gnugrep}/bin/grep -q "image:"; then
      ${pkgs.coreutils}/bin/timeout 5 ${awww} img "${../../../themes/wallpapers/${defaultWallpaper}}" --transition-step 255 --transition-duration 1 --transition-fps 60 --transition-type none
    fi
  ''
