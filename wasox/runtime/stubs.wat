(module
   (import "js" "wasox_js_print_i64" (func $print (param i64)))
   (import "js" "wasox_js_arg" (func $arg (result i64)))

   (func $print_i64 (export "wasox_print_int") (param $n i64) (result (ref eq))
      (call $print (local.get $n))
      (ref.i31 (i32.const 0)))

   (func (export "wasox_print_float") (param $f f64) (result (ref eq))
      (return_call $print_i64 (i64.reinterpret_f64 (local.get $f))))

   (func (export "wasox_arg") (param (ref eq)) (result i64)
      (call $arg)))
