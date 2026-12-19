#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
OX=${OX:?set OX to an OxCaml 5.4.0-ox19 install prefix}
tmp=$1 jsoo=$2
build=$here/_build runtime=$here/_build/library.wasm
if [ ! -e "$build/bindings" ] || [ "$here/bindings.ml" -nt "$build/bindings" ] || [ "$0" -nt "$build/bindings" ]; then
  lib=$OX/lib/js_of_ocaml-compiler
  cp "$here/bindings.ml" "$tmp/"
  "$OX/bin/ocamlopt" -I +compiler-libs -I "$lib" -I "$lib/private/sedlex" ocamlcommon.cmxa \
    "$lib"/private/{menhirLib,gen,sedlex}/*.cmxa js_of_ocaml_compiler.cmxa \
    "$tmp/bindings.ml" -o "$tmp/bindings"
  mv "$tmp/bindings" "$build/bindings"
fi
if [ ! -e "$runtime" ] || [ "$here/../wasox.exe" -nt "$runtime" ] || [ "$0" -nt "$runtime" ] \
  || [ -n "$(find "$here" "$jsoo" -maxdepth 1 \( -name '*.wat' -o -name c-impl.wasm \) -newer "$runtime")" ]; then
  "$here/../wasox.exe" -tag-module > "$tmp/tag.wat"
  mods=()
  for f in "$jsoo"/*.wat; do
    m=$(basename "$f" .wat)
    if [ -e "$here/$m.wat" ]; then f=$here/$m.wat; fi
    if [ "$m" = jsstring ]; then
      sed 's/(start \([$]init\))/(export "wasox_init_strings" (func \1))/' "$f" > "$tmp/jsstring.wat"
      f=$tmp/jsstring.wat
    fi
    mods+=("$m:$f")
  done
  "$OX/bin/wasm_of_ocaml" link-wasm --binaryen=-g --binaryen=--enable-simd --binaryen-opt=-O3 \
    --set=effects=jspi --enable=portable-int --disable=wasi \
    --allowed-imports=c,bindings,Math,js,wasm:js-string,wasm:text-encoder,wasm:text-decoder \
    "$tmp/library.wasm" wasox_tag:"$tmp/tag.wat" "${mods[@]}" wasox_predef:"$here/predef.wat"
  mv "$tmp/library.wasm" "$runtime"
fi
