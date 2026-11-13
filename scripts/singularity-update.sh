#!/usr/bin/env bash
set -Eeuo pipefail

# Candidate-only flake updates. No live activation or implicit boot promotion.
usage() {
  cat <<'USAGE'
Usage: singularity-update.sh --input INPUT [--input INPUT ...]
       singularity-update.sh --all --ack-graphics-risk
       singularity-update.sh --help

Requires a CLEAN Git tree, >=60 GiB free, a known-good running system and
at least one retained bootable fallback. Builds and GC-roots the candidate via
scripts/singularity-rebuild.sh --full --build; never activates or reboots.

Pinned flake URLs (including Hyprland and nvix) are NOT advanced by a simple
flake update. Treat graphics-stack changes as a separate, explicit review.
USAGE
}

if ((EUID == 0)); then echo 'Run as normal user.' >&2; exit 1; fi
args=()
all=0
ack=0
while (($#)); do
  case "$1" in
    --input)
      (($# >= 2)) || { echo '--input needs a name.' >&2; exit 2; }
      [[ "$2" =~ ^[a-zA-Z0-9_./-]+$ ]] || { echo 'Invalid input name.' >&2; exit 2; }
      args+=("$2")
      shift 2
      ;;
    --all) all=1; shift ;;
    --ack-graphics-risk) ack=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done
if ((all)); then
  ((${#args[@]} == 0 && ack)) || { echo '--all requires --ack-graphics-risk and no --input arguments.' >&2; exit 2; }
else
  ((${#args[@]} > 0 && !ack)) || { usage >&2; exit 2; }
fi

repo="$(git -C "${PWD}" rev-parse --show-toplevel)"
[[ -f "$repo/flake.nix" && -f "$repo/scripts/singularity-rebuild.sh" ]] || {
  echo 'Run from the Singularity NixOS repository.' >&2; exit 1;
}
cd "$repo"
[[ -z "$(git status --porcelain=v1 --untracked-files=all)" ]] || {
  echo 'Refusing to update a dirty repository: commit or isolate your changes first.' >&2
  git status --short >&2
  exit 1
}
# Share the lock with rebuild and nixos-assist bundle-run.
lock_path="$(git rev-parse --git-path singularity-maintenance.lock)"
exec 9>"$lock_path"
flock -n 9 || { echo 'Another maintenance operation is running.' >&2; exit 1; }
export SINGULARITY_MAINTENANCE_LOCK_HELD="$repo"

free_kb="$(df -Pk /nix/store | awk 'NR == 2 {print $4}')"
[[ "$free_kb" =~ ^[0-9]+$ ]] || exit 1
((free_kb >= 60 * 1024 * 1024)) || {
  echo 'Insufficient space for broad dependency updates (<60 GiB free). Run gc-plan first.' >&2
  exit 1
}
known_good="$(readlink -f /nix/var/nix/gcroots/singularity-known-good 2>/dev/null || true)"
running="$(readlink -f /run/current-system 2>/dev/null || true)"
[[ "$known_good" == "$running" && -x "$running/bin/switch-to-configuration" ]] || {
  echo 'Running system is not marked known-good. Refusing update.' >&2; exit 1;
}
# A GC root does not create a GRUB entry; insist on a retained generation.
fallback=0
for entry in /nix/var/nix/profiles/system-*-link; do
  [[ -L "$entry" ]] || continue
  [[ "$(readlink -f "$entry")" == "$known_good" ]] && fallback=1
done
((fallback)) || { echo 'Known-good generation is absent from the profile history.' >&2; exit 1; }

log_dir="$HOME/.local/state/singularity/update-logs"
mkdir -p "$log_dir"
backup="$(mktemp "$log_dir/flake-lock.before.XXXXXX")"
cp -- flake.lock "$backup"
original_hash="$(sha256sum flake.lock | cut -d' ' -f1)"
candidate_hash=''
completed=0
on_exit() {
  rc=$?
  trap - EXIT
  if ((rc != 0 && completed == 0)); then
    now="$(sha256sum flake.lock | cut -d' ' -f1)"
    if [[ "$now" == "$original_hash" ]]; then
      echo 'Update failed, but the original lock file is unchanged.' >&2
    elif [[ ( -z "$candidate_hash" || "$now" == "$candidate_hash" ) &&
            -z "$(git status --porcelain=v1 --untracked-files=all | grep -v '^ M flake.lock$' || true)" ]]; then
      # This also handles an interrupted/failed `nix flake update`, before
      # candidate_hash has been set. Never overwrite unrelated local edits.
      cp -- "$backup" flake.lock
      echo 'Update/validation failed; previous lock restored. Cached store paths remain.' >&2
    else
      echo "NOT restoring flake.lock: concurrent/other changes detected. Backup: $backup" >&2
    fi
  fi
  exit "$rc"
}
trap on_exit EXIT

echo 'Updating lock file, without changing pinned input URLs.'
if ((all)); then
  nix flake update --flake "$repo"
else
  nix flake update --flake "$repo" "${args[@]}"
fi
candidate_hash="$(sha256sum flake.lock | cut -d' ' -f1)"
[[ "$candidate_hash" != "$original_hash" ]] || {
  echo 'No lock-file changes; nothing to build.'
  completed=1
  exit 0
}
# A concurrent writer not honoring flock could still interfere. Detect at
# critical boundaries and refuse an unsafe automatic restoration.
[[ -z "$(git status --porcelain=v1 --untracked-files=all | grep -v '^ M flake.lock$' || true)" ]] || {
  echo 'Unexpected source changes after update; aborting.' >&2; exit 1;
}

# Reuse the repository's authoritative validations and rooted build.
bash scripts/singularity-rebuild.sh --full --build
[[ "$(sha256sum flake.lock | cut -d' ' -f1)" == "$candidate_hash" ]] || {
  echo 'Lock changed during build; review manually.' >&2; exit 1;
}
completed=1
echo 'Candidate compiled and rooted. Nothing was boot-staged or activated.'
echo "Review: git diff -- flake.lock"
echo 'To stage the exact candidate later:'
echo '  bash scripts/singularity-rebuild.sh --stage-existing "$(readlink -f ~/.local/state/singularity/built-system)"'
echo "Original flake.lock backup: $backup"
