#!/usr/bin/env bash

set -euo pipefail

usage() {
  echo "usage: $0 -o WASOCAML [-r OCAMLOPT] [-n NODE] [-d OUTDIR] [-c RUNS] [FILE.ml ...]"
  echo "Times each program as Wasm and as native code, with hyperfine and jq."
  echo "WASOCAML is the ocamlopt of this repository, and OCAMLOPT a native one."
  echo "Ratios leave out the startup time of Node. OCAMLOPTFLAGS replaces -O3."
  echo "plot.py draws the JSON files that this leaves in OUTDIR."
  exit 2
}

here=$(cd "$(dirname "$0")" && pwd)
WASOCAML=
OCAMLOPT=ocamlopt
NODE=node
OUT=
RUNS=5

while getopts "o:r:n:d:c:h" opt; do
  case $opt in
    o) WASOCAML=$OPTARG ;;
    r) OCAMLOPT=$OPTARG ;;
    n) NODE=$OPTARG ;;
    d) OUT=$OPTARG ;;
    c) RUNS=$OPTARG ;;
    *) usage ;;
  esac
done
shift $((OPTIND - 1))
[ -n "$WASOCAML" ] || usage
WASOCAML=$(realpath "$(command -v "$WASOCAML")")
OCAMLOPT=$(realpath "$(command -v "$OCAMLOPT")")

[ $# -gt 0 ] || set -- "$here"/*.ml
[ -n "$OUT" ] || OUT=$(mktemp -d "${TMPDIR:-/tmp}/wasocaml-bench.XXXXXX")
mkdir -p "$OUT"
OUT=$(cd "$OUT" && pwd)
ulimit -s 65000 2>/dev/null || ulimit -s "$(ulimit -H -s)"

time_runs() {
  hyperfine -N --style none "$@" > "$OUT/hyperfine.log" 2>&1 ||
    { cat "$OUT/hyperfine.log" >&2; exit 1; }
}

time_runs --runs 10 --export-json "$OUT/startup.txt" "$NODE -e 0"
startup=$(jq '.results[0].median' "$OUT/startup.txt")

printf '%-14s %10s %10s %8s\n' program "native ms" "wasm ms" ratio
for file in "$@"; do
  name=$(basename "$file" .ml)
  mkdir -p "$OUT/$name"
  cp "$file" "$OUT/$name"
  (cd "$OUT/$name" && "$OCAMLOPT" ${OCAMLOPTFLAGS--O3} "$name.ml" -o a.out &&
    "$WASOCAML" ${OCAMLOPTFLAGS--O3} "$name.ml" -o a.out.wasm) > "$OUT/$name/compile.log" 2>&1 ||
    { echo "$name: compilation failed, see $OUT/$name/compile.log" >&2; exit 1; }
  time_runs --warmup 1 --runs "$RUNS" --export-json "$OUT/$name.json" \
    -n "OCaml native" "$OUT/$name/a.out" \
    -n "Wasocaml" "$NODE --stack-size=8000 $here/main_node.mjs $OUT/$name/a.out.wasm"
  jq -r --arg name "$name" --argjson startup "$startup" '
    [.results[].median] as [$native, $wasm]
    | [$name, $native * 1000, $wasm * 1000, ($wasm - $startup) / $native]
    | @tsv' "$OUT/$name.json"
done | awk -F'\t' '
  { printf "%-14s %10.0f %10.0f %8.2f\n", $1, $2, $3, $4; sum += log($4); n++; fflush() }
  END { if (n) printf "%-14s %10s %10s %8.2f\n", "geometric mean", "", "", exp(sum / n) }'
