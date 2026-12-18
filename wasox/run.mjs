import { readFileSync, writeSync } from 'node:fs';
const out = (s) => writeSync(1, s);
const env = {
  wasox_print_int: (n) => { out(`${n}\n`); return 0; },
  wasox_print_float: (f) => { const d = new DataView(new ArrayBuffer(8)); d.setFloat64(0, f); out(`${d.getBigInt64(0)}\n`); return 0; },
  wasox_arg: () => BigInt(process.env.WASOX_ARG ?? 0),
  javascript_exception: WebAssembly.JSTag,
  caml_wrap_exception: (e) => { throw e; },
};
const ops = await WebAssembly.instantiate(readFileSync(new URL('env.wasm', import.meta.url)));
Object.assign(env, ops.instance.exports);
const OCaml = {};
for (const file of process.argv.slice(2)) {
  const { instance } = await WebAssembly.instantiate(readFileSync(file), { env, OCaml });
  Object.assign(OCaml, instance.exports);
  Object.entries(instance.exports).find(([k]) => k.endsWith('.init'))[1]();
}
