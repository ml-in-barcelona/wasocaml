#!/usr/bin/env bash
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
OX=${OX:?set OX to an OxCaml 5.4.0-ox19 install prefix}
NODE=${NODE:-node}
out=${OUT:-$here/_build}
mkdir -p "$out"
fail=0
native_only=" tags i32array f32array i8array "
runtime_only=" strings recstatic "
for t in "$@"; do
  name=${t%%:*} arg=${t#*:}; [ "$arg" = "$t" ] && arg=0
  builds="wasox sep lj rt"
  [[ $native_only == *" $name "* ]] && builds="wasox rt"
  [[ $runtime_only == *" $name "* ]] && builds="sep lj rt"
  d=$out/$name; mkdir -p "$d"
  cat "$here/prelude.ml" "$here/$name.ml" > "$d/$name.ml"
  (cd "$d" && "$OX/bin/ocamlopt" -O3 "$name.ml" "$here/stubs.c" -o native.exe) > "$d/native.log" 2>&1 \
    || { echo "$name: native build failed (see $d/native.log)"; fail=1; continue; }
  (cd "$d" && "$here/../wasoxc" "$name.ml" "wasox/$name.wasm") > "$d/wasm.log" 2>&1 \
    || { echo "$name: wasm build failed (see $d/wasm.log)"; fail=1; continue; }
  [[ $builds == *rt* ]] && { "$here/../runtime/link.sh" "$d/wasox/$name.wasm" "$d/rt/$name.js" > "$d/rt.log" 2>&1 \
    || { echo "$name: runtime link failed (see $d/rt.log)"; fail=1; builds=${builds% rt}; }; }
  for m in sep lj; do
    [[ $builds == *$m* ]] || continue
    flag=; [ $m = lj ] && flag=-link-jsir
    mkdir -p "$d/$m" && cp "$d/$name.ml" "$d/$m/"
    (cd "$d/$m" && PATH="$OX/bin:$PATH" ocamlopt -target wasm_of_ocaml $flag -O3 "$name.ml" \
      "$here/stubs.wat" "$here/stubs.js" -o "$name.js") > "$d/$m.log" 2>&1 \
      || { echo "$name: wasm_of_ocaml $m build failed (see $d/$m.log)"; fail=1; }
  done
  exp=$(cd "$d" && WASOX_ARG=$arg ./native.exe)
  for m in $builds; do
    if [ $m = wasox ]; then cmd="$here/../run.mjs wasox/$name.wasm"; else cmd=$m/$name.js; fi
    got=$(cd "$d" && WASOX_ARG=$arg $NODE $cmd 2>&1)
    if [ "$exp" = "$got" ]; then echo "$name $m: ok"; else
      echo "$name $m: DIFFERENT"; echo "  native: $exp" | head -5; echo "  got:    $got" | head -5; fail=1; fi
  done
done
exit $fail
