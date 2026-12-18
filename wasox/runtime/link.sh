#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
OX=${OX:?set OX to an OxCaml 5.4.0-ox19 install prefix}
jsoo=${JSOO_WASM_SRC:-$OX/../external/js_of_ocaml/runtime/wasm}
FEATURES="--enable-gc --enable-reference-types --enable-tail-call --enable-multivalue --enable-simd --enable-bulk-memory --enable-nontrapping-float-to-int --enable-sign-ext --enable-exception-handling"
units=("$@") out=
last=$((${#units[@]} - 1))
if [[ ${units[$last]} == *.js ]]; then out=${units[$last]}; unset "units[$last]"; last=$((last - 1)); fi
out=${out:-${units[$last]%.wasm}.js}
build=$here/_build runtime=$here/_build/runtime.wasm
mkdir -p "$build"
if [ ! -e "$runtime" ] || [ "$here/../wasox.exe" -nt "$runtime" ] \
  || [ -n "$(find "$here" -maxdepth 1 -name '*.wat' -newer "$runtime")" ]; then
  "$here/../wasox.exe" -tag-module > "$build/tag.wat"
  mods=()
  for f in "$jsoo"/*.wat; do
    m=$(basename "$f" .wat)
    if [ -e "$here/$m.wat" ]; then mods+=("$m:$here/$m.wat"); else mods+=("$m:$f"); fi
  done
  tmp=$(mktemp "$build/runtime.XXXXXX")
  "$OX/bin/wasm_of_ocaml" link-wasm --binaryen=-g --binaryen=--enable-simd --binaryen-opt=-O3 \
    --set=effects=jspi --enable=portable-int --disable=wasi \
    --allowed-imports=bindings,Math,js,wasm:js-string,wasm:text-encoder,wasm:text-decoder \
    "$tmp" c:"$jsoo/c-impl.wasm" wasox_tag:"$build/tag.wat" "${mods[@]}" wasox_predef:"$here/predef.wat" wasox_stubs:"$here/stubs.wat"
  mv "$tmp" "$runtime"
fi
assets=${out%.js}.assets
mkdir -p "$assets"
cp "$runtime" "$assets/runtime.wasm"
merge=()
for u in "${units[@]}"; do merge+=("$u" OCaml); done
wasm-merge $FEATURES "${merge[@]}" -o "$assets/code.wasm"
inits=$(wasm-dis "$assets/code.wasm" | sed -n 's/^ *(export "\(.*\.init\)".*/\1/p')
imports= calls= roots= n=0
for init in $inits; do
  imports+="  (import \"OCaml\" \"$init\" (func \$init$n))"$'\n'
  calls+=" (call \$init$n)"
  roots+="${roots:+,}{\"name\":\"i$n\",\"root\":true,\"export\":\"$init\"}"
  n=$((n + 1))
done
echo "[$roots]" > "$assets/roots.json"
wasm-metadce $FEATURES "$assets/code.wasm" --graph-file "$assets/roots.json" -o "$assets/code.wasm" > /dev/null
wasm-opt $FEATURES -O3 "$assets/code.wasm" -o "$assets/code.wasm"
wasm-as $FEATURES -o "$assets/start.wasm" - <<EOF
(module
  (type \$thunk (func (result (ref eq))))
  (import "env" "caml_main" (func \$caml_main (param (ref func))))
$imports  (func \$start (type \$thunk)$calls (ref.i31 (i32.const 0)))
  (elem declare func \$start)
  (func (export "_initialize") (call \$caml_main (ref.func \$start))))
EOF
{
  printf '('
  sed '$ s/;$//' "$OX/lib/wasm_of_ocaml-compiler/runtime.js"
  printf ')(new Proxy({},{get:(_,p)=>()=>{throw new Error(p+" is not implemented")}}))({"enable_jspi":true,"link":[["runtime",0],["code",0],["start",0]],"generated":{},"src":"%s"});\n' \
    "$(basename "$assets")"
} > "$out"
