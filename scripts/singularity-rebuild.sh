#!/usr/bin/env bash
set -euo pipefail

# This is intentionally a small, auditable boot-only deployment tool.
# It never applies a new graphics stack to the currently running session.
HOST="${SINGULARITY_HOST:-Singularity}"
GIT="${SINGULARITY_GIT:-git}"
NIX="${SINGULARITY_NIX:-nix}"
NIX_ENV="${SINGULARITY_NIX_ENV:-nix-env}"
ALEJANDRA="${SINGULARITY_ALEJANDRA:-alejandra}"

usage() {
  cat <<'USAGE'
Usage: rebuild [--check | --build | --boot | --stage-existing STORE_PATH | --mark-good] [--full] [--path]

  --check      Formatting + flake evaluation, never sudo.
  --build      Validate and build system; preserve output under ~/.local/state/singularity.
  --boot       Validate, build and stage for NEXT boot only (default).
  --stage-existing STORE_PATH  Stage a previously built NixOS closure for NEXT boot.
               No evaluation, rebuild or 40 GiB build-space requirement.
  --mark-good  After a successful real login, preserve the running system
               as the known-good GC root. Never marks a candidate automatically.
  --full       Use the pinned flake checks and evaluate supported variants.
  --path       Explicit opt-in to path: semantics (includes untracked files).
  -h, --help   Show help, never sudo.

A staged generation still needs a real reboot and successful login to be trusted.
Choose the previous working generation in GRUB if the new desktop fails.
USAGE
}

mode=boot
mode_chosen=0
full=0
use_path_source=0
stage_existing_path=""
while (($#)); do
  case "$1" in
    --check|--build|--boot|--mark-good)
      if ((mode_chosen)); then
        echo 'Choose exactly one action.' >&2
        exit 2
      fi
      mode=${1#--}
      mode_chosen=1
      ;;
    --stage-existing)
      if ((mode_chosen)); then
        echo 'Choose exactly one action.' >&2
        exit 2
      fi
      if (($# < 2)); then
        echo '--stage-existing requires a /nix/store/...-nixos-system-* path.' >&2
        exit 2
      fi
      mode=stage-existing
      stage_existing_path=$2
      mode_chosen=1
      shift
      ;;
    --full) full=1 ;;
    --path) use_path_source=1 ;;
    --help|-h) usage; exit 0 ;;
    *) printf 'Unknown argument: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

if ((EUID == 0)); then
  echo 'Run rebuild as a normal user, not root.' >&2
  exit 1
fi
if [[ "$mode" == mark-good && ($full -eq 1 || $use_path_source -eq 1) ]]; then
  echo '--mark-good does not accept --full or --path.' >&2
  exit 2
fi
if [[ "$mode" == stage-existing && ($full -eq 1 || $use_path_source -eq 1) ]]; then
  echo '--stage-existing only stages an exact prebuilt closure; --full/--path do not apply.' >&2
  exit 2
fi

repo=""
if repo="$($GIT -C "$PWD" rev-parse --show-toplevel 2>/dev/null)" && [[ -f "$repo/flake.nix" ]]; then
  :
elif [[ -f "$HOME/NixOS/flake.nix" ]]; then
  repo="$HOME/NixOS"
else
  echo 'Cannot locate the NixOS flake. Run from the repo or ~/NixOS.' >&2
  exit 1
fi
cd "$repo"

# Serialize staged deployments and guarded update/bundle operations.
# The updater holds this same lock while invoking rebuild --full --build.
if [[ "${SINGULARITY_MAINTENANCE_LOCK_HELD:-}" != "$repo" ]]; then
  lock_path="$($GIT rev-parse --git-path singularity-maintenance.lock)"
  exec 9>"$lock_path"
  flock -n 9 || { echo 'Another Singularity maintenance operation is running.' >&2; exit 1; }
fi

# Direct GC root; protects the closure from collection, but is not by itself a
# bootloader entry. Existing system generations must still be retained.
good_root=/nix/var/nix/gcroots/singularity-known-good
running_system=""
check_running_system() {
  running_system="$(readlink -f /run/current-system 2>/dev/null || true)"
  if [[ ! "$running_system" == /nix/store/* || ! -x "$running_system/bin/switch-to-configuration" ]]; then
    echo 'Cannot identify a valid running NixOS generation; refusing to change GC roots.' >&2
    exit 1
  fi
}

mark_good() {
  local current_target tmp
  current_target="$(readlink -f "$good_root" 2>/dev/null || true)"
  if [[ "$current_target" == "$running_system" ]]; then
    printf 'Already protected: %s\n' "$running_system"
    return
  fi
  if [[ -e "$good_root" && ! -L "$good_root" ]]; then
    echo "Refusing to overwrite non-symlink: $good_root" >&2
    exit 1
  fi
  tmp="${good_root}.tmp.$$"
  # Atomic replacement. Keep the old root until the new link exists.
  sudo ln -s "$running_system" "$tmp"
  if ! sudo mv -Tf "$tmp" "$good_root"; then
    sudo rm -f "$tmp"
    exit 1
  fi
  printf 'Protected known-good closure: %s\n' "$running_system"
  echo 'Do not prune its system generation from GRUB until a newer one is confirmed.'
}

if [[ "$mode" == mark-good ]]; then
  check_running_system
  echo 'Mark the currently RUNNING generation as good only after verifying login, graphics and networking.'
  if [[ ! -t 0 ]]; then
    echo 'Refusing non-interactive confirmation.' >&2
    exit 1
  fi
  read -r -p "Type 'good' to confirm: " answer
  [[ "$answer" == good ]] || { echo 'Cancelled.'; exit 0; }
  sudo -k
  sudo -v
  mark_good
  exit 0
fi

if [[ "$mode" == stage-existing ]]; then
  # A prebuilt, immutable closure does not depend on the present flake sources.
  flake_ref=""
elif ((use_path_source)); then
  flake_ref="path:$repo"
  echo 'WARNING: --path includes untracked files and potentially large ignored directories.'
else
  mapfile -t untracked_nix < <("$GIT" ls-files --others --exclude-standard -- '*.nix')
  if ((${#untracked_nix[@]})); then
    printf 'Untracked Nix sources (Git flakes omit them):\n' >&2
    printf '  %s\n' "${untracked_nix[@]}" >&2
    echo 'Track them first, or deliberately choose --path.' >&2
    exit 1
  fi
  flake_ref="$repo"
fi

printf 'Repository: %s\nHost: %s\nMode: %s\n' "$repo" "$HOST" "$mode"

# Avoid the repeated 0-byte-free build failures seen on Singularity.
if [[ "$mode" != check && "$mode" != stage-existing ]]; then
  available_kb="$(df -Pk /nix/store | awk 'NR==2 {print $4}')"
  if [[ ! "$available_kb" =~ ^[0-9]+$ ]]; then
    echo 'Cannot read free space for the Nix store.' >&2
    exit 1
  fi
  if ((available_kb < 40 * 1024 * 1024)); then
    printf 'Insufficient disk space: %.1f GiB available, need at least 40 GiB.\n' \
      "$(awk -v n="$available_kb" 'BEGIN {print n / 1048576}')" >&2
    exit 1
  fi
  if ((available_kb < 60 * 1024 * 1024)); then
    echo 'WARNING: below 60 GiB free; a full system upgrade may need more space.' >&2
  fi
fi

# Identify the booted system for any next-boot staging. Only --boot
# authenticates early (before its potentially lengthy build); a prebuilt
# candidate is validated before the first sudo prompt.
if [[ "$mode" == boot || "$mode" == stage-existing ]]; then
  check_running_system
fi
if [[ "$mode" == boot ]]; then
  sudo -k
  sudo -v
fi

if [[ "$mode" == stage-existing ]]; then
  # The provided output must already be valid in the Nix store. Never build,
  # evaluate the flake, or bypass the space guard for any other mode.
  system_path="$stage_existing_path"
  if [[ "$system_path" != /nix/store/*-nixos-system-"$HOST"-* ]] ||
     [[ ! -d "$system_path" ]] ||
     [[ "$(realpath -e -- "$system_path")" != "$system_path" ]] ||
     [[ ! -x "$system_path/bin/switch-to-configuration" ]]; then
    echo "Not an existing $HOST NixOS system closure: $system_path" >&2
    exit 1
  fi
  "$NIX" path-info "$system_path" >/dev/null || {
    echo "Nix does not recognize the closure as a valid store path: $system_path" >&2
    exit 1
  }
  printf 'Reusing immutable, previously built system: %s\n' "$system_path"
else
  echo '[1/3] Check Nix formatting'
  if (( ! full )); then
    # The installed `rebuild` wrapper supplies Alejandra explicitly, while a
    # direct invocation must resolve the formatter from this flake. This also
    # prevents a globally installed, differently-versioned formatter being used.
    if [[ -z "${SINGULARITY_ALEJANDRA:-}" ]]; then
      formatter_out="$("$NIX" build --no-link --print-out-paths \
        --no-update-lock-file --no-write-lock-file \
        "${flake_ref}#formatter.x86_64-linux")"
      ALEJANDRA="$formatter_out/bin/alejandra"
    fi
    if ! command -v "$ALEJANDRA" >/dev/null 2>&1; then
      printf 'Alejandra executable not found: %s\n' "$ALEJANDRA" >&2
      exit 1
    fi
  fi
  if ((full)); then
    echo 'Using the pinned flake formatting check under --full.'
  elif ((use_path_source)); then
    find . -path './.git' -prune -o -path './.pi' -prune -o \
      -type f -name '*.nix' -print0 | xargs -0 -r "$ALEJANDRA" --check
  else
    "$GIT" ls-files -z -- '*.nix' | xargs -0 -r "$ALEJANDRA" --check
  fi

  echo '[2/3] Evaluate flake'
  "$NIX" eval --raw --no-update-lock-file --no-write-lock-file \
    "${flake_ref}#nixosConfigurations.$HOST.config.system.build.toplevel.drvPath" >/dev/null
  if ((full)); then
    "$NIX" flake check --no-eval-cache \
      --option allow-import-from-derivation false \
      --no-update-lock-file --no-write-lock-file "$flake_ref"
    "$NIX" run --no-eval-cache \
      --option allow-import-from-derivation false \
      --no-update-lock-file --no-write-lock-file "$flake_ref#check-variants" -- --flake "$flake_ref"
  fi
  if [[ "$mode" == check ]]; then
    echo 'Validation passed. No NixOS system was built or activated.'
    exit 0
  fi

  echo '[3/3] Build immutable system closure (no activation)'
  # A persistent Nix out-link is an automatic GC root. A successful build
  # remains reusable even when staging is later blocked by low disk space.
  candidate_link="$HOME/.local/state/singularity/built-system"
  mkdir -p "$(dirname "$candidate_link")"
  if [[ -e "$candidate_link" && ! -L "$candidate_link" ]]; then
    echo "Refusing to replace non-symlink candidate: $candidate_link" >&2
    exit 1
  fi
  system_path="$("$NIX" build --out-link "$candidate_link" --print-out-paths \
    --no-update-lock-file --no-write-lock-file \
    "$flake_ref#nixosConfigurations.$HOST.config.system.build.toplevel")"
  if [[ "$system_path" != /nix/store/* || ! -x "$system_path/bin/switch-to-configuration" ]]; then
    echo 'Build did not return a valid NixOS system closure.' >&2
    exit 1
  fi
  printf 'Built: %s\nGC-rooted candidate: %s\n' "$system_path" "$candidate_link"
fi
if [[ "$mode" == build ]]; then
  echo 'Build passed. Nothing was activated or staged.'
  exit 0
fi

if [[ ! -t 0 ]]; then
  echo 'Refusing to stage a new default boot generation non-interactively.' >&2
  exit 1
fi
if [[ ! -L "$good_root" ]]; then
  if [[ -e "$good_root" ]]; then
    echo "Refusing to overwrite non-symlink: $good_root" >&2
    exit 1
  fi
  echo 'No known-good GC root exists; the running generation will be protected first.'
else
  previous_good="$(readlink -f "$good_root" 2>/dev/null || true)"
  if [[ ! -x "$previous_good/bin/switch-to-configuration" ]]; then
    echo 'Known-good root is broken; inspect it before staging an update.' >&2
    exit 1
  fi
  printf 'Existing known-good generation: %s\n' "$previous_good"
fi
# A GC root alone is not a bootable GRUB generation. Ensure at least the
# verified running fallback remains represented in the system profile history.
protected_system="$(readlink -f "$good_root" 2>/dev/null || true)"
if [[ -z "$protected_system" && ! -L "$good_root" ]]; then
  protected_system="$running_system"
fi
boot_fallback=0
for generation in /nix/var/nix/profiles/system-*-link; do
  [[ -L "$generation" ]] || continue
  if [[ "$(readlink -f "$generation")" == "$protected_system" ]]; then
    boot_fallback=1
    break
  fi
done
if (( ! boot_fallback )); then
  echo 'Known-good closure has no retained system-profile generation; refusing to stage.' >&2
  exit 1
fi
printf '\nThis does NOT switch the current graphical session.\n'
read -r -p "Type 'boot' to install this system as the NEXT boot default: " answer
[[ "$answer" == boot ]] || { echo 'Stage cancelled; GC-rooted candidate remains available.'; exit 0; }

sudo -v
if [[ ! -L "$good_root" ]]; then
  mark_good
fi
# Stage EXACTLY the closure we built. This preserves --path semantics and
# avoids a second flake evaluation with potentially different Git behavior.
previous_default="$(readlink -f /nix/var/nix/profiles/system)"
sudo "$NIX_ENV" --profile /nix/var/nix/profiles/system --set "$system_path"
# Ordinary boot staging updates entries; don't unnecessarily reinstall GRUB.
if ! sudo "$system_path/bin/switch-to-configuration" boot; then
  echo 'Boot staging failed; restoring the previous default system profile.' >&2
  sudo "$NIX_ENV" --profile /nix/var/nix/profiles/system --set "$previous_default" || true
  # Best-effort restoration of boot entries, without activating the session.
  if [[ -x "$previous_default/bin/switch-to-configuration" ]]; then
    sudo "$previous_default/bin/switch-to-configuration" boot || true
  fi
  exit 1
fi
printf '\nNext-boot generation staged. Running system was NOT switched.\n'
printf 'After reboot and successful desktop/network tests: rebuild --mark-good\n'
printf 'If graphical login fails, select the previous working NixOS generation in GRUB.\n'
