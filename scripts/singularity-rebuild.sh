#!/usr/bin/env bash
set -euo pipefail

update=0
if [[ "${1:-}" == --update ]]; then
  update=1
  shift
fi
case "${1:-}" in
  -h|--help)
    if ((update)); then
      echo 'Usage: sysup [INPUT ...]'
      echo 'Update all floating inputs (or selected names), build, and switch immediately.'
      echo 'The previous lockfile is backed up. Failures never automatically restore it.'
    else
      echo 'Usage: rebuild [--update [INPUT ...]]'
      echo 'Build ~/NixOS with NH, show the changes, and switch immediately.'
      echo 'Use sysup (or --update) to update dependencies before building.'
    fi
    exit 0
    ;;
esac
if ((!update && $#)); then
  echo 'Usage: rebuild (use sysup to update dependencies)' >&2
  exit 2
fi
for input in "$@"; do
  if [[ ! "$input" =~ ^[a-zA-Z0-9_][a-zA-Z0-9_./-]*$ ]]; then
    printf 'Invalid input name: %s. Use names, not Nix command options.\n' "$input" >&2
    exit 2
  fi
done
if ((EUID == 0)); then
  echo 'Run as your normal user; NH requests elevation for activation.' >&2
  exit 1
fi

flake="${REBUILD_FLAKE:-$HOME/NixOS}"
host="${REBUILD_HOST:-Singularity}"
home_unit="home-manager-${REBUILD_USER:-$USER}.service"
[[ -f "$flake/flake.nix" ]] || { echo "Missing configuration: $flake/flake.nix" >&2; exit 1; }

# Shared by rebuild, updates and advanced bundle tests; held through activation.
exec 9>"${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/nixos-rebuild.lock"
flock -n 9 || { echo 'Another rebuild or maintenance operation is running.' >&2; exit 1; }

update_args=()
backup=''
if ((update)); then
  if [[ -f "$flake/flake.lock" ]]; then
    backup_dir="${XDG_STATE_HOME:-$HOME/.local/state}/singularity/update-backups"
    mkdir -p "$backup_dir"
    backup="$(mktemp "$backup_dir/flake.lock.XXXXXXXX")"
    cp -- "$flake/flake.lock" "$backup"
    printf 'Previous lockfile saved: %s\n' "$backup"
  fi
  if (($#)); then
    for input in "$@"; do update_args+=(--update-input "$input"); done
  else
    update_args=(--update)
  fi
  echo 'Updating dependencies, then building and switching.'
  echo 'Explicit source revisions in flake.nix remain pinned.'
fi

home_manager_error() {
  echo "Home Manager activation failed: $home_unit" >&2
  journalctl -b -u "$home_unit" --no-pager -n 40 >&2 || true
}

# One shortcut is one action; only normal privilege authentication is needed.
unset NH_ASK
printf 'Configuration: %s (%s)\n' "$flake" "$host"
if nh os switch --hostname "$host" --diff always "${update_args[@]}" \
    --no-update-lock-file --no-write-lock-file "$flake"; then
  :
else
  result=$?
  echo 'Operation failed; see the NH output above.' >&2
  if [[ -n "$backup" ]]; then
    printf 'Lockfile was not automatically restored. Backup: %s\n' "$backup" >&2
  fi
  if systemctl is-failed --quiet "$home_unit"; then
    home_manager_error
  fi
  exit "$result"
fi

# A built system is not proof that its home configuration was activated.
if ! systemctl is-active --quiet "$home_unit"; then
  home_manager_error
  exit 1
fi

if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] && command -v hyprctl >/dev/null 2>&1; then
  if ! hyprctl reload config-only; then
    echo 'System switched, but Hyprland configuration reload failed.' >&2
    exit 1
  fi
  errors="$(hyprctl configerrors)" || exit 1
  if [[ -n "${errors//[[:space:]]/}" ]]; then
    printf 'System switched, but Hyprland reports configuration errors:\n%s\n' "$errors" >&2
    exit 1
  fi
fi

echo 'Activated successfully: system and Home Manager.'
if [[ -e /run/booted-system/kernel && -e /run/current-system/kernel &&
      ! /run/booted-system/kernel -ef /run/current-system/kernel ]]; then
  echo 'Reboot when convenient to use the new kernel.'
fi
