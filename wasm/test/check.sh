#!/usr/bin/env bash

set -u

usage() {
  echo "usage: $0 [-o OCAMLOPT] [-n NODE] [-d OUTDIR] [-j JOBS] [FILE.ml | DIR ...]"
  echo "Compiles each file, then compares the Wasm program with the native one,"
  echo "and with the one that WASM=only gives."
  echo "The files of a DIR are compiled separately, then linked."
  echo "OCAMLOPTFLAGS replaces the default flags, -O3."
  exit 2
}

here=$(cd "$(dirname "$0")" && pwd)
OCAMLOPT=ocamlopt
NODE=node
OUT=
JOBS=$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)
[ "$JOBS" -gt 16 ] && JOBS=16

while getopts "o:n:d:j:h" opt; do
  case $opt in
    o) OCAMLOPT=$OPTARG ;;
    n) NODE=$OPTARG ;;
    d) OUT=$OPTARG ;;
    j) JOBS=$OPTARG ;;
    *) usage ;;
  esac
done
shift $((OPTIND - 1))

if [ $# -eq 0 ]; then
  set -- "$here"/*.ml "$here"/regress/*.ml
  for dir in "$here"/regress/*/; do
    [ -d "$dir" ] && set -- "$@" "${dir%/}"
  done
  for file in "$here"/../../testsuite/tests/effect{s,-syntax}/*.ml; do
    case $file in
      # They test error messages, Marshal and Domain.spawn
      */error_messages.ml | */when_test.ml | */marshal.ml | */test_lazy.ml) ;;
      *) set -- "$@" "$file" ;;
    esac
  done
fi

[ -n "$OUT" ] || OUT=$(mktemp -d "${TMPDIR:-/tmp}/wasocaml-check.XXXXXX")
mkdir -p "$OUT"

compile() {
  local ml files
  if [ ! -d "$1" ]; then
    timeout 600 "$OCAMLOPT" $OCAMLOPTFLAGS "$(basename "$1")"
    return
  fi
  files=$("$OCAMLOPT" -depend -sort *.ml) || return 1
  for ml in $files; do
    timeout 600 "$OCAMLOPT" $OCAMLOPTFLAGS -c "$ml" || return 1
  done
  timeout 600 "$OCAMLOPT" $OCAMLOPTFLAGS ${files//.ml/.cmx}
}

check() {
  local file=$1 name dir native wasm
  name=$(basename "$file" .ml)
  dir=$OUT/$(basename "$(dirname "$file")")-$name
  mkdir -p "$dir"
  if [ -d "$file" ]; then cp "$file"/*.ml "$dir"; else cp "$file" "$dir"; fi
  cd "$dir" || return 1
  rm -f a.out a.out.wasm a.out.wat
  if ! compile "$file" > compile.log 2>&1; then
    echo "FAIL $name: compilation failed, see $dir/compile.log"
    return 1
  fi
  if [ ! -s a.out.wasm ]; then
    echo "FAIL $name: no a.out.wasm, see $dir/compile.log"
    return 1
  fi
  rm -rf only
  mkdir only
  cp ./*.ml only
  if ! (cd only && WASM=only compile "$file") > only.log 2>&1; then
    echo "FAIL $name: compilation with WASM=only failed, see $dir/only.log"
    return 1
  fi
  if ! cmp -s a.out.wasm only/a.out; then
    echo "FAIL $name: WASM=only gives another program, see $dir/only"
    return 1
  fi
  timeout 300 ./a.out > native.out 2> native.err
  native=$?
  timeout 300 "$NODE" --stack-size=8000 "$here/main_node.mjs" ./a.out.wasm \
    > wasm.out 2> wasm.err
  wasm=$?
  if [ $native -eq 124 ] || [ $wasm -eq 124 ]; then
    echo "FAIL $name: timed out"
    return 1
  fi
  if [ $native -ne $wasm ]; then
    echo "FAIL $name: exit code $wasm, native $native, see $dir/wasm.err"
    return 1
  fi
  if ! cmp -s native.out wasm.out; then
    echo "FAIL $name: output differs, see $dir/{native,wasm}.out"
    return 1
  fi
  if ! cmp -s native.err wasm.err; then
    echo "FAIL $name: stderr differs, see $dir/{native,wasm}.err"
    return 1
  fi
  echo "ok   $name"
}

export -f compile check
export here OCAMLOPT NODE OUT
export OCAMLOPTFLAGS=${OCAMLOPTFLAGS--O3}
ulimit -s 65000 2>/dev/null || ulimit -s "$(ulimit -H -s)" 2>/dev/null

results=$(printf '%s\0' "$@" | xargs -0 -P "$JOBS" -I{} bash -c 'check "$1"' _ {} | sort)
echo "$results"
failed=$(grep -c '^FAIL' <<< "$results")
passed=$(grep -c '^ok' <<< "$results")
echo
echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ] && [ "$passed" -eq $# ]
