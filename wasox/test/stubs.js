//Provides: wasox_js_print_i64
function wasox_js_print_i64(n) { console.log(String(n)); }
//Provides: wasox_js_arg
function wasox_js_arg() { return globalThis.BigInt(globalThis.process.env.WASOX_ARG || 0); }
