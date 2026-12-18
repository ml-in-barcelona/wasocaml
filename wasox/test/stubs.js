//Provides: wasox_js_print_i64
function wasox_js_print_i64(n) { globalThis.process.getBuiltinModule("node:fs").writeSync(1, String(n) + "\n"); }
//Provides: wasox_js_arg
function wasox_js_arg() { return globalThis.BigInt(globalThis.process.env.WASOX_ARG || 0); }
