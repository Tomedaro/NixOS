#!/usr/bin/env bash
set -euo pipefail

# Source entrypoint; the packaged sysup command calls the same implementation.
exec bash "$(dirname -- "${BASH_SOURCE[0]}")/singularity-rebuild.sh" --update "$@"
