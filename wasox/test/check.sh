#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
OX=${OX:?set OX to an OxCaml 5.4.0-ox19 install prefix}
NODE=${NODE:-node}
out=${OUT:-$here/_build}
mkdir -p "$out"
fail=0
if [ "$#" = 0 ]; then set -- floatloop:1000 rtexn:3; fi
(
  mkdir -p "$out/add"
  cd "$out/add"
  cat "$here/prelude.ml" > add.ml
  echo 'let add a b = a + b' >> add.ml
  "$here/../wasoxc" add.ml wasox/add.wasm
  OX='' JSOO_WASM_SRC='' "$NODE" --input-type=module - "$here/../runtime/link.sh" <<'JS'
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
const unit = new WebAssembly.Module(readFileSync('wasox/add.wasm'));
const { name } = WebAssembly.Module.exports(unit).find(e => /^camlAdd__add_.*_code$/.test(e.name));
execFileSync(process.argv[2], ['--export', name, '-o', 'add.wasm', 'wasox/add.wasm']);
const bytes = readFileSync('add.wasm');
const { module, instance } = await WebAssembly.instantiate(bytes);
assert.deepEqual(WebAssembly.Module.imports(module), []);
assert.deepEqual(Object.keys(instance.exports).sort(), ['_initialize', name]);
assert.doesNotMatch(execFileSync('wasm-dis', ['add.wasm'], { encoding: 'utf8' }), /\(memory\b/);
assert.ok(bytes.length < 256, `add grew to ${bytes.length} bytes`);
instance.exports._initialize();
assert.deepEqual(instance.exports[name](14n, 28n, null), [42n, null]);
console.log(`add: ok (${bytes.length} bytes, no imports or memory)`);
JS
)
set +e
tests=()
for t in "$@"; do [ -d "$here/${t%%:*}" ] && tests+=("-opaque $t"); tests+=("$t"); done
native_only=" tags i32array f32array i8array "
runtime_only=" strings recstatic objcb rtexn "
rt_only=" obj objarr objmixed lastarg "
for t in "${tests[@]}"; do
  opaque=; [[ $t == "-opaque "* ]] && { opaque=-opaque; t=${t#-opaque }; }
  name=${t%%:*} arg=${t#*:}; [ "$arg" = "$t" ] && arg=0
  builds="wasox sep lj rt"
  [[ $native_only == *" $name "* ]] && builds="wasox rt"
  [[ $runtime_only == *" $name "* ]] && builds="sep lj rt"
  [[ $rt_only == *" $name "* ]] && builds="rt"
  d=$out/$name$opaque; mkdir -p "$d"
  src=$here units=$name
  [ -d "$here/$name" ] && { src=$here/$name units=$(cat "$src/order") name=${name##*/}$opaque; }
  srcs=() wasms=()
  for u in $units; do
    cat "$here/prelude.ml" "$src/$u.ml" > "$d/$u.ml"; srcs+=("$u.ml"); wasms+=("wasox/$u.wasm")
  done
  (cd "$d" && "$OX/bin/ocamlopt" -O3 $opaque "${srcs[@]}" "$here/stubs.c" -o native.exe) > "$d/native.log" 2>&1 \
    || { echo "$name: native build failed (see $d/native.log)"; fail=1; continue; }
  (cd "$d" && for u in $units; do "$here/../wasoxc" $opaque "$u.ml" "wasox/$u.wasm" || exit; done) > "$d/wasm.log" 2>&1 \
    || { echo "$name: wasm build failed (see $d/wasm.log)"; fail=1; continue; }
  (cd "$d" && "$here/../runtime/link.sh" "${wasms[@]}" "rt/$name.js") > "$d/rt.log" 2>&1 \
    || { echo "$name: runtime link failed (see $d/rt.log)"; fail=1; continue; }
  if [ "$name" = floatloop ] || [ "$name" = rtexn ]; then
    "$NODE" --input-type=module - "$d/rt" "$name" <<'JS' || exit 1
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
const [, , rt, name] = process.argv;
const dir = `${rt}/${name}.assets`;
assert.deepEqual(readdirSync(dir), ['code.wasm']);
const code = readFileSync(`${dir}/code.wasm`);
const bytes = code.length + readFileSync(`${rt}/${name}.js`).length;
assert.ok(bytes < (name === 'floatloop' ? 1024 : 16384), `${name} bundle grew to ${bytes} bytes`);
if (name === 'floatloop') {
  const module = new WebAssembly.Module(code);
  assert.deepEqual(WebAssembly.Module.imports(module).map(i => `${i.module}.${i.name}`).sort(),
    ['js.wasox_js_arg', 'js.wasox_js_print_i64']);
}
JS
  fi
  for m in sep lj; do
    [[ $builds == *$m* ]] || continue
    flag=; [ $m = lj ] && flag=-link-jsir
    mkdir -p "$d/$m" && (cd "$d" && cp "${srcs[@]}" "$m/")
    (cd "$d/$m" && PATH="$OX/bin:$PATH" ocamlopt -target wasm_of_ocaml $flag -O3 $opaque "${srcs[@]}" \
      "$here/stubs.wat" "$here/stubs.js" -o "$name.js") > "$d/$m.log" 2>&1 \
      || { echo "$name: wasm_of_ocaml $m build failed (see $d/$m.log)"; fail=1; }
  done
  exp=$(cd "$d" && WASOX_ARG=$arg ./native.exe 2>&1; echo "exit $?")
  for m in $builds; do
    if [ "$m" = wasox ]; then cmd=("$here/../run.mjs" "${wasms[@]}"); else cmd=("$m/$name.js"); fi
    got=$(cd "$d" && WASOX_ARG=$arg "$NODE" "${cmd[@]}" 2>&1; echo "exit $?")
    if [ "$exp" = "$got" ]; then echo "$name $m: ok"; else
      echo "$name $m: DIFFERENT"; echo "  native: $exp" | head -5; echo "  got:    $got" | head -5; fail=1; fi
  done
done
exit $fail
