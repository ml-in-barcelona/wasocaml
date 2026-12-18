(module
   (import "int64" "caml_copy_int64"
      (func $caml_copy_int64 (param i64) (result (ref eq))))
   (import "int64" "caml_int64_format"
      (func $caml_int64_format (param (ref eq) (ref eq)) (result (ref eq))))
   (import "ints" "caml_int_of_string"
      (func $caml_int_of_string (param (ref eq)) (result (ref eq))))
   (import "portableint" "portable_int_val"
      (func $portable_int_val (param (ref eq)) (result i64)))
   (import "sys" "caml_sys_getenv"
      (func $caml_sys_getenv (param (ref eq)) (result (ref eq))))
   (import "io" "caml_ml_open_descriptor_out"
      (func $caml_ml_open_descriptor_out (param (ref eq)) (result (ref eq))))
   (import "io" "caml_ml_output"
      (func $caml_ml_output (param (ref eq) (ref eq) (ref eq) (ref eq)) (result (ref eq))))
   (import "io" "caml_ml_flush"
      (func $caml_ml_flush (param (ref eq)) (result (ref eq))))

   (type $bytes (array (mut i8)))

   (@string $fmt "%d")
   (@string $newline "\n")
   (@string $arg_var "WASOX_ARG")

   (global $stdout (mut (ref null eq)) (ref.null eq))

   (func $output (param $s (ref eq))
      (local $ch (ref eq))
      (if (ref.is_null (global.get $stdout))
         (then
            (global.set $stdout
               (call $caml_ml_open_descriptor_out (ref.i31 (i32.const 1))))))
      (local.set $ch (ref.as_non_null (global.get $stdout)))
      (drop (call $caml_ml_output (local.get $ch) (local.get $s)
         (ref.i31 (i32.const 0))
         (ref.i31 (array.len (ref.cast (ref $bytes) (local.get $s))))))
      (drop (call $caml_ml_flush (local.get $ch))))

   (func $print_i64 (export "wasox_print_int") (param $n i64) (result (ref eq))
      (call $output
         (call $caml_int64_format (global.get $fmt)
            (call $caml_copy_int64 (local.get $n))))
      (call $output (global.get $newline))
      (ref.i31 (i32.const 0)))

   (func (export "wasox_print_float") (param $f f64) (result (ref eq))
      (return_call $print_i64 (i64.reinterpret_f64 (local.get $f))))

   (func (export "wasox_arg") (param (ref eq)) (result i64)
      (call $portable_int_val
         (call $caml_int_of_string
            (call $caml_sys_getenv (global.get $arg_var))))))
