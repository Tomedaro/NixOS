#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$HOME/NixOS"
cd "$REPO_ROOT"

export GIT_PAGER=cat
export PAGER=cat
export NO_COLOR=1

if (($#)); then
  echo "Usage: $0" >&2
  exit 2
fi

LOG="${AI_DEV_LOG:-/tmp/ai-rebuild-nixos-$(date +%Y%m%d-%H%M%S).txt}"
mkdir -p "$(dirname "$LOG")"

finish() {
  status=$?
  echo
  echo "===== command exit status ====="
  echo "$status"
  if command -v wl-copy >/dev/null 2>&1; then
    wl-copy < "$LOG" || true
    echo
    echo "===== copied full output to clipboard ====="
  else
    echo
    echo "===== wl-copy not found; output not copied ====="
  fi
  echo "$LOG"
  exit "$status"
}

exec > >(tee "$LOG") 2>&1
trap finish EXIT

echo "===== repo ====="
pwd

echo
echo "===== git status before rebuild ====="
git status --short


echo
echo "===== rebuilding and activating Singularity ====="
bash "$REPO_ROOT/scripts/singularity-rebuild.sh"

echo
echo "===== phone bridge status ====="
systemctl --user status phone-bridge.service --no-pager || true

echo
echo "===== git status after rebuild ====="
git status --short
