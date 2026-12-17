#!/usr/bin/env bash
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
OX=${OX:?set OX to an OxCaml 5.4.0-ox19 install prefix}
NODE=${NODE:-node}
out=${OUT:-$here/_build}
mkdir -p "$out"
fail=0
for t in "$@"; do
  name=${t%%:*} arg=${t#*:}; [ "$arg" = "$t" ] && arg=0
  d=$out/$name; mkdir -p "$d"
  cat "$here/prelude.ml" "$here/$name.ml" > "$d/$name.ml"
  (cd "$d" && "$OX/bin/ocamlopt" -O3 "$name.ml" "$here/stubs.c" -o native.exe) > "$d/native.log" 2>&1 \
    || { echo "$name: native build failed (see $d/native.log)"; fail=1; continue; }
  (cd "$d" && "$here/../wasoxc" "$name.ml" "$name.wasm") > "$d/wasm.log" 2>&1 \
    || { echo "$name: wasm build failed (see $d/wasm.log)"; fail=1; continue; }
  for m in sep lj; do
    flag=; [ $m = lj ] && flag=-link-jsir
    mkdir -p "$d/$m" && cp "$d/$name.ml" "$d/$m/"
    (cd "$d/$m" && PATH="$OX/bin:$PATH" ocamlopt -target wasm_of_ocaml $flag -O3 "$name.ml" \
      "$here/stubs.wat" "$here/stubs.js" -o "$name.js") > "$d/$m.log" 2>&1 \
      || { echo "$name: wasm_of_ocaml $m build failed (see $d/$m.log)"; fail=1; }
  done
  exp=$(cd "$d" && WASOX_ARG=$arg ./native.exe)
  for r in "wasox:$NODE $here/../run.mjs $name.wasm" "sep:$NODE sep/$name.js" "lj:$NODE lj/$name.js"; do
    got=$(cd "$d" && WASOX_ARG=$arg ${r#*:} 2>&1)
    if [ "$exp" = "$got" ]; then echo "$name ${r%%:*}: ok"; else
      echo "$name ${r%%:*}: DIFFERENT"; echo "  native: $exp" | head -5; echo "  got:    $got" | head -5; fail=1; fi
  done
done
exit $fail
