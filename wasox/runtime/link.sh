#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$here/_build"
tmp=$(mktemp -d "$here/_build/link.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
"${NODE:-node}" "$here/link.mjs" "$tmp" "$@"
