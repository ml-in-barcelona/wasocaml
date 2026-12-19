import { execFileSync } from 'node:child_process';
import { mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { basename, dirname, resolve } from 'node:path';

const [tmp, ...units] = process.argv.slice(2);
const here = import.meta.dirname;
const keep = [];
let out;
while (units[0] === '--export' || units[0] === '-o') {
  if (units.shift() === '--export') keep.push(units.shift());
  else out = units.shift();
}
out ??= units.at(-1)?.endsWith('.js') ? units.pop() : units.at(-1)?.replace(/\.wasm$/, '.js');
if (!units.length || !units.every(u => u.endsWith('.wasm')) || !/\.(wasm|js)$/.test(out)) {
  throw new Error('usage: link.sh [--export SYMBOL] [-o OUTPUT.wasm] UNIT.wasm ... [OUTPUT.js]');
}
if (units.some(u => resolve(u) === resolve(out))) throw new Error(`output would overwrite input: ${out}`);
const features = ['gc', 'reference-types', 'tail-call', 'multivalue', 'multimemory', 'simd', 'bulk-memory',
  'nontrapping-float-to-int', 'sign-ext', 'exception-handling'].map(f => `--enable-${f}`);
function wasm(tool, ...args) {
  return execFileSync(`wasm-${tool}`, [...features, ...args], { encoding: 'utf8' });
}
function dce(file, roots, deps, output) {
  const graph = [...deps, ...roots.map((name, i) => ({ name: `root${i}`, root: true, export: name }))];
  writeFileSync(`${tmp}/graph.json`, JSON.stringify(graph));
  return wasm('metadce', file, '-f', `${tmp}/graph.json`, ...(output ? ['-o', output] : ['--dump']));
}
const load = file => new WebAssembly.Module(readFileSync(file));
const program = `${tmp}/units.wasm`;
const live = `${tmp}/live.wasm`;
const code = `${tmp}/code.wasm`;
wasm('merge', `${here}/stubs.wat`, 'env', ...units.flatMap(u => [u, 'OCaml']), '-o', program);
const symbols = WebAssembly.Module.exports(load(program)).map(e => e.name);
const inits = symbols.filter(name => name.endsWith('.init'));
if (!inits.length) throw new Error('no unit initializers');
for (const name of keep) {
  if (!symbols.includes(name)) throw new Error(`unknown export: ${name}`);
}
function liveImports(registrations) {
  dce(program, [...inits, ...keep, ...registrations], [], live);
  wasm('opt', '-O3', '-O3', live, '-o', live);
  const required = new Set();
  for (const { module, name } of WebAssembly.Module.imports(load(live))) {
    if (module === 'env') required.add(name);
    else if (module !== 'js') throw new Error(`unresolved import: ${module}.${name}`);
  }
  return required;
}
const required = liveImports([]);
const main = required.has('ocaml_exception') || required.has('caml_sys_exit') ||
  required.has('caml_unix_exit') || required.has('unix_exit');
const imports = [];
const calls = [];
function init(module, name) {
  const id = `$i${calls.length}`;
  if (!/^[\w.$-]+$/.test(name)) throw new Error(`invalid initializer: ${name}`);
  imports.push(`(import "${module}" "${name}" (func ${id}))`);
  calls.push(`(call ${id})`);
}
const inputs = [];
let deps = [];
if (required.size) {
  const library = `${here}/_build/library.wasm`;
  const jsoo = process.env.JSOO_WASM_SRC || `${process.env.OX}/../external/js_of_ocaml/runtime/wasm`;
  execFileSync('bash', [`${here}/build.sh`, tmp, jsoo]);
  deps = JSON.parse(readFileSync(`${jsoo}/deps.json`, 'utf8'));
  deps.find(d => d.name === 'root').reaches = main ? ['exn'] : [];
  for (const name of ['read_string', 'read_string_stream', 'write_string']) {
    const reaches = ['mem', 'mem_size'];
    if (name === 'write_string') reaches.push('bytes');
    deps.push({ name, import: ['bindings', name], reaches });
  }
  if (main) required.add('caml_main');
  const graph = dce(library, [...required], deps);
  const nodes = [...graph.matchAll(/^node: global\$(\S+)$/gm)].map(m => m[1]);
  const unused = new Set([...graph.matchAll(/^unused: global\$(\S+)$/gm)].map(m => m[1]));
  function needs(name) {
    const matches = nodes.filter(n => n.replace(/_\d+$/, '') === name);
    if (matches.length !== 1) throw new Error(`expected one runtime global named ${name}`);
    return !unused.has(matches[0]);
  }
  const startup = [];
  if (needs('text_converters_available') || needs('string_builtins_available')) startup.push('wasox_init_strings');
  if (needs('caml_global_data')) startup.push('wasox_init_predef');
  for (const name of startup) init('env', name);
  const copies = needs('copies'), arities = needs('arities');
  const registrations = symbols.filter(name =>
    (copies && name.endsWith('.register_copy')) || (arities && name.endsWith('.register_arity')));
  if (registrations.length) {
    for (const name of liveImports(registrations)) required.add(name);
    for (const name of registrations) init('OCaml', name);
  }
  const runtime = `${tmp}/runtime.wasm`;
  dce(library, [...required, ...startup], deps, runtime);
  const c = WebAssembly.Module.imports(load(runtime)).filter(i => i.module === 'c');
  if (c.some(i => i.kind !== 'memory')) {
    inputs.push(`${jsoo}/c-impl.wasm`, 'c');
  } else if (c.length) {
    writeFileSync(`${tmp}/buffer.wat`, '(module (memory (export "memory") 1))');
    inputs.push(`${tmp}/buffer.wat`, 'c');
  }
  inputs.push(runtime, 'env');
}
for (const name of inits) init('OCaml', name);
const body = calls.join(' ');
writeFileSync(`${tmp}/start.wat`, `(module
  ${imports.join('\n  ')}
  ${main ? `(import "env" "caml_main" (func $main (param (ref func))))
  (func $start (result (ref eq)) ${body} (ref.i31 (i32.const 0)))
  (elem declare func $start)
  (func (export "_initialize") (call $main (ref.func $start)))`
    : `(func (export "_initialize") ${body})`})`);
wasm('merge', ...inputs, live, 'OCaml', `${tmp}/start.wat`, 'start', '-o', code);
dce(code, ['_initialize', ...keep], deps, code);
wasm('opt', '--emit-exnref', '--closed-world', '-O3', '-O3', code, '-o', code);
const linked = load(code);
const host = WebAssembly.Module.imports(linked);
for (const i of host) {
  if (['c', 'env', 'OCaml'].includes(i.module)) throw new Error(`unresolved import: ${i.module}.${i.name}`);
}
if (out.endsWith('.wasm')) {
  mkdirSync(dirname(out), { recursive: true });
  writeFileSync(out, readFileSync(code));
  process.exit(0);
}
const assets = out.slice(0, -3) + '.assets';
const src = basename(assets);
const js = [];
if (host.some(i => i.name === 'wasox_js_print_i64')) {
  js.push('wasox_js_print_i64:n=>globalThis.process?.versions?.node?require("node:fs").writeSync(1,n+"\\n"):console.log(String(n))');
}
if (host.some(i => i.name === 'wasox_js_arg')) {
  js.push('wasox_js_arg:()=>BigInt(globalThis.process?.env.WASOX_ARG||0)');
}
let launcher;
if (host.every(i => i.module === 'js')) {
  launcher = `(()=>{
const file=${JSON.stringify(src + '/code.wasm')};
const imports={js:{${js.join(',')}}};
const load=globalThis.process?.versions?.node
  ?WebAssembly.instantiate(require("node:fs").readFileSync(__dirname+"/"+file),imports)
  :WebAssembly.instantiateStreaming(fetch(new URL(file,document.currentScript.src)),imports);
load.then(({instance})=>instance.exports._initialize());
})();\n`;
} else {
  const runtime = `${process.env.OX}/lib/wasm_of_ocaml-compiler/runtime.js`;
  const license = readFileSync(runtime, 'utf8').match(/^(?:\/\/[^\n]*\n)+/)[0];
  const names = host.map(({ module, name }) => {
    const table = module === 'Math' ? 'math' : module.startsWith('wasm:') ? 'string_ops' : module;
    return `${table}.${name}`;
  });
  if (main) names.push('caml_handle_uncaught_exception');
  const body = execFileSync(`${here}/_build/bindings`, [runtime, ...names], { encoding: 'utf8' });
  const args = { enable_jspi: true, generated: {}, src };
  launcher = `${license}(js=>async args=>{${body}})({${js.join(',')}})(${JSON.stringify(args)});\n`;
}
mkdirSync(assets, { recursive: true });
writeFileSync(`${assets}/code.wasm`, readFileSync(code));
writeFileSync(out, launcher);
for (const file of ['start.wasm', 'runtime.wasm', 'roots.json']) {
  rmSync(`${assets}/${file}`, { force: true });
}
