(module
   (import "js" "wasox_js_print_i64" (func $print_i64 (param i64)))
   (import "js" "wasox_js_arg" (func $js_arg (result i64)))

   (type $float (struct (field $f f64)))
   (type $ocaml_large_int (struct (field i64)))

   (func (export "wasox_print_int_byte") (param $v (ref eq)) (result (ref eq))
      (call $print_i64
         (if (result i64) (ref.test (ref i31) (local.get $v))
            (then (i64.extend_i32_s (i31.get_s (ref.cast (ref i31) (local.get $v)))))
            (else (struct.get $ocaml_large_int 0
                     (ref.cast (ref $ocaml_large_int) (local.get $v))))))
      (ref.i31 (i32.const 0)))

   (func (export "wasox_print_float_byte") (param $v (ref eq)) (result (ref eq))
      (call $print_i64
         (i64.reinterpret_f64
            (struct.get $float 0 (ref.cast (ref $float) (local.get $v)))))
      (ref.i31 (i32.const 0)))

   (func (export "wasox_arg_byte") (param (ref eq)) (result (ref eq))
      (ref.i31 (i32.wrap_i64 (call $js_arg)))))
