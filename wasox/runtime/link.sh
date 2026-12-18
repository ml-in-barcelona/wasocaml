#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
OX=${OX:?set OX to an OxCaml 5.4.0-ox19 install prefix}
jsoo=${JSOO_WASM_SRC:-$OX/../external/js_of_ocaml/runtime/wasm}
FEATURES="--enable-gc --enable-reference-types --enable-tail-call --enable-multivalue --enable-exception-handling"
code=$1 out=${2:-${1%.wasm}.js}
build=$here/_build runtime=$here/_build/runtime.wasm
mkdir -p "$build"
if [ ! -e "$runtime" ] || [ -n "$(find "$here" -maxdepth 1 -name '*.wat' -newer "$runtime")" ]; then
  mods=()
  for f in "$jsoo"/*.wat; do
    m=$(basename "$f" .wat)
    if [ -e "$here/$m.wat" ]; then mods+=("$m:$here/$m.wat"); else mods+=("$m:$f"); fi
  done
  tmp=$(mktemp "$build/runtime.XXXXXX")
  "$OX/bin/wasm_of_ocaml" link-wasm --binaryen=-g --binaryen-opt=-O3 \
    --set=effects=jspi --enable=portable-int --disable=wasi \
    --allowed-imports=bindings,Math,js,wasm:js-string,wasm:text-encoder,wasm:text-decoder \
    "$tmp" c:"$jsoo/c-impl.wasm" "${mods[@]}" wasox_predef:"$here/predef.wat" wasox_stubs:"$here/stubs.wat"
  mv "$tmp" "$runtime"
fi
assets=${out%.js}.assets
mkdir -p "$assets"
cp "$runtime" "$assets/runtime.wasm"
cp "$code" "$assets/code.wasm"
wasm-as $FEATURES -o "$assets/start.wasm" - <<'EOF'
(module
  (type $thunk (func (result (ref eq))))
  (import "env" "caml_main" (func $caml_main (param (ref func))))
  (import "OCaml" "main" (func $main))
  (func $start (type $thunk) (call $main) (ref.i31 (i32.const 0)))
  (elem declare func $start)
  (func (export "_initialize") (call $caml_main (ref.func $start))))
EOF
{
  printf '('
  sed '$ s/;$//' "$OX/lib/wasm_of_ocaml-compiler/runtime.js"
  printf ')(new Proxy({},{get:(_,p)=>()=>{throw new Error(p+" is not implemented")}}))({"enable_jspi":true,"link":[["runtime",0],["code",0],["start",0]],"generated":{},"src":"%s"});\n' \
    "$(basename "$assets")"
} > "$out"
