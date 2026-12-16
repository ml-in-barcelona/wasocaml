(module
  (type $Float (sub final (struct (field (mut f64)))))
  (type $Int32 (sub final (struct (field (mut i32)))))
  (type $Int64 (sub final (struct (field (mut i64)))))
  (type $String (sub final (array (mut i8))))
  (type $FloatArray (sub final (array (mut f64))))
  (type $Gen_block (sub (array (mut (ref eq)))))
  (type $Array (sub final $Gen_block (array (mut (ref eq)))))
  (rec
    (type $Func_1 (func (param (ref eq) (ref $Env)) (result i32 (ref eq))))
    (type $Env (sub (struct (field (mut i8)) (field (mut (ref $Func_1)))))))
  (type $Named
    (struct (field $name (ref $String)) (field $value (ref eq))
      (field $next (ref null $Named))))
  (type $Pending
    (struct
      (field $a (ref $Gen_block)) (field $ia (mut i32))
      (field $b (ref $Gen_block)) (field $ib (mut i32))
      (field $count (mut i32)) (field $next (ref null $Pending))))

  (type $Int64s (sub final (array (mut i64))))
  ;; A mutex or a condition; $id stands for its address in comparisons
  (type $Sync (struct (field $id i32) (field $locked (mut i32))))
  (rec
    (type $Fiber
      (sub final
        (struct
          (field $cell externref)
          (field $retc (mut (ref eq)))
          (field $exnc (mut (ref eq)))
          (field $effc (mut (ref eq)))
          (field $parent (mut (ref null $Fiber)))))))
  (type $Blake2
    (struct (field $h (ref $Int64s)) (field $length (mut i64))
      (field $buffer (ref $String)) (field $used (mut i32))))

  (import "js_runtime" "memory" (memory 1))
  (import "js_runtime" "write" (func $js_write (param i32 i32)))
  (import "js_runtime" "putchar" (func $js_putchar (param i32 i32)))
  (import "js_runtime" "flush" (func $js_flush (param i32)))
  (import "js_runtime" "exit" (func $js_exit (param i32)))
  (import "js_runtime" "getenv" (func $js_getenv (param i32) (result i32)))
  (import "js_runtime" "argv" (func $js_argv (param i32) (result i32)))
  (import "js_runtime" "time" (func $js_time (result f64)))
  (import "js_runtime" "random" (func $js_random (result i32)))
  (import "js_runtime" "md5" (func $js_md5 (param i32) (result i32)))
  (import "js_runtime" "format_int"
    (func $js_format_int (param i32 i64 i32) (result i32)))
  (import "js_runtime" "format_float"
    (func $js_format_float (param i32 f64) (result i32)))
  (import "js_runtime" "hexstring_of_float"
    (func $js_hexstring_of_float (param f64 i32 i32) (result i32)))
  (import "js_runtime" "int_of_string"
    (func $js_int_of_string (param i32 i32) (result i32 i64)))
  (import "js_runtime" "float_of_string"
    (func $js_float_of_string (param i32) (result i32 f64)))
  (import "js_runtime" "acos" (func $acos (param f64) (result f64)))
  (import "js_runtime" "acosh" (func $acosh (param f64) (result f64)))
  (import "js_runtime" "asin" (func $asin (param f64) (result f64)))
  (import "js_runtime" "asinh" (func $asinh (param f64) (result f64)))
  (import "js_runtime" "atan" (func $atan (param f64) (result f64)))
  (import "js_runtime" "atan2" (func $atan2 (param f64 f64) (result f64)))
  (import "js_runtime" "atanh" (func $atanh (param f64) (result f64)))
  (import "js_runtime" "cbrt" (func $cbrt (param f64) (result f64)))
  (import "js_runtime" "cos" (func $cos (param f64) (result f64)))
  (import "js_runtime" "cosh" (func $cosh (param f64) (result f64)))
  (import "js_runtime" "erf" (func $erf (param f64) (result f64)))
  (import "js_runtime" "erfc" (func $erfc (param f64) (result f64)))
  (import "js_runtime" "exp" (func $exp (param f64) (result f64)))
  (import "js_runtime" "exp2" (func $exp2 (param f64) (result f64)))
  (import "js_runtime" "expm1" (func $expm1 (param f64) (result f64)))
  (import "js_runtime" "fma" (func $fma (param f64 f64 f64) (result f64)))
  (import "js_runtime" "fmod" (func $fmod (param f64 f64) (result f64)))
  (import "js_runtime" "hypot" (func $hypot (param f64 f64) (result f64)))
  (import "js_runtime" "ldexp" (func $ldexp (param f64 i32) (result f64)))
  (import "js_runtime" "log" (func $log (param f64) (result f64)))
  (import "js_runtime" "log10" (func $log10 (param f64) (result f64)))
  (import "js_runtime" "log1p" (func $log1p (param f64) (result f64)))
  (import "js_runtime" "log2" (func $log2 (param f64) (result f64)))
  (import "js_runtime" "pow" (func $pow (param f64 f64) (result f64)))
  (import "js_runtime" "sin" (func $sin (param f64) (result f64)))
  (import "js_runtime" "sinh" (func $sinh (param f64) (result f64)))
  (import "js_runtime" "tan" (func $tan (param f64) (result f64)))
  (import "js_runtime" "tanh" (func $tanh (param f64) (result f64)))

  (import "runtime" "caml_failwith"
    (func $caml_failwith (param (ref eq)) (result (ref eq))))
  (import "runtime" "caml_invalid_argument"
    (func $caml_invalid_argument (param (ref eq)) (result (ref eq))))
  (import "runtime" "caml_raise_sys_error"
    (func $caml_raise_sys_error (param (ref eq)) (result (ref eq))))
  (import "runtime" "caml_raise_not_found"
    (func $caml_raise_not_found (result (ref eq))))
  (import "runtime" "caml_array_bound_error"
    (func $caml_array_bound_error (result (ref eq))))
  (import "runtime" "callback"
    (func $callback (param (ref eq) (ref eq)) (result i32 (ref eq))))
  (import "runtime" "caml_raise"
    (func $caml_raise (param (ref eq)) (result (ref eq))))
  (import "runtime" "alloc_stack"
    (func $alloc_stack (param (ref eq) (ref eq) (ref eq)) (result (ref eq))))
  (import "runtime" "dls_get"
    (func $dls_get (param (ref eq)) (result (ref eq))))
  (import "runtime" "dls_set" (func $dls_set (param (ref eq))))
  (import "runtime" "string_eq"
    (func $string_eq (param (ref eq) (ref eq)) (result (ref eq))))
  (import "runtime" "string_neq"
    (func $string_neq (param (ref eq) (ref eq)) (result (ref eq))))

  (global $unit (ref eq) (ref.i31 (i32.const 0)))
  (global $max_array_length i32 (i32.const 134217723))
  (global $max_floatarray_length i32 (i32.const 67108861))
  (global $max_string_length i32 (i32.const 536870891))

  (func $int (param $v (ref eq)) (result i32)
    (i31.get_s (ref.cast (ref i31) (local.get $v))))

  (func $string (param $v (ref eq)) (result (ref $String))
    (ref.cast (ref $String) (local.get $v)))

  (func $float (param $v (ref eq)) (result f64)
    (struct.get $Float 0 (ref.cast (ref $Float) (local.get $v))))

  (func $field (param $block (ref eq)) (param $i i32) (result (ref eq))
    (array.get $Gen_block (ref.cast (ref $Gen_block) (local.get $block))
      (i32.add (local.get $i) (i32.const 1))))

  (func $set_field (param $block (ref eq)) (param $i i32) (param $v (ref eq))
    (array.set $Gen_block (ref.cast (ref $Gen_block) (local.get $block))
      (i32.add (local.get $i) (i32.const 1)) (local.get $v)))

  (func $int_field (param $block (ref eq)) (param $i i32) (result i32)
    (return_call $int (call $field (local.get $block) (local.get $i))))

  (func $set_int_field (param $block (ref eq)) (param $i i32) (param $v i32)
    (call $set_field (local.get $block) (local.get $i)
      (ref.i31 (local.get $v))))

  ;; 1 for a block, which starts with its tag, and 0 for an array
  (func $first (param $v (ref eq)) (result i32)
    (i32.eqz (ref.test (ref $Array) (local.get $v))))

  (func $element (param $arr (ref eq)) (param $i i32) (result (ref eq))
    (array.get $Gen_block (ref.cast (ref $Gen_block) (local.get $arr))
      (i32.add (local.get $i) (call $first (local.get $arr)))))

  (func $set_element (param $arr (ref eq)) (param $i i32) (param $v (ref eq))
    (array.set $Gen_block (ref.cast (ref $Gen_block) (local.get $arr))
      (i32.add (local.get $i) (call $first (local.get $arr)))
      (local.get $v)))

  (func $size (param $v (ref eq)) (result i32)
    (if (ref.test (ref $FloatArray) (local.get $v))
      (then
        (return (array.len (ref.cast (ref $FloatArray) (local.get $v))))))
    (i32.sub
      (array.len (ref.cast (ref $Gen_block) (local.get $v)))
      (call $first (local.get $v))))

  (func $tag (param $v (ref eq)) (result i32)
    (if (ref.test (ref $Gen_block) (local.get $v))
      (then
        (if (ref.test (ref $Array) (local.get $v))
          (then (return (i32.const 0))))
        (return
          (call $int
            (array.get $Gen_block (ref.cast (ref $Gen_block) (local.get $v))
              (i32.const 0))))))
    (if (ref.test (ref $String) (local.get $v))
      (then (return (i32.const 252))))
    (if (ref.test (ref $Float) (local.get $v))
      (then (return (i32.const 253))))
    (if (ref.test (ref $FloatArray) (local.get $v))
      (then
        (return
          (select (i32.const 254) (i32.const 0)
            (call $size (local.get $v))))))
    (if (ref.test (ref $Env) (local.get $v))
      (then (return (i32.const 247))))
    (i32.const 255))

  ;; ===============
  ;; Host and memory
  ;; ===============

  (func $reserve (param $len i32)
    (local $missing i32)
    (local.set $missing
      (i32.sub (local.get $len) (i32.shl (memory.size) (i32.const 16))))
    (if (i32.gt_s (local.get $missing) (i32.const 0))
      (then
        (if
          (i32.lt_s
            (memory.grow
              (i32.shr_u (i32.add (local.get $missing) (i32.const 65535))
                (i32.const 16)))
            (i32.const 0))
          (then (unreachable))))))

  (func $to_memory (param $s (ref $String)) (param $pos i32) (param $len i32)
    (local $i i32)
    (call $reserve (local.get $len))
    (loop $next
      (if (i32.lt_s (local.get $i) (local.get $len))
        (then
          (i32.store8 (local.get $i)
            (array.get_u $String (local.get $s)
              (i32.add (local.get $pos) (local.get $i))))
          (local.set $i (i32.add (local.get $i) (i32.const 1)))
          (br $next)))))

  (func $string_to_memory (param $v (ref eq)) (result i32)
    (local $s (ref $String))
    (local.set $s (call $string (local.get $v)))
    (call $to_memory (local.get $s) (i32.const 0) (array.len (local.get $s)))
    (array.len (local.get $s)))

  (func $of_memory (param $len i32) (result (ref $String))
    (local $s (ref $String)) (local $i i32)
    (local.set $s (array.new_default $String (local.get $len)))
    (loop $next
      (if (i32.lt_s (local.get $i) (local.get $len))
        (then
          (array.set $String (local.get $s) (local.get $i)
            (i32.load8_u (local.get $i)))
          (local.set $i (i32.add (local.get $i) (i32.const 1)))
          (br $next))))
    (local.get $s))

  (func (export "prerr_string") (param $s (ref $String))
    (call $js_write (i32.const 2) (call $string_to_memory (local.get $s)))
    (call $js_flush (i32.const 2)))

  ;; =======================
  ;; Named values and errors
  ;; =======================

  (global $named_values (mut (ref null $Named)) (ref.null $Named))

  (func (export "caml_register_named_value")
    (param $name (ref eq)) (param $value (ref eq)) (result (ref eq))
    (global.set $named_values
      (struct.new $Named (call $string (local.get $name)) (local.get $value)
        (global.get $named_values)))
    (global.get $unit))

  (func (export "caml_named_value") (param $name (ref $String)) (result (ref eq))
    (local $named (ref null $Named))
    (local.set $named (global.get $named_values))
    (loop $next
      (if (ref.is_null (local.get $named)) (then (return (global.get $unit))))
      (if
        (call $int
          (call $string_eq (struct.get $Named $name (local.get $named))
            (local.get $name)))
        (then (return (struct.get $Named $value (local.get $named)))))
      (local.set $named (struct.get $Named $next (local.get $named)))
      (br $next))
    (unreachable))

  (data $no_file_system "file system not supported in Wasm")

  (func $no_file_system (result (ref eq))
    (return_call $caml_raise_sys_error
      (array.new_data $String $no_file_system (i32.const 0) (i32.const 33))))

  (data $no_marshal "Marshal not supported in Wasm")

  (func $no_marshal (result (ref eq))
    (return_call $caml_failwith
      (array.new_data $String $no_marshal (i32.const 0) (i32.const 29))))

  (data $no_bigarray "Bigarray not supported in Wasm")

  (func $no_bigarray (result (ref eq))
    (return_call $caml_failwith
      (array.new_data $String $no_bigarray (i32.const 0) (i32.const 30))))

  (data $unsupported "primitive not supported in Wasm")

  (func $unsupported (result (ref eq))
    (return_call $caml_failwith
      (array.new_data $String $unsupported (i32.const 0) (i32.const 31))))

  (func (export "caml_sys_close") (export "caml_sys_file_exists")
    (export "caml_sys_is_directory") (export "caml_sys_is_regular_file")
    (export "caml_sys_remove")
    (export "caml_sys_chdir") (export "caml_sys_rmdir")
    (export "caml_sys_getcwd") (export "caml_sys_read_directory")
    (export "caml_sys_system_command") (export "caml_ml_input_char")
    (export "caml_ml_input_int") (export "caml_ml_input_scan_line")
    (export "caml_ml_pos_in") (export "caml_ml_pos_in_64")
    (export "caml_ml_pos_out") (export "caml_ml_pos_out_64")
    (export "caml_ml_channel_size") (export "caml_ml_channel_size_64")
    (param (ref eq)) (result (ref eq))
    (return_call $no_file_system))

  (func (export "caml_sys_rename") (export "caml_sys_mkdir")
    (export "caml_md5_chan") (export "caml_ml_seek_in")
    (export "caml_ml_seek_in_64") (export "caml_ml_seek_out")
    (export "caml_ml_seek_out_64")
    (param (ref eq) (ref eq)) (result (ref eq))
    (return_call $no_file_system))

  (func (export "caml_sys_open")
    (param (ref eq) (ref eq) (ref eq)) (result (ref eq))
    (return_call $no_file_system))

  (func (export "caml_ml_input") (export "caml_ml_input_bigarray")
    (param (ref eq) (ref eq) (ref eq) (ref eq)) (result (ref eq))
    (return_call $no_file_system))

  (func (export "caml_input_value") (param (ref eq)) (result (ref eq))
    (return_call $no_marshal))

  (func (export "caml_output_value_to_bytes")
    (export "caml_output_value_to_string")
    (export "caml_input_value_from_bytes")
    (export "caml_marshal_data_size")
    (param (ref eq) (ref eq)) (result (ref eq))
    (return_call $no_marshal))

  (func (export "caml_output_value")
    (param (ref eq) (ref eq) (ref eq)) (result (ref eq))
    (return_call $no_marshal))

  (func (export "caml_output_value_to_buffer")
    (param (ref eq) (ref eq) (ref eq) (ref eq) (ref eq)) (result (ref eq))
    (return_call $no_marshal))

  (func (export "caml_ba_get_1")
    (export "caml_ba_get_2") (export "caml_ba_get_3")
    (export "caml_ba_set_1") (export "caml_ba_set_2")
    (export "caml_ba_set_3")
    (param (ref eq)) (result (ref eq))
    (return_call $no_bigarray))

  (func (export "caml_ba_get_generic")
    (export "caml_ba_change_layout") (export "caml_ba_slice")
    (export "caml_ba_reshape")
    (param (ref eq) (ref eq)) (result (ref eq))
    (return_call $no_bigarray))

  (func (export "caml_ba_set_generic") (export "caml_ba_sub")
    (param (ref eq) (ref eq) (ref eq)) (result (ref eq))
    (return_call $no_bigarray))

  (func (export "caml_obj_reachable_words") (export "caml_memprof_stop")
    (export "caml_convert_raw_backtrace_slot")
    (export "caml_raw_backtrace_next_slot") (export "caml_memprof_discard")
    (export "caml_gc_tweak_get")
    (export "caml_sys_convert_signal_number")
    (export "caml_sys_rev_convert_signal_number")
    (param (ref eq)) (result (ref eq))
    (return_call $unsupported))

  (func (export "caml_obj_raw_field") (export "caml_obj_truncate")
    (export "caml_obj_add_offset") (export "caml_raw_backtrace_slot")
    (export "caml_gc_tweak_set")
    (param (ref eq) (ref eq)) (result (ref eq))
    (return_call $unsupported))

  (func (export "caml_obj_set_raw_field") (export "caml_memprof_start")
    (param (ref eq) (ref eq) (ref eq)) (result (ref eq))
    (return_call $unsupported))

  ;; =======
  ;; Objects
  ;; =======

  (func (export "caml_obj_tag") (param $v (ref eq)) (result (ref eq))
    (if (ref.test (ref i31) (local.get $v))
      (then (return (ref.i31 (i32.const 1000)))))
    (ref.i31 (call $tag (local.get $v))))

  (func (export "caml_obj_set_tag") (param $v (ref eq)) (param $tag (ref eq))
    (result (ref eq))
    (if
      (i32.or (ref.test (ref $Array) (local.get $v))
        (i32.eqz (ref.test (ref $Gen_block) (local.get $v))))
      (then (return_call $unsupported)))
    (array.set $Gen_block (ref.cast (ref $Gen_block) (local.get $v))
      (i32.const 0) (local.get $tag))
    (global.get $unit))

  (func (export "caml_obj_make_forward") (param $block (ref eq))
    (param $v (ref eq)) (result (ref eq))
    (call $set_field (local.get $block) (i32.const 0) (local.get $v))
    (array.set $Gen_block (ref.cast (ref $Gen_block) (local.get $block))
      (i32.const 0) (ref.i31 (i32.const 250)))
    (global.get $unit))

  (func (export "caml_lazy_make_forward") (param $v (ref eq)) (result (ref eq))
    (array.new_fixed $Gen_block 2 (ref.i31 (i32.const 250)) (local.get $v)))

  (func $set_tag (param $block (ref eq)) (param $tag i32) (result (ref eq))
    (array.set $Gen_block (ref.cast (ref $Gen_block) (local.get $block))
      (i32.const 0) (ref.i31 (local.get $tag)))
    (global.get $unit))

  (func (export "caml_lazy_update_to_forcing") (param $v (ref eq))
    (result (ref eq))
    (if (ref.test (ref i31) (local.get $v))
      (then (return (ref.i31 (i32.const 1)))))
    (if (i32.ne (call $tag (local.get $v)) (i32.const 246))
      (then (return (ref.i31 (i32.const 1)))))
    (return_call $set_tag (local.get $v) (i32.const 244)))

  (func (export "caml_lazy_reset_to_lazy") (param $v (ref eq))
    (result (ref eq))
    (return_call $set_tag (local.get $v) (i32.const 246)))

  (func (export "caml_lazy_update_to_forward") (param $v (ref eq))
    (result (ref eq))
    (return_call $set_tag (local.get $v) (i32.const 250)))

  ;; Recursive values: allocated first, then filled

  (func (export "caml_alloc_dummy") (param $size (ref eq)) (result (ref eq))
    (return_call $make_block (ref.i31 (i32.const 0))
      (call $int (local.get $size))))

  (func (export "caml_alloc_dummy_lazy") (param (ref eq)) (result (ref eq))
    (return_call $make_block (ref.i31 (i32.const 0)) (i32.const 1)))

  (func (export "caml_alloc_dummy_array") (param $size (ref eq))
    (result (ref eq))
    (return_call $new_array (i32.const 0) (call $int (local.get $size))))

  (func (export "caml_alloc_dummy_float") (param $size (ref eq))
    (result (ref eq))
    (return_call $new_array (i32.const 1) (call $int (local.get $size))))

  (func $update_dummy (export "caml_update_dummy") (param $dummy (ref eq))
    (param $v (ref eq)) (result (ref eq))
    (local $b (ref $Gen_block))
    (if (ref.test (ref $FloatArray) (local.get $v))
      (then
        (call $blit (local.get $v) (i32.const 0)
          (local.get $dummy) (i32.const 0) (call $size (local.get $v))))
      (else
        (local.set $b (ref.cast (ref $Gen_block) (local.get $v)))
        (array.copy $Gen_block $Gen_block
          (ref.cast (ref $Gen_block) (local.get $dummy)) (i32.const 0)
          (local.get $b) (i32.const 0) (array.len (local.get $b)))))
    (global.get $unit))

  (func (export "caml_update_dummy_lazy") (param $dummy (ref eq))
    (param $v (ref eq)) (result (ref eq))
    (local $tag i32)
    (if (i32.eqz (ref.test (ref i31) (local.get $v)))
      (then
        (local.set $tag (call $tag (local.get $v)))
        (if
          (i32.or (i32.eq (local.get $tag) (i32.const 246))
            (i32.or (i32.eq (local.get $tag) (i32.const 244))
              (i32.eq (local.get $tag) (i32.const 250))))
          (then
            (return_call $update_dummy (local.get $dummy) (local.get $v))))))
    (call $set_field (local.get $dummy) (i32.const 0) (local.get $v))
    (return_call $set_tag (local.get $dummy) (i32.const 250)))

  (func $make_block (param $tag (ref eq)) (param $size i32)
    (result (ref $Gen_block))
    (local $b (ref $Gen_block))
    (local.set $b
      (array.new $Gen_block (ref.i31 (i32.const 0))
        (i32.add (local.get $size) (i32.const 1))))
    (array.set $Gen_block (local.get $b) (i32.const 0) (local.get $tag))
    (local.get $b))

  (data $new_block "Obj.new_block")

  (func (export "caml_obj_block") (param $tag (ref eq)) (param $size (ref eq))
    (result (ref eq))
    (if
      (i32.or
        (i32.gt_u (call $int (local.get $size)) (global.get $max_array_length))
        (i32.or
          (i32.eq (call $int (local.get $tag)) (i32.const 247))
          (i32.gt_s (call $int (local.get $tag)) (i32.const 251))))
      (then
        (return_call $caml_invalid_argument
          (array.new_data $String $new_block (i32.const 0) (i32.const 13)))))
    (return_call $make_block (local.get $tag) (call $int (local.get $size))))

  (func $caml_obj_with_tag (export "caml_obj_with_tag")
    (param $tag (ref eq)) (param $v (ref eq)) (result (ref eq))
    (local $b (ref $Gen_block)) (local $size i32)
    (if (i32.eqz (ref.test (ref $Gen_block) (local.get $v)))
      (then (return_call $unsupported)))
    (local.set $size (call $size (local.get $v)))
    (local.set $b (call $make_block (local.get $tag) (local.get $size)))
    (array.copy $Gen_block $Gen_block
      (local.get $b) (i32.const 1)
      (ref.cast (ref $Gen_block) (local.get $v))
      (call $first (local.get $v)) (local.get $size))
    (local.get $b))

  (func $caml_obj_dup (export "caml_obj_dup") (param $v (ref eq))
    (result (ref eq))
    (local $s (ref $String)) (local $r (ref $String))
    (if (ref.test (ref $String) (local.get $v))
      (then
        (local.set $s (call $string (local.get $v)))
        (local.set $r
          (array.new_default $String (array.len (local.get $s))))
        (array.copy $String $String
          (local.get $r) (i32.const 0)
          (local.get $s) (i32.const 0) (array.len (local.get $s)))
        (return (local.get $r))))
    (if
      (i32.or (ref.test (ref $Array) (local.get $v))
        (ref.test (ref $FloatArray) (local.get $v)))
      (then
        (return_call $array_sub (local.get $v) (i32.const 0)
          (call $size (local.get $v)))))
    (if (ref.test (ref $Float) (local.get $v))
      (then (return (struct.new $Float (call $float (local.get $v))))))
    (if (ref.test (ref $Int32) (local.get $v))
      (then
        (return
          (struct.new $Int32
            (struct.get $Int32 0 (ref.cast (ref $Int32) (local.get $v)))))))
    (if (ref.test (ref $Int64) (local.get $v))
      (then
        (return
          (struct.new $Int64
            (struct.get $Int64 0 (ref.cast (ref $Int64) (local.get $v)))))))
    (return_call $caml_obj_with_tag
      (ref.i31 (call $tag (local.get $v))) (local.get $v)))

  (global $oo_id (mut i32) (i32.const 0))

  (func $fresh_oo_id (export "caml_fresh_oo_id") (param $unit (ref eq))
    (result (ref eq))
    (global.set $oo_id (i32.add (global.get $oo_id) (i32.const 1)))
    (ref.i31 (i32.sub (global.get $oo_id) (i32.const 1))))

  (func (export "caml_set_oo_id") (param $obj (ref eq)) (result (ref eq))
    (call $set_field (local.get $obj) (i32.const 1)
      (call $fresh_oo_id (global.get $unit)))
    (local.get $obj))

  (func (export "caml_get_public_method") (param $obj (ref eq))
    (param $tag (ref eq)) (result (ref eq))
    (local $meths (ref eq)) (local $li i32) (local $hi i32) (local $mi i32)
    (local.set $meths (call $field (local.get $obj) (i32.const 0)))
    (local.set $li (i32.const 3))
    (local.set $hi
      (i32.add
        (i32.shl (call $int (call $element (local.get $meths) (i32.const 0)))
          (i32.const 1))
        (i32.const 1)))
    (loop $next
      (if (i32.lt_s (local.get $li) (local.get $hi))
        (then
          (local.set $mi
            (i32.or
              (i32.shr_u (i32.add (local.get $li) (local.get $hi))
                (i32.const 1))
              (i32.const 1)))
          (if
            (i32.lt_s (call $int (local.get $tag))
              (call $int (call $element (local.get $meths) (local.get $mi))))
            (then (local.set $hi (i32.sub (local.get $mi) (i32.const 2))))
            (else (local.set $li (local.get $mi))))
          (br $next))))
    (if
      (ref.eq (local.get $tag)
        (call $element (local.get $meths) (local.get $li)))
      (then
        (return_call $element (local.get $meths)
          (i32.sub (local.get $li) (i32.const 1)))))
    (global.get $unit))

  ;; =====================
  ;; Structural comparison
  ;; =====================

  (func $compare_strings (param $a (ref $String)) (param $b (ref $String))
    (result i32)
    (local $la i32) (local $lb i32) (local $len i32) (local $i i32)
    (local $ca i32) (local $cb i32)
    (local.set $la (array.len (local.get $a)))
    (local.set $lb (array.len (local.get $b)))
    (local.set $len
      (select (local.get $la) (local.get $lb)
        (i32.lt_s (local.get $la) (local.get $lb))))
    (loop $next
      (if (i32.lt_s (local.get $i) (local.get $len))
        (then
          (local.set $ca (array.get_u $String (local.get $a) (local.get $i)))
          (local.set $cb (array.get_u $String (local.get $b) (local.get $i)))
          (if (i32.ne (local.get $ca) (local.get $cb))
            (then
              (return
                (select (i32.const -1) (i32.const 1)
                  (i32.lt_u (local.get $ca) (local.get $cb))))))
          (local.set $i (i32.add (local.get $i) (i32.const 1)))
          (br $next))))
    (return_call $order (local.get $la) (local.get $lb)))

  (func $order (param $a i32) (param $b i32) (result i32)
    (i32.sub (i32.gt_s (local.get $a) (local.get $b))
      (i32.lt_s (local.get $a) (local.get $b))))

  (global $unordered i32 (i32.const 0x80000000))

  (func $compare_floats (param $a f64) (param $b f64) (param $total i32)
    (result i32)
    (if (f64.lt (local.get $a) (local.get $b)) (then (return (i32.const -1))))
    (if (f64.gt (local.get $a) (local.get $b)) (then (return (i32.const 1))))
    (if (f64.eq (local.get $a) (local.get $b)) (then (return (i32.const 0))))
    (if (i32.eqz (local.get $total)) (then (return (global.get $unordered))))
    (i32.sub (f64.eq (local.get $a) (local.get $a))
      (f64.eq (local.get $b) (local.get $b))))

  (func $compare_float_arrays (param $a (ref $FloatArray))
    (param $b (ref $FloatArray)) (param $total i32) (result i32)
    (local $i i32) (local $res i32)
    (local.set $res
      (call $order (array.len (local.get $a)) (array.len (local.get $b))))
    (loop $next
      (if (local.get $res) (then (return (local.get $res))))
      (if (i32.lt_s (local.get $i) (array.len (local.get $a)))
        (then
          (local.set $res
            (call $compare_floats
              (array.get $FloatArray (local.get $a) (local.get $i))
              (array.get $FloatArray (local.get $b) (local.get $i))
              (local.get $total)))
          (local.set $i (i32.add (local.get $i) (i32.const 1)))
          (br $next))))
    (i32.const 0))

  (func $compare_int64 (param $a i64) (param $b i64) (result i32)
    (i32.sub (i64.gt_s (local.get $a) (local.get $b))
      (i64.lt_s (local.get $a) (local.get $b))))

  (func $compare_int64s (param $a (ref $Int64s)) (param $b (ref $Int64s))
    (result i32)
    (local $i i32) (local $res i32)
    (local.set $res
      (call $order (array.len (local.get $a)) (array.len (local.get $b))))
    (loop $next
      (if
        (i32.and (i32.eqz (local.get $res))
          (i32.lt_u (local.get $i) (array.len (local.get $a))))
        (then
          (local.set $res
            (call $compare_int64
              (array.get $Int64s (local.get $a) (local.get $i))
              (array.get $Int64s (local.get $b) (local.get $i))))
          (local.set $i (i32.add (local.get $i) (i32.const 1)))
          (br $next))))
    (local.get $res))

  (func $abstract_value (result i32)
    (drop
      (call $caml_invalid_argument
        (array.new_data $String $abstract_value
          (i32.const 0) (i32.const 23))))
    (i32.const 0))

  (func $compare_custom (param $a (ref eq)) (param $b (ref eq)) (result i32)
    (if (ref.test (ref $Int32) (local.get $a))
      (then
        (if (i32.eqz (ref.test (ref $Int32) (local.get $b)))
          (then (return (i32.const -1))))
        (return_call $order
          (struct.get $Int32 0 (ref.cast (ref $Int32) (local.get $a)))
          (struct.get $Int32 0 (ref.cast (ref $Int32) (local.get $b))))))
    (if (ref.test (ref $Int32) (local.get $b)) (then (return (i32.const 1))))
    (if
      (i32.and (ref.test (ref $Int64) (local.get $a))
        (ref.test (ref $Int64) (local.get $b)))
      (then
        (return_call $compare_int64
          (struct.get $Int64 0 (ref.cast (ref $Int64) (local.get $a)))
          (struct.get $Int64 0 (ref.cast (ref $Int64) (local.get $b))))))
    (if
      (i32.and (ref.test (ref $Int64s) (local.get $a))
        (ref.test (ref $Int64s) (local.get $b)))
      (then
        (return_call $compare_int64s
          (ref.cast (ref $Int64s) (local.get $a))
          (ref.cast (ref $Int64s) (local.get $b)))))
    (if
      (i32.and (ref.test (ref $Sync) (local.get $a))
        (ref.test (ref $Sync) (local.get $b)))
      (then
        (return_call $order
          (struct.get $Sync $id (ref.cast (ref $Sync) (local.get $a)))
          (struct.get $Sync $id (ref.cast (ref $Sync) (local.get $b))))))
    (return_call $abstract_value))

  (data $functional_value "compare: functional value")
  (data $abstract_value "compare: abstract value")
  (data $continuation_value "compare: continuation value")

  ;; $total selects compare; otherwise nan makes the result $unordered
  (func $compare_val (param $a (ref eq)) (param $b (ref eq)) (param $total i32)
    (result i32)
    (local $pending (ref null $Pending))
    (local $ba (ref $Gen_block)) (local $bb (ref $Gen_block))
    (local $ia i32) (local $ib i32) (local $count i32)
    (local $ta i32) (local $tb i32) (local $res i32)
    (loop $compare
      (block $equal
        (if (ref.eq (local.get $a) (local.get $b))
          (then
            (br_if $equal
              (i32.or (local.get $total)
                (ref.test (ref i31) (local.get $a))))))
        (if (ref.test (ref i31) (local.get $a))
          (then
            (if (ref.test (ref i31) (local.get $b))
              (then
                (return_call $order (call $int (local.get $a))
                  (call $int (local.get $b)))))
            (if (i32.eq (call $tag (local.get $b)) (i32.const 250))
              (then
                (local.set $b (call $field (local.get $b) (i32.const 0)))
                (br $compare)))
            (return (i32.const -1))))
        (if (ref.test (ref i31) (local.get $b))
          (then
            (if (i32.eq (call $tag (local.get $a)) (i32.const 250))
              (then
                (local.set $a (call $field (local.get $a) (i32.const 0)))
                (br $compare)))
            (return (i32.const 1))))
        (local.set $ta (call $tag (local.get $a)))
        (local.set $tb (call $tag (local.get $b)))
        (if (i32.eq (local.get $ta) (i32.const 250))
          (then
            (local.set $a (call $field (local.get $a) (i32.const 0)))
            (br $compare)))
        (if (i32.eq (local.get $tb) (i32.const 250))
          (then
            (local.set $b (call $field (local.get $b) (i32.const 0)))
            (br $compare)))
        (if (i32.ne (local.get $ta) (local.get $tb))
          (then (return_call $order (local.get $ta) (local.get $tb))))
        (if (i32.eq (local.get $ta) (i32.const 252))
          (then
            (local.set $res
              (call $compare_strings (call $string (local.get $a))
                (call $string (local.get $b))))
            (br_if $equal (i32.eqz (local.get $res)))
            (return (local.get $res))))
        (if (i32.eq (local.get $ta) (i32.const 253))
          (then
            (local.set $res
              (call $compare_floats (call $float (local.get $a))
                (call $float (local.get $b)) (local.get $total)))
            (br_if $equal (i32.eqz (local.get $res)))
            (return (local.get $res))))
        (if (i32.eq (local.get $ta) (i32.const 254))
          (then
            (local.set $res
              (call $compare_float_arrays
                (ref.cast (ref $FloatArray) (local.get $a))
                (ref.cast (ref $FloatArray) (local.get $b))
                (local.get $total)))
            (br_if $equal (i32.eqz (local.get $res)))
            (return (local.get $res))))
        (if (i32.eq (local.get $ta) (i32.const 255))
          (then
            (local.set $res
              (call $compare_custom (local.get $a) (local.get $b)))
            (br_if $equal (i32.eqz (local.get $res)))
            (return (local.get $res))))
        (if (i32.eq (local.get $ta) (i32.const 247))
          (then
            (drop
              (call $caml_invalid_argument
                (array.new_data $String $functional_value
                  (i32.const 0) (i32.const 25))))
            (return (i32.const 0))))
        (if (i32.eq (local.get $ta) (i32.const 251))
          (then
            (return_call $abstract_value)))
        (if (i32.eq (local.get $ta) (i32.const 245))
          (then
            (drop
              (call $caml_invalid_argument
                (array.new_data $String $continuation_value
                  (i32.const 0) (i32.const 27))))
            (return (i32.const 0))))
        (if (i32.eq (local.get $ta) (i32.const 248))
          (then
            (local.set $res
              (call $order (call $int_field (local.get $a) (i32.const 1))
                (call $int_field (local.get $b) (i32.const 1))))
            (br_if $equal (i32.eqz (local.get $res)))
            (return (local.get $res))))
        (local.set $count (call $size (local.get $a)))
        (local.set $res
          (call $order (local.get $count) (call $size (local.get $b))))
        (if (local.get $res) (then (return (local.get $res))))
        (br_if $equal (i32.eqz (local.get $count)))
        (local.set $ba (ref.cast (ref $Gen_block) (local.get $a)))
        (local.set $bb (ref.cast (ref $Gen_block) (local.get $b)))
        (local.set $ia (call $first (local.get $a)))
        (local.set $ib (call $first (local.get $b)))
        (loop $next_field
          (local.set $a (array.get $Gen_block (local.get $ba) (local.get $ia)))
          (local.set $b (array.get $Gen_block (local.get $bb) (local.get $ib)))
          (local.set $ia (i32.add (local.get $ia) (i32.const 1)))
          (local.set $ib (i32.add (local.get $ib) (i32.const 1)))
          (local.set $count (i32.sub (local.get $count) (i32.const 1)))
          (if (local.get $count)
            (then
              (br_if $next_field
                (i32.and (ref.eq (local.get $a) (local.get $b))
                  (ref.test (ref i31) (local.get $a))))
              (local.set $pending
                (struct.new $Pending
                  (local.get $ba) (local.get $ia)
                  (local.get $bb) (local.get $ib)
                  (local.get $count) (local.get $pending))))))
        (br $compare))
      (if (ref.is_null (local.get $pending)) (then (return (i32.const 0))))
      (local.set $ia (struct.get $Pending $ia (local.get $pending)))
      (local.set $ib (struct.get $Pending $ib (local.get $pending)))
      (local.set $count (struct.get $Pending $count (local.get $pending)))
      (local.set $a
        (array.get $Gen_block (struct.get $Pending $a (local.get $pending))
          (local.get $ia)))
      (local.set $b
        (array.get $Gen_block (struct.get $Pending $b (local.get $pending))
          (local.get $ib)))
      (if (i32.eq (local.get $count) (i32.const 1))
        (then
          (local.set $pending
            (struct.get $Pending $next (local.get $pending))))
        (else
          (struct.set $Pending $ia (local.get $pending)
            (i32.add (local.get $ia) (i32.const 1)))
          (struct.set $Pending $ib (local.get $pending)
            (i32.add (local.get $ib) (i32.const 1)))
          (struct.set $Pending $count (local.get $pending)
            (i32.sub (local.get $count) (i32.const 1)))))
      (br $compare))
    (unreachable))

  (func (export "caml_compare") (param $a (ref eq)) (param $b (ref eq))
    (result (ref eq))
    (ref.i31
      (call $compare_val (local.get $a) (local.get $b) (i32.const 1))))

  (func (export "caml_equal") (param $a (ref eq)) (param $b (ref eq))
    (result (ref eq))
    (ref.i31
      (i32.eqz
        (call $compare_val (local.get $a) (local.get $b) (i32.const 0)))))

  (func (export "caml_notequal") (param $a (ref eq)) (param $b (ref eq))
    (result (ref eq))
    (ref.i31
      (i32.ne
        (call $compare_val (local.get $a) (local.get $b) (i32.const 0))
        (i32.const 0))))

  (func (export "caml_lessthan") (param $a (ref eq)) (param $b (ref eq))
    (result (ref eq))
    (ref.i31
      (i32.eq
        (call $compare_val (local.get $a) (local.get $b) (i32.const 0))
        (i32.const -1))))

  (func (export "caml_lessequal") (param $a (ref eq)) (param $b (ref eq))
    (result (ref eq))
    (ref.i31
      (i32.le_u
        (i32.add
          (call $compare_val (local.get $a) (local.get $b) (i32.const 0))
          (i32.const 1))
        (i32.const 1))))

  (func (export "caml_greaterthan") (param $a (ref eq)) (param $b (ref eq))
    (result (ref eq))
    (ref.i31
      (i32.gt_s
        (call $compare_val (local.get $a) (local.get $b) (i32.const 0))
        (i32.const 0))))

  (func (export "caml_greaterequal") (param $a (ref eq)) (param $b (ref eq))
    (result (ref eq))
    (ref.i31
      (i32.ge_s
        (call $compare_val (local.get $a) (local.get $b) (i32.const 0))
        (i32.const 0))))

  (func $string_compare (param $a (ref eq)) (param $b (ref eq)) (result i32)
    (return_call $compare_strings (call $string (local.get $a))
      (call $string (local.get $b))))

  (export "caml_string_equal" (func $string_eq))
  (export "caml_bytes_equal" (func $string_eq))
  (export "caml_string_notequal" (func $string_neq))
  (export "caml_bytes_notequal" (func $string_neq))

  (func (export "caml_string_compare") (export "caml_bytes_compare")
    (param $a (ref eq)) (param $b (ref eq)) (result (ref eq))
    (ref.i31 (call $string_compare (local.get $a) (local.get $b))))

  (func (export "caml_string_lessthan") (export "caml_bytes_lessthan")
    (param $a (ref eq)) (param $b (ref eq)) (result (ref eq))
    (ref.i31
      (i32.lt_s (call $string_compare (local.get $a) (local.get $b))
        (i32.const 0))))

  (func (export "caml_string_lessequal") (export "caml_bytes_lessequal")
    (param $a (ref eq)) (param $b (ref eq)) (result (ref eq))
    (ref.i31
      (i32.le_s (call $string_compare (local.get $a) (local.get $b))
        (i32.const 0))))

  (func (export "caml_string_greaterthan") (export "caml_bytes_greaterthan")
    (param $a (ref eq)) (param $b (ref eq)) (result (ref eq))
    (ref.i31
      (i32.gt_s (call $string_compare (local.get $a) (local.get $b))
        (i32.const 0))))

  (func (export "caml_string_greaterequal") (export "caml_bytes_greaterequal")
    (param $a (ref eq)) (param $b (ref eq)) (result (ref eq))
    (ref.i31
      (i32.ge_s (call $string_compare (local.get $a) (local.get $b))
        (i32.const 0))))

  ;; =======
  ;; Hashing
  ;; =======

  (func $mix (param $h i32) (param $d i32) (result i32)
    (i32.add
      (i32.mul
        (i32.rotl
          (i32.xor (local.get $h)
            (i32.mul
              (i32.rotl (i32.mul (local.get $d) (i32.const 0xcc9e2d51))
                (i32.const 15))
              (i32.const 0x1b873593)))
          (i32.const 13))
        (i32.const 5))
      (i32.const 0xe6546b64)))

  (func $mix_float (param $h i32) (param $d f64) (result i32)
    (local $bits i64)
    (if (f64.ne (local.get $d) (local.get $d))
      (then (local.set $bits (i64.const 0x7ff0000000000001)))
      (else
        (if (f64.ne (local.get $d) (f64.const 0))
          (then (local.set $bits (i64.reinterpret_f64 (local.get $d)))))))
    (return_call $mix
      (call $mix (local.get $h) (i32.wrap_i64 (local.get $bits)))
      (i32.wrap_i64 (i64.shr_u (local.get $bits) (i64.const 32)))))

  (func $mix_string (param $h i32) (param $s (ref $String)) (result i32)
    (local $i i32) (local $len i32) (local $w i32)
    (local.set $len (array.len (local.get $s)))
    (loop $next
      (if (i32.lt_s (local.get $i) (local.get $len))
        (then
          (local.set $w
            (i32.or (local.get $w)
              (i32.shl (array.get_u $String (local.get $s) (local.get $i))
                (i32.shl (i32.and (local.get $i) (i32.const 3))
                  (i32.const 3)))))
          (local.set $i (i32.add (local.get $i) (i32.const 1)))
          (if
            (i32.or (i32.eqz (i32.and (local.get $i) (i32.const 3)))
              (i32.eq (local.get $i) (local.get $len)))
            (then
              (local.set $h (call $mix (local.get $h) (local.get $w)))
              (local.set $w (i32.const 0))))
          (br $next))))
    (i32.xor (local.get $h) (local.get $len)))

  (func $final_mix (param $h i32) (result (ref eq))
    (local.set $h
      (i32.mul
        (i32.xor (local.get $h) (i32.shr_u (local.get $h) (i32.const 16)))
        (i32.const 0x85ebca6b)))
    (local.set $h
      (i32.mul
        (i32.xor (local.get $h) (i32.shr_u (local.get $h) (i32.const 13)))
        (i32.const 0xc2b2ae35)))
    (ref.i31
      (i32.and
        (i32.xor (local.get $h) (i32.shr_u (local.get $h) (i32.const 16)))
        (i32.const 0x3fffffff))))

  (func (export "caml_string_hash") (param $seed (ref eq)) (param $s (ref eq))
    (result (ref eq))
    (return_call $final_mix
      (call $mix_string (call $int (local.get $seed))
        (call $string (local.get $s)))))

  (func $hash_int64s (param $a (ref $Int64s)) (result i32)
    (local $h i32) (local $i i32) (local $bits i64)
    (loop $next
      (if
        (i32.and (i32.lt_u (local.get $i) (array.len (local.get $a)))
          (i32.lt_u (local.get $i) (i32.const 32)))
        (then
          (local.set $bits (array.get $Int64s (local.get $a) (local.get $i)))
          (local.set $h
            (call $mix
              (call $mix (local.get $h) (i32.wrap_i64 (local.get $bits)))
              (i32.wrap_i64 (i64.shr_u (local.get $bits) (i64.const 32)))))
          (local.set $i (i32.add (local.get $i) (i32.const 1)))
          (br $next))))
    (local.get $h))

  (func $custom_hash (param $v (ref eq)) (result i32)
    (local $bits i64)
    (if (ref.test (ref $Int64s) (local.get $v))
      (then
        (return_call $hash_int64s (ref.cast (ref $Int64s) (local.get $v)))))
    (if (ref.test (ref $Sync) (local.get $v))
      (then
        (return (struct.get $Sync $id (ref.cast (ref $Sync) (local.get $v))))))
    (if (ref.test (ref $Blake2) (local.get $v))
      (then (return (i32.const 0))))
    (if (ref.test (ref $Int32) (local.get $v))
      (then
        (return (struct.get $Int32 0 (ref.cast (ref $Int32) (local.get $v))))))
    (local.set $bits
      (struct.get $Int64 0 (ref.cast (ref $Int64) (local.get $v))))
    (i32.xor (i32.wrap_i64 (local.get $bits))
      (i32.wrap_i64 (i64.shr_u (local.get $bits) (i64.const 32)))))

  (func (export "caml_hash") (param $count (ref eq)) (param $limit (ref eq))
    (param $seed (ref eq)) (param $v (ref eq)) (result (ref eq))
    (local $queue (ref null $Array)) (local $rd i32) (local $wr i32)
    (local $size i32) (local $num i32) (local $h i32) (local $tag i32)
    (local $i i32) (local $len i32) (local $forwards i32)
    (local $floats (ref $FloatArray))
    (local.set $size (call $int (local.get $limit)))
    (if (i32.gt_u (local.get $size) (i32.const 256))
      (then (local.set $size (i32.const 256))))
    (local.set $num (call $int (local.get $count)))
    (local.set $h (call $int (local.get $seed)))
    (block $done
      (br_if $done (i32.le_s (local.get $num) (i32.const 0)))
      (loop $next
        (block $hashed
          (local.set $forwards (i32.const 1000))
          (loop $forward
            (if (ref.test (ref i31) (local.get $v))
              (then
                (local.set $h
                  (call $mix (local.get $h)
                    (i32.or
                      (i32.shl (call $int (local.get $v)) (i32.const 1))
                      (i32.const 1))))
                (local.set $num (i32.sub (local.get $num) (i32.const 1)))
                (br $hashed)))
            (local.set $tag (call $tag (local.get $v)))
            (if (i32.eq (local.get $tag) (i32.const 250))
              (then
                (br_if $hashed (i32.eqz (local.get $forwards)))
                (local.set $forwards
                  (i32.sub (local.get $forwards) (i32.const 1)))
                (local.set $v (call $field (local.get $v) (i32.const 0)))
                (br $forward))))
          (br_if $hashed (i32.eq (local.get $tag) (i32.const 251)))
          (if (i32.eq (local.get $tag) (i32.const 254))
            (then
              (local.set $floats (ref.cast (ref $FloatArray) (local.get $v)))
              (local.set $i (i32.const 0))
              (loop $next_float
                (local.set $h
                  (call $mix_float (local.get $h)
                    (array.get $FloatArray (local.get $floats)
                      (local.get $i))))
                (local.set $i (i32.add (local.get $i) (i32.const 1)))
                (local.set $num (i32.sub (local.get $num) (i32.const 1)))
                (br_if $next_float
                  (i32.and
                    (i32.gt_s (local.get $num) (i32.const 0))
                    (i32.lt_s (local.get $i)
                      (array.len (local.get $floats))))))
              (br $hashed)))
          (br_if $hashed (i32.eq (local.get $tag) (i32.const 245)))
          (if (i32.ge_s (local.get $tag) (i32.const 247))
            (then
              (local.set $num (i32.sub (local.get $num) (i32.const 1)))
              (if (i32.eq (local.get $tag) (i32.const 252))
                (then
                  (local.set $h
                    (call $mix_string (local.get $h)
                      (call $string (local.get $v))))
                  (br $hashed)))
              (if (i32.eq (local.get $tag) (i32.const 253))
                (then
                  (local.set $h
                    (call $mix_float (local.get $h)
                      (call $float (local.get $v))))
                  (br $hashed)))
              (if (i32.eq (local.get $tag) (i32.const 248))
                (then
                  (local.set $h
                    (call $mix (local.get $h)
                      (call $int_field (local.get $v) (i32.const 1))))
                  (br $hashed)))
              (if (i32.eq (local.get $tag) (i32.const 255))
                (then
                  (local.set $h
                    (call $mix (local.get $h)
                      (call $custom_hash (local.get $v))))
                  (br $hashed)))
              (local.set $h (call $mix (local.get $h) (local.get $tag)))
              (br $hashed)))
          (local.set $len (call $size (local.get $v)))
          (local.set $h
            (call $mix (local.get $h)
              (i32.or (i32.shl (local.get $len) (i32.const 10))
                (local.get $tag))))
          (if (ref.is_null (local.get $queue))
            (then
              (local.set $queue
                (array.new $Array (global.get $unit) (local.get $size)))
              (local.set $rd (i32.const 1))
              (local.set $wr (i32.const 1))))
          (local.set $i (i32.const 0))
          (loop $next_field
            (if
              (i32.and
                (i32.lt_s (local.get $i) (local.get $len))
                (i32.lt_s (local.get $wr) (local.get $size)))
              (then
                (array.set $Array (local.get $queue) (local.get $wr)
                  (call $element (local.get $v) (local.get $i)))
                (local.set $i (i32.add (local.get $i) (i32.const 1)))
                (local.set $wr (i32.add (local.get $wr) (i32.const 1)))
                (br $next_field)))))
        (br_if $done (i32.ge_s (local.get $rd) (local.get $wr)))
        (br_if $done (i32.le_s (local.get $num) (i32.const 0)))
        (local.set $v (array.get $Array (local.get $queue) (local.get $rd)))
        (local.set $rd (i32.add (local.get $rd) (i32.const 1)))
        (br $next)))
    (return_call $final_mix (local.get $h)))

  (func (export "caml_md5_string") (export "caml_md5_bytes")
    (param $s (ref eq)) (param $pos (ref eq))
    (param $len (ref eq)) (result (ref eq))
    (call $to_memory (call $string (local.get $s)) (call $int (local.get $pos))
      (call $int (local.get $len)))
    (return_call $of_memory (call $js_md5 (call $int (local.get $len)))))

  ;; =======
  ;; BLAKE2b
  ;; =======

  (global $blake2_iv (ref $Int64s)
    (array.new_fixed $Int64s 8
      (i64.const 0x6a09e667f3bcc908)
      (i64.const 0xbb67ae8584caa73b)
      (i64.const 0x3c6ef372fe94f82b)
      (i64.const 0xa54ff53a5f1d36f1)
      (i64.const 0x510e527fade682d1)
      (i64.const 0x9b05688c2b3e6c1f)
      (i64.const 0x1f83d9abfb41bd6b)
      (i64.const 0x5be0cd19137e2179)))

  (data $blake2_sigma
    "\00\01\02\03\04\05\06\07\08\09\0a\0b\0c\0d\0e\0f"
    "\0e\0a\04\08\09\0f\0d\06\01\0c\00\02\0b\07\05\03"
    "\0b\08\0c\00\05\02\0f\0d\0a\0e\03\06\07\01\09\04"
    "\07\09\03\01\0d\0c\0b\0e\02\06\05\0a\04\00\0f\08"
    "\09\00\05\07\02\04\0a\0f\0e\01\0b\0c\06\08\03\0d"
    "\02\0c\06\0a\00\0b\08\03\04\0d\07\05\0f\0e\01\09"
    "\0c\05\01\0f\0e\0d\04\0a\00\07\06\03\09\02\08\0b"
    "\0d\0b\07\0e\0c\01\03\09\05\00\0f\04\08\06\02\0a"
    "\06\0f\0e\09\0b\03\00\08\0c\02\0d\07\01\04\0a\05"
    "\0a\02\08\04\07\06\01\05\0f\0b\09\0e\03\0c\0d\00")

  (func $blake2_mix (param $v (ref $Int64s)) (param $a i32) (param $b i32)
    (param $c i32) (param $d i32) (param $x i64) (param $y i64)
    (array.set $Int64s (local.get $v) (local.get $a)
      (i64.add (i64.add (array.get $Int64s (local.get $v) (local.get $a))
        (array.get $Int64s (local.get $v) (local.get $b))) (local.get $x)))
    (array.set $Int64s (local.get $v) (local.get $d)
      (i64.rotr (i64.xor (array.get $Int64s (local.get $v) (local.get $d))
        (array.get $Int64s (local.get $v) (local.get $a))) (i64.const 32)))
    (array.set $Int64s (local.get $v) (local.get $c)
      (i64.add (array.get $Int64s (local.get $v) (local.get $c))
        (array.get $Int64s (local.get $v) (local.get $d))))
    (array.set $Int64s (local.get $v) (local.get $b)
      (i64.rotr (i64.xor (array.get $Int64s (local.get $v) (local.get $b))
        (array.get $Int64s (local.get $v) (local.get $c))) (i64.const 24)))
    (array.set $Int64s (local.get $v) (local.get $a)
      (i64.add (i64.add (array.get $Int64s (local.get $v) (local.get $a))
        (array.get $Int64s (local.get $v) (local.get $b))) (local.get $y)))
    (array.set $Int64s (local.get $v) (local.get $d)
      (i64.rotr (i64.xor (array.get $Int64s (local.get $v) (local.get $d))
        (array.get $Int64s (local.get $v) (local.get $a))) (i64.const 16)))
    (array.set $Int64s (local.get $v) (local.get $c)
      (i64.add (array.get $Int64s (local.get $v) (local.get $c))
        (array.get $Int64s (local.get $v) (local.get $d))))
    (array.set $Int64s (local.get $v) (local.get $b)
      (i64.rotr (i64.xor (array.get $Int64s (local.get $v) (local.get $b))
        (array.get $Int64s (local.get $v) (local.get $c))) (i64.const 63))))

  (func $blake2_compress (param $ctx (ref $Blake2)) (param $last i32)
    (local $v (ref $Int64s)) (local $h (ref $Int64s)) (local $m (ref $Int64s))
    (local $sigma (ref $String)) (local $i i32) (local $j i32) (local $k i32)
    (local.set $h (struct.get $Blake2 $h (local.get $ctx)))
    (struct.set $Blake2 $length (local.get $ctx)
      (i64.add (struct.get $Blake2 $length (local.get $ctx))
        (i64.extend_i32_u (struct.get $Blake2 $used (local.get $ctx)))))
    (local.set $v (array.new_default $Int64s (i32.const 16)))
    (array.copy $Int64s $Int64s (local.get $v) (i32.const 0)
      (local.get $h) (i32.const 0) (i32.const 8))
    (array.copy $Int64s $Int64s (local.get $v) (i32.const 8)
      (global.get $blake2_iv) (i32.const 0) (i32.const 8))
    (array.set $Int64s (local.get $v) (i32.const 12)
      (i64.xor (array.get $Int64s (local.get $v) (i32.const 12))
        (struct.get $Blake2 $length (local.get $ctx))))
    (if (local.get $last)
      (then
        (array.set $Int64s (local.get $v) (i32.const 14)
          (i64.xor (array.get $Int64s (local.get $v) (i32.const 14))
            (i64.const -1)))))
    (local.set $m (array.new_default $Int64s (i32.const 16)))
    (loop $next_byte
      (local.set $k (i32.shr_u (local.get $i) (i32.const 3)))
      (array.set $Int64s (local.get $m) (local.get $k)
        (i64.or (array.get $Int64s (local.get $m) (local.get $k))
          (i64.shl
            (i64.extend_i32_u
              (array.get_u $String (struct.get $Blake2 $buffer (local.get $ctx))
                (local.get $i)))
            (i64.extend_i32_u
              (i32.shl (i32.and (local.get $i) (i32.const 7)) (i32.const 3))))))
      (local.set $i (i32.add (local.get $i) (i32.const 1)))
      (br_if $next_byte (i32.lt_u (local.get $i) (i32.const 128))))
    (local.set $sigma
      (array.new_data $String $blake2_sigma (i32.const 0) (i32.const 160)))
    (local.set $i (i32.const 0))
    (loop $next_mix
      ;; $j: which of the 8 mixes of the round; $k: 1 for the diagonal ones
      (local.set $j (i32.and (local.get $i) (i32.const 7)))
      (local.set $k (i32.shr_u (local.get $j) (i32.const 2)))
      (call $blake2_mix (local.get $v)
        (i32.and (local.get $j) (i32.const 3))
        (i32.add (i32.const 4)
          (i32.and (i32.add (local.get $j) (local.get $k)) (i32.const 3)))
        (i32.add (i32.const 8)
          (i32.and
            (i32.add (local.get $j) (i32.mul (local.get $k) (i32.const 2)))
            (i32.const 3)))
        (i32.add (i32.const 12)
          (i32.and
            (i32.add (local.get $j) (i32.mul (local.get $k) (i32.const 3)))
            (i32.const 3)))
        (array.get $Int64s (local.get $m)
          (array.get_u $String (local.get $sigma)
            (i32.rem_u (i32.shl (local.get $i) (i32.const 1)) (i32.const 160))))
        (array.get $Int64s (local.get $m)
          (array.get_u $String (local.get $sigma)
            (i32.add (i32.const 1)
              (i32.rem_u (i32.shl (local.get $i) (i32.const 1))
                (i32.const 160))))))
      (local.set $i (i32.add (local.get $i) (i32.const 1)))
      (br_if $next_mix (i32.lt_u (local.get $i) (i32.const 96))))
    (local.set $i (i32.const 0))
    (loop $next_word
      (array.set $Int64s (local.get $h) (local.get $i)
        (i64.xor (array.get $Int64s (local.get $h) (local.get $i))
          (i64.xor (array.get $Int64s (local.get $v) (local.get $i))
            (array.get $Int64s (local.get $v)
              (i32.add (local.get $i) (i32.const 8))))))
      (local.set $i (i32.add (local.get $i) (i32.const 1)))
      (br_if $next_word (i32.lt_u (local.get $i) (i32.const 8))))
    (struct.set $Blake2 $used (local.get $ctx) (i32.const 0)))

  (func $blake2_create (export "caml_blake2_create") (param $size (ref eq))
    (param $key (ref eq)) (result (ref eq))
    (local $h (ref $Int64s)) (local $buffer (ref $String)) (local $len i32)
    (local.set $len (array.len (call $string (local.get $key))))
    (if (i32.gt_u (local.get $len) (i32.const 64))
      (then (local.set $len (i32.const 64))))
    (local.set $h (array.new_default $Int64s (i32.const 8)))
    (array.copy $Int64s $Int64s (local.get $h) (i32.const 0)
      (global.get $blake2_iv) (i32.const 0) (i32.const 8))
    (array.set $Int64s (local.get $h) (i32.const 0)
      (i64.xor (array.get $Int64s (local.get $h) (i32.const 0))
        (i64.extend_i32_u
          (i32.or (i32.const 0x01010000)
            (i32.or
              (i32.shl (array.len (call $string (local.get $key)))
                (i32.const 8))
              (call $int (local.get $size)))))))
    (local.set $buffer (array.new_default $String (i32.const 128)))
    (array.copy $String $String (local.get $buffer) (i32.const 0)
      (call $string (local.get $key)) (i32.const 0) (local.get $len))
    (struct.new $Blake2 (local.get $h) (i64.const 0) (local.get $buffer)
      (select (i32.const 128) (i32.const 0) (local.get $len))))

  (func $blake2_update (export "caml_blake2_update") (param $ctx (ref eq))
    (param $src (ref eq)) (param $pos (ref eq)) (param $len (ref eq))
    (result (ref eq))
    (local $c (ref $Blake2)) (local $i i32) (local $left i32) (local $n i32)
    (local.set $c (ref.cast (ref $Blake2) (local.get $ctx)))
    (local.set $i (call $int (local.get $pos)))
    (local.set $left (call $int (local.get $len)))
    (loop $next
      (if (local.get $left)
        (then
          (if (i32.eq (struct.get $Blake2 $used (local.get $c)) (i32.const 128))
            (then (call $blake2_compress (local.get $c) (i32.const 0))))
          (local.set $n
            (i32.sub (i32.const 128) (struct.get $Blake2 $used (local.get $c))))
          (if (i32.lt_u (local.get $left) (local.get $n))
            (then (local.set $n (local.get $left))))
          (array.copy $String $String
            (struct.get $Blake2 $buffer (local.get $c))
            (struct.get $Blake2 $used (local.get $c))
            (call $string (local.get $src)) (local.get $i) (local.get $n))
          (struct.set $Blake2 $used (local.get $c)
            (i32.add (struct.get $Blake2 $used (local.get $c)) (local.get $n)))
          (local.set $i (i32.add (local.get $i) (local.get $n)))
          (local.set $left (i32.sub (local.get $left) (local.get $n)))
          (br $next))))
    (global.get $unit))

  (func $blake2_final (export "caml_blake2_final") (param $ctx (ref eq))
    (param $size (ref eq)) (result (ref eq))
    (local $c (ref $Blake2)) (local $r (ref $String)) (local $i i32)
    (local.set $c (ref.cast (ref $Blake2) (local.get $ctx)))
    (array.fill $String (struct.get $Blake2 $buffer (local.get $c))
      (struct.get $Blake2 $used (local.get $c)) (i32.const 0)
      (i32.sub (i32.const 128) (struct.get $Blake2 $used (local.get $c))))
    (call $blake2_compress (local.get $c) (i32.const 1))
    (local.set $r (array.new_default $String (call $int (local.get $size))))
    (loop $next
      (if (i32.lt_u (local.get $i) (array.len (local.get $r)))
        (then
          (array.set $String (local.get $r) (local.get $i)
            (i32.wrap_i64
              (i64.shr_u
                (array.get $Int64s (struct.get $Blake2 $h (local.get $c))
                  (i32.shr_u (local.get $i) (i32.const 3)))
                (i64.extend_i32_u
                  (i32.shl (i32.and (local.get $i) (i32.const 7))
                    (i32.const 3))))))
          (local.set $i (i32.add (local.get $i) (i32.const 1)))
          (br $next))))
    (local.get $r))

  (func (export "caml_blake2_string") (export "caml_blake2_bytes")
    (param $size (ref eq)) (param $key (ref eq)) (param $src (ref eq))
    (param $pos (ref eq)) (param $len (ref eq)) (result (ref eq))
    (local $ctx (ref eq))
    (local.set $ctx (call $blake2_create (local.get $size) (local.get $key)))
    (drop
      (call $blake2_update (local.get $ctx) (local.get $src) (local.get $pos)
        (local.get $len)))
    (return_call $blake2_final (local.get $ctx) (local.get $size)))

  ;; ======
  ;; Floats
  ;; ======

  (func (export "sqrt") (param f64) (result f64) (f64.sqrt (local.get 0)))
  (func (export "ceil") (param f64) (result f64) (f64.ceil (local.get 0)))
  (func (export "floor") (param f64) (result f64) (f64.floor (local.get 0)))
  (func (export "caml_trunc") (param f64) (result f64)
    (f64.trunc (local.get 0)))
  (func (export "caml_copysign") (param f64 f64) (result f64)
    (f64.copysign (local.get 0) (local.get 1)))
  (export "acos" (func $acos))
  (export "asin" (func $asin))
  (export "atan" (func $atan))
  (export "atan2" (func $atan2))
  (export "cos" (func $cos))
  (export "cosh" (func $cosh))
  (export "exp" (func $exp))
  (export "fmod" (func $fmod))
  (export "log" (func $log))
  (export "log10" (func $log10))
  (export "pow" (func $pow))
  (export "sin" (func $sin))
  (export "sinh" (func $sinh))
  (export "tan" (func $tan))
  (export "tanh" (func $tanh))
  (export "caml_acosh" (func $acosh))
  (export "caml_asinh" (func $asinh))
  (export "caml_atanh" (func $atanh))
  (export "caml_cbrt" (func $cbrt))
  (export "caml_erf" (func $erf))
  (export "caml_erfc" (func $erfc))
  (export "caml_exp2" (func $exp2))
  (export "caml_expm1" (func $expm1))
  (export "caml_fma" (func $fma))
  (export "caml_hypot" (func $hypot))
  (export "caml_ldexp_float_unboxed" (func $ldexp))
  (export "caml_log1p" (func $log1p))
  (export "caml_log2" (func $log2))

  (func (export "caml_round") (param $x f64) (result f64)
    (if (f64.ge (f64.abs (local.get $x)) (f64.const 4503599627370496))
      (then (return (local.get $x))))
    (f64.trunc
      (f64.add (local.get $x)
        (f64.copysign (f64.const 0x1.fffffffffffffp-2) (local.get $x)))))

  (func (export "caml_nextafter") (param $x f64) (param $y f64) (result f64)
    (local $bits i64)
    (if
      (i32.or (f64.ne (local.get $x) (local.get $x))
        (f64.ne (local.get $y) (local.get $y)))
      (then (return (f64.add (local.get $x) (local.get $y)))))
    (if (f64.eq (local.get $x) (local.get $y)) (then (return (local.get $y))))
    (if (f64.eq (local.get $x) (f64.const 0))
      (then
        (return
          (f64.copysign (f64.reinterpret_i64 (i64.const 1)) (local.get $y)))))
    (local.set $bits (i64.reinterpret_f64 (local.get $x)))
    (f64.reinterpret_i64
      (if (result i64)
        (i32.eq (f64.lt (local.get $x) (local.get $y))
          (f64.gt (local.get $x) (f64.const 0)))
        (then (i64.add (local.get $bits) (i64.const 1)))
        (else (i64.sub (local.get $bits) (i64.const 1))))))

  (func (export "caml_signbit") (param $x f64) (result (ref eq))
    (ref.i31
      (i64.lt_s (i64.reinterpret_f64 (local.get $x)) (i64.const 0))))

  (func (export "caml_classify_float_unboxed") (param $x f64) (result (ref eq))
    (local.set $x (f64.abs (local.get $x)))
    (if (f64.ne (local.get $x) (local.get $x))
      (then (return (ref.i31 (i32.const 4)))))
    (if (f64.eq (local.get $x) (f64.const inf))
      (then (return (ref.i31 (i32.const 3)))))
    (if (f64.eq (local.get $x) (f64.const 0))
      (then (return (ref.i31 (i32.const 2)))))
    (ref.i31 (f64.lt (local.get $x) (f64.const 0x1p-1022))))

  (func $pair (param $a (ref eq)) (param $b (ref eq)) (result (ref eq))
    (array.new_fixed $Gen_block 3 (ref.i31 (i32.const 0))
      (local.get $a) (local.get $b)))

  (func (export "caml_frexp_float") (param $v (ref eq)) (result (ref eq))
    (local $x f64) (local $bits i64) (local $exponent i32)
    (local.set $x (call $float (local.get $v)))
    (if
      (i32.or (f64.eq (local.get $x) (f64.const 0))
        (i32.eqz (f64.lt (f64.abs (local.get $x)) (f64.const inf))))
      (then
        (return_call $pair (local.get $v) (ref.i31 (i32.const 0)))))
    (if (f64.lt (f64.abs (local.get $x)) (f64.const 0x1p-1022))
      (then
        (local.set $x (f64.mul (local.get $x) (f64.const 0x1p54)))
        (local.set $exponent (i32.const -54))))
    (local.set $bits (i64.reinterpret_f64 (local.get $x)))
    (return_call $pair
      (struct.new $Float
        (f64.reinterpret_i64
          (i64.or
            (i64.and (local.get $bits) (i64.const 0x800fffffffffffff))
            (i64.const 0x3fe0000000000000))))
      (ref.i31
        (i32.add (local.get $exponent)
          (i32.sub
            (i32.and
              (i32.wrap_i64 (i64.shr_u (local.get $bits) (i64.const 52)))
              (i32.const 0x7ff))
            (i32.const 1022))))))

  (func (export "caml_modf_float") (param $v (ref eq)) (result (ref eq))
    (local $x f64) (local $integer f64) (local $fraction f64)
    (local.set $x (call $float (local.get $v)))
    (local.set $integer (f64.trunc (local.get $x)))
    (if (f64.ne (local.get $x) (local.get $integer))
      (then
        (local.set $fraction (f64.sub (local.get $x) (local.get $integer)))))
    (return_call $pair
      (struct.new $Float (f64.copysign (local.get $fraction) (local.get $x)))
      (struct.new $Float (local.get $integer))))

  ;; =============
  ;; Boxed numbers
  ;; =============

  (func $int32_of_float (export "caml_int32_of_float_unboxed")
    (export "caml_nativeint_of_float_unboxed") (param $x f64) (result i32)
    (select (i32.trunc_sat_f64_s (local.get $x)) (i32.const 0x80000000)
      (f64.lt (f64.abs (local.get $x)) (f64.const 2147483648))))

  (func (export "caml_int32_to_float_unboxed")
    (export "caml_nativeint_to_float_unboxed") (param i32) (result f64)
    (f64.convert_i32_s (local.get 0)))

  (func (export "caml_int32_bits_of_float_unboxed") (param f64) (result i32)
    (i32.reinterpret_f32 (f32.demote_f64 (local.get 0))))

  (func (export "caml_int32_float_of_bits_unboxed") (param i32) (result f64)
    (f64.promote_f32 (f32.reinterpret_i32 (local.get 0))))

  (func (export "caml_int64_of_float_unboxed") (param $x f64) (result i64)
    (select (i64.trunc_sat_f64_s (local.get $x))
      (i64.const 0x8000000000000000)
      (f64.lt (f64.abs (local.get $x)) (f64.const 9223372036854775808))))

  (func (export "caml_int64_to_float_unboxed") (param i64) (result f64)
    (f64.convert_i64_s (local.get 0)))

  (func (export "caml_int64_bits_of_float_unboxed") (param f64) (result i64)
    (i64.reinterpret_f64 (local.get 0)))

  (func (export "caml_int64_float_of_bits_unboxed") (param i64) (result f64)
    (f64.reinterpret_i64 (local.get 0)))

  ;; ======================
  ;; Formatting and parsing
  ;; ======================

  (func $string_of_int (export "string_of_int") (param $d i32)
    (result (ref $String))
    (local $s (ref $String)) (local $negative i32) (local $i i32) (local $n i32)
    (if (i32.lt_s (local.get $d) (i32.const 0))
      (then
        (local.set $negative (i32.const 1))
        (local.set $i (i32.const 1))
        (local.set $d (i32.sub (i32.const 0) (local.get $d)))))
    (local.set $n (local.get $d))
    (loop $count
      (local.set $i (i32.add (local.get $i) (i32.const 1)))
      (local.set $n (i32.div_u (local.get $n) (i32.const 10)))
      (br_if $count (local.get $n)))
    (local.set $s (array.new $String (i32.const 0) (local.get $i)))
    (loop $write
      (local.set $i (i32.sub (local.get $i) (i32.const 1)))
      (array.set $String (local.get $s) (local.get $i)
        (i32.add (i32.const 48)
          (i32.rem_u (local.get $d) (i32.const 10))))
      (local.set $d (i32.div_u (local.get $d) (i32.const 10)))
      (br_if $write (local.get $d)))
    (if (local.get $negative)
      (then
        (array.set $String (local.get $s) (i32.const 0) (i32.const 45))))
    (local.get $s))

  (func $format_int (param $format (ref eq)) (param $n i64) (param $bits i32)
    (result (ref eq))
    (return_call $of_memory
      (call $js_format_int (call $string_to_memory (local.get $format))
        (local.get $n) (local.get $bits))))

  (func (export "caml_format_int") (param $format (ref eq)) (param $v (ref eq))
    (result (ref eq))
    (local $f (ref $String))
    (local.set $f (call $string (local.get $format)))
    (if (i32.eq (array.len (local.get $f)) (i32.const 2))
      (then
        (if
          (i32.eq (array.get_u $String (local.get $f) (i32.const 1))
            (i32.const 100))
          (then (return_call $string_of_int (call $int (local.get $v)))))))
    (return_call $format_int (local.get $format)
      (i64.extend_i32_s (call $int (local.get $v))) (i32.const 31)))

  (func (export "caml_int32_format") (export "caml_nativeint_format")
    (param $format (ref eq)) (param $v (ref eq)) (result (ref eq))
    (return_call $format_int (local.get $format)
      (i64.extend_i32_s
        (struct.get $Int32 0 (ref.cast (ref $Int32) (local.get $v))))
      (i32.const 32)))

  (func (export "caml_int64_format") (param $format (ref eq))
    (param $v (ref eq)) (result (ref eq))
    (return_call $format_int (local.get $format)
      (struct.get $Int64 0 (ref.cast (ref $Int64) (local.get $v)))
      (i32.const 64)))

  (func (export "caml_format_float") (param $format (ref eq))
    (param $v (ref eq)) (result (ref eq))
    (return_call $of_memory
      (call $js_format_float (call $string_to_memory (local.get $format))
        (call $float (local.get $v)))))

  (func (export "caml_hexstring_of_float") (param $v (ref eq))
    (param $precision (ref eq)) (param $style (ref eq)) (result (ref eq))
    (return_call $of_memory
      (call $js_hexstring_of_float (call $float (local.get $v))
        (call $int (local.get $precision)) (call $int (local.get $style)))))

  (data $int_of_string "int_of_string")
  (data $int32_of_string "Int32.of_string")
  (data $int64_of_string "Int64.of_string")
  (data $nativeint_of_string "Nativeint.of_string")
  (data $float_of_string "float_of_string")

  (func (export "caml_int_of_string") (param $s (ref eq)) (result (ref eq))
    (local $ok i32) (local $n i64)
    (local.set $ok
      (local.set $n
        (call $js_int_of_string (call $string_to_memory (local.get $s))
          (i32.const 31))))
    (if (i32.eqz (local.get $ok))
      (then
        (return_call $caml_failwith
          (array.new_data $String $int_of_string
            (i32.const 0) (i32.const 13)))))
    (ref.i31 (i32.wrap_i64 (local.get $n))))

  (func (export "caml_int32_of_string") (param $s (ref eq)) (result (ref eq))
    (local $ok i32) (local $n i64)
    (local.set $ok
      (local.set $n
        (call $js_int_of_string (call $string_to_memory (local.get $s))
          (i32.const 32))))
    (if (i32.eqz (local.get $ok))
      (then
        (return_call $caml_failwith
          (array.new_data $String $int32_of_string
            (i32.const 0) (i32.const 15)))))
    (struct.new $Int32 (i32.wrap_i64 (local.get $n))))

  (func (export "caml_nativeint_of_string") (param $s (ref eq))
    (result (ref eq))
    (local $ok i32) (local $n i64)
    (local.set $ok
      (local.set $n
        (call $js_int_of_string (call $string_to_memory (local.get $s))
          (i32.const 32))))
    (if (i32.eqz (local.get $ok))
      (then
        (return_call $caml_failwith
          (array.new_data $String $nativeint_of_string
            (i32.const 0) (i32.const 19)))))
    (struct.new $Int32 (i32.wrap_i64 (local.get $n))))

  (func (export "caml_int64_of_string") (param $s (ref eq)) (result (ref eq))
    (local $ok i32) (local $n i64)
    (local.set $ok
      (local.set $n
        (call $js_int_of_string (call $string_to_memory (local.get $s))
          (i32.const 64))))
    (if (i32.eqz (local.get $ok))
      (then
        (return_call $caml_failwith
          (array.new_data $String $int64_of_string
            (i32.const 0) (i32.const 15)))))
    (struct.new $Int64 (local.get $n)))

  (func (export "caml_float_of_string") (param $s (ref eq)) (result (ref eq))
    (local $ok i32) (local $x f64)
    (local.set $ok
      (local.set $x
        (call $js_float_of_string (call $string_to_memory (local.get $s)))))
    (if (i32.eqz (local.get $ok))
      (then
        (return_call $caml_failwith
          (array.new_data $String $float_of_string
            (i32.const 0) (i32.const 15)))))
    (struct.new $Float (local.get $x)))

  ;; ============
  ;; String/Bytes
  ;; ============

  (data $bytes_create "Bytes.create")

  (func (export "caml_create_bytes") (export "caml_create_string")
    (param $size (ref eq)) (result (ref eq))
    (if
      (i32.gt_u (call $int (local.get $size)) (global.get $max_string_length))
      (then
        (return_call $caml_invalid_argument
          (array.new_data $String $bytes_create
            (i32.const 0) (i32.const 12)))))
    (array.new_default $String (call $int (local.get $size))))

  (func (export "caml_fill_bytes") (export "caml_fill_string")
    (param $s (ref eq)) (param $pos (ref eq)) (param $len (ref eq))
    (param $c (ref eq)) (result (ref eq))
    (array.fill $String (call $string (local.get $s))
      (call $int (local.get $pos)) (call $int (local.get $c))
      (call $int (local.get $len)))
    (global.get $unit))

  (func (export "caml_blit_bytes") (export "caml_blit_string")
    (param $src (ref eq)) (param $src_pos (ref eq))
    (param $dst (ref eq)) (param $dst_pos (ref eq)) (param $len (ref eq))
    (result (ref eq))
    (array.copy $String $String
      (call $string (local.get $dst)) (call $int (local.get $dst_pos))
      (call $string (local.get $src)) (call $int (local.get $src_pos))
      (call $int (local.get $len)))
    (global.get $unit))

  (func $out_of_bounds (param $s (ref eq)) (param $pos (ref eq))
    (param $size i32) (result i32)
    (local $i i32) (local $len i32)
    (local.set $i (call $int (local.get $pos)))
    (local.set $len (array.len (call $string (local.get $s))))
    (i32.or
      (i32.ge_u (local.get $i) (local.get $len))
      (i32.gt_u (i32.add (local.get $i) (local.get $size)) (local.get $len))))

  (func $load (param $s (ref eq)) (param $pos (ref eq)) (param $size i32)
    (result i64)
    (local $n i64) (local $str (ref $String)) (local $i i32)
    (local.set $str (call $string (local.get $s)))
    (local.set $i (call $int (local.get $pos)))
    (loop $next
      (local.set $size (i32.sub (local.get $size) (i32.const 1)))
      (local.set $n
        (i64.or (i64.shl (local.get $n) (i64.const 8))
          (i64.extend_i32_u
            (array.get_u $String (local.get $str)
              (i32.add (local.get $i) (local.get $size))))))
      (br_if $next (local.get $size)))
    (local.get $n))

  (func $store (param $s (ref eq)) (param $pos (ref eq)) (param $size i32)
    (param $n i64) (result (ref eq))
    (local $str (ref $String)) (local $i i32)
    (local.set $str (call $string (local.get $s)))
    (local.set $i (call $int (local.get $pos)))
    (loop $next
      (array.set $String (local.get $str) (local.get $i)
        (i32.wrap_i64 (local.get $n)))
      (local.set $n (i64.shr_u (local.get $n) (i64.const 8)))
      (local.set $i (i32.add (local.get $i) (i32.const 1)))
      (br_if $next
        (local.tee $size (i32.sub (local.get $size) (i32.const 1)))))
    (global.get $unit))

  (func (export "caml_string_get16") (export "caml_bytes_get16")
    (param $s (ref eq)) (param $pos (ref eq)) (result (ref eq))
    (if (call $out_of_bounds (local.get $s) (local.get $pos) (i32.const 2))
      (then (return_call $caml_array_bound_error)))
    (ref.i31 (i32.wrap_i64
      (call $load (local.get $s) (local.get $pos) (i32.const 2)))))

  (func (export "caml_string_get32") (export "caml_bytes_get32")
    (param $s (ref eq)) (param $pos (ref eq)) (result (ref eq))
    (if (call $out_of_bounds (local.get $s) (local.get $pos) (i32.const 4))
      (then (return_call $caml_array_bound_error)))
    (struct.new $Int32 (i32.wrap_i64
      (call $load (local.get $s) (local.get $pos) (i32.const 4)))))

  (func (export "caml_string_get64") (export "caml_bytes_get64")
    (param $s (ref eq)) (param $pos (ref eq)) (result (ref eq))
    (if (call $out_of_bounds (local.get $s) (local.get $pos) (i32.const 8))
      (then (return_call $caml_array_bound_error)))
    (struct.new $Int64
      (call $load (local.get $s) (local.get $pos) (i32.const 8))))

  (func (export "caml_bytes_set16")
    (param $s (ref eq)) (param $pos (ref eq)) (param $v (ref eq))
    (result (ref eq))
    (if (call $out_of_bounds (local.get $s) (local.get $pos) (i32.const 2))
      (then (return_call $caml_array_bound_error)))
    (call $store (local.get $s) (local.get $pos) (i32.const 2)
      (i64.extend_i32_s (call $int (local.get $v)))))

  (func (export "caml_bytes_set32")
    (param $s (ref eq)) (param $pos (ref eq)) (param $v (ref eq))
    (result (ref eq))
    (if (call $out_of_bounds (local.get $s) (local.get $pos) (i32.const 4))
      (then (return_call $caml_array_bound_error)))
    (call $store (local.get $s) (local.get $pos) (i32.const 4)
      (i64.extend_i32_s
        (struct.get $Int32 0 (ref.cast (ref $Int32) (local.get $v))))))

  (func (export "caml_bytes_set64")
    (param $s (ref eq)) (param $pos (ref eq)) (param $v (ref eq))
    (result (ref eq))
    (if (call $out_of_bounds (local.get $s) (local.get $pos) (i32.const 8))
      (then (return_call $caml_array_bound_error)))
    (call $store (local.get $s) (local.get $pos) (i32.const 8)
      (struct.get $Int64 0 (ref.cast (ref $Int64) (local.get $v)))))

  (func $bswap32 (param $n i32) (result i32)
    (i32.or
      (i32.and (i32.rotl (local.get $n) (i32.const 8))
        (i32.const 0x00ff00ff))
      (i32.and (i32.rotr (local.get $n) (i32.const 8))
        (i32.const 0xff00ff00))))

  (func (export "caml_bswap16") (param $v (ref eq)) (result (ref eq))
    (ref.i31
      (i32.shr_u (call $bswap32 (call $int (local.get $v)))
        (i32.const 16))))

  (func (export "caml_int32_bswap") (export "caml_nativeint_bswap")
    (param $v (ref eq)) (result (ref eq))
    (struct.new $Int32
      (call $bswap32
        (struct.get $Int32 0 (ref.cast (ref $Int32) (local.get $v))))))

  (func (export "caml_int64_bswap") (param $v (ref eq)) (result (ref eq))
    (local $n i64)
    (local.set $n
      (struct.get $Int64 0 (ref.cast (ref $Int64) (local.get $v))))
    (struct.new $Int64
      (i64.or
        (i64.shl
          (i64.extend_i32_u (call $bswap32 (i32.wrap_i64 (local.get $n))))
          (i64.const 32))
        (i64.extend_i32_u
          (call $bswap32
            (i32.wrap_i64 (i64.shr_u (local.get $n) (i64.const 32))))))))

  ;; ======
  ;; Arrays
  ;; ======

  (func $blit (param $src (ref eq)) (param $src_pos i32)
    (param $dst (ref eq)) (param $dst_pos i32) (param $len i32)
    (if (i32.eqz (local.get $len)) (then (return)))
    (if (ref.test (ref $FloatArray) (local.get $src))
      (then
        (array.copy $FloatArray $FloatArray
          (ref.cast (ref $FloatArray) (local.get $dst)) (local.get $dst_pos)
          (ref.cast (ref $FloatArray) (local.get $src)) (local.get $src_pos)
          (local.get $len))
        (return)))
    (array.copy $Gen_block $Gen_block
      (ref.cast (ref $Gen_block) (local.get $dst))
      (i32.add (local.get $dst_pos) (call $first (local.get $dst)))
      (ref.cast (ref $Gen_block) (local.get $src))
      (i32.add (local.get $src_pos) (call $first (local.get $src)))
      (local.get $len)))

  (func $new_array (param $float i32) (param $len i32) (result (ref eq))
    (if (i32.and (local.get $float) (i32.gt_s (local.get $len) (i32.const 0)))
      (then (return (array.new_default $FloatArray (local.get $len)))))
    (array.new $Array (global.get $unit) (local.get $len)))

  (data $make_array "Array.make")

  (func (export "caml_array_make") (export "caml_make_vect")
    (param $size (ref eq)) (param $v (ref eq))
    (result (ref eq))
    (local $len i32)
    (local.set $len (call $int (local.get $size)))
    (if
      (i32.gt_u (local.get $len)
        (select (global.get $max_floatarray_length)
          (global.get $max_array_length)
          (ref.test (ref $Float) (local.get $v))))
      (then
        (return_call $caml_invalid_argument
          (array.new_data $String $make_array (i32.const 0) (i32.const 10)))))
    (if
      (i32.and (ref.test (ref $Float) (local.get $v))
        (i32.gt_s (local.get $len) (i32.const 0)))
      (then
        (return
          (array.new $FloatArray (call $float (local.get $v))
            (local.get $len)))))
    (array.new $Array (local.get $v) (local.get $len)))

  (data $create_floatarray "Float.Array.create")

  (func (export "caml_array_create_float") (export "caml_make_float_vect")
    (export "caml_floatarray_create")
    (param $size (ref eq)) (result (ref eq))
    (if
      (i32.gt_u (call $int (local.get $size))
        (global.get $max_floatarray_length))
      (then
        (return_call $caml_invalid_argument
          (array.new_data $String $create_floatarray
            (i32.const 0) (i32.const 18)))))
    (return_call $new_array (i32.const 1) (call $int (local.get $size))))

  (func $array_sub (param $arr (ref eq)) (param $pos i32) (param $len i32)
    (result (ref eq))
    (local $r (ref eq))
    (local.set $r
      (call $new_array (ref.test (ref $FloatArray) (local.get $arr))
        (local.get $len)))
    (call $blit (local.get $arr) (local.get $pos)
      (local.get $r) (i32.const 0) (local.get $len))
    (local.get $r))

  (func (export "caml_array_sub") (export "caml_floatarray_sub")
    (param $arr (ref eq)) (param $pos (ref eq))
    (param $len (ref eq)) (result (ref eq))
    (return_call $array_sub (local.get $arr) (call $int (local.get $pos))
      (call $int (local.get $len))))

  (data $array_concat "Array.concat")

  (func $caml_array_concat (export "caml_array_concat")
    (export "caml_floatarray_concat") (param $arrays (ref eq))
    (result (ref eq))
    (local $l (ref eq)) (local $arr (ref eq)) (local $r (ref eq))
    (local $len i32) (local $float i32) (local $size i32)
    (local.set $l (local.get $arrays))
    (loop $next
      (if (i32.eqz (ref.test (ref i31) (local.get $l)))
        (then
          (local.set $arr (call $field (local.get $l) (i32.const 0)))
          (local.set $size (call $size (local.get $arr)))
          (if
            (i32.gt_u (local.get $size)
              (i32.sub (global.get $max_array_length) (local.get $len)))
            (then
              (return_call $caml_invalid_argument
                (array.new_data $String $array_concat
                  (i32.const 0) (i32.const 12)))))
          (local.set $len (i32.add (local.get $len) (local.get $size)))
          (local.set $float
            (i32.or (local.get $float)
              (i32.and (ref.test (ref $FloatArray) (local.get $arr))
                (i32.ne (local.get $size) (i32.const 0)))))
          (local.set $l (call $field (local.get $l) (i32.const 1)))
          (br $next))))
    (if
      (i32.and (local.get $float)
        (i32.gt_u (local.get $len) (global.get $max_floatarray_length)))
      (then
        (return_call $caml_invalid_argument
          (array.new_data $String $array_concat
            (i32.const 0) (i32.const 12)))))
    (local.set $r (call $new_array (local.get $float) (local.get $len)))
    (local.set $l (local.get $arrays))
    (local.set $len (i32.const 0))
    (loop $next
      (if (i32.eqz (ref.test (ref i31) (local.get $l)))
        (then
          (local.set $arr (call $field (local.get $l) (i32.const 0)))
          (local.set $size (call $size (local.get $arr)))
          (call $blit (local.get $arr) (i32.const 0)
            (local.get $r) (local.get $len) (local.get $size))
          (local.set $len (i32.add (local.get $len) (local.get $size)))
          (local.set $l (call $field (local.get $l) (i32.const 1)))
          (br $next))))
    (local.get $r))

  (func (export "caml_array_append") (export "caml_floatarray_append")
    (param $a (ref eq)) (param $b (ref eq))
    (result (ref eq))
    (return_call $caml_array_concat
      (call $pair (local.get $a)
        (call $pair (local.get $b) (ref.i31 (i32.const 0))))))

  (func (export "caml_array_blit") (export "caml_floatarray_blit")
    (param $src (ref eq)) (param $src_pos (ref eq))
    (param $dst (ref eq)) (param $dst_pos (ref eq)) (param $len (ref eq))
    (result (ref eq))
    (call $blit (local.get $src) (call $int (local.get $src_pos))
      (local.get $dst) (call $int (local.get $dst_pos))
      (call $int (local.get $len)))
    (global.get $unit))

  (func (export "caml_array_fill") (param $arr (ref eq)) (param $pos (ref eq))
    (param $len (ref eq)) (param $v (ref eq)) (result (ref eq))
    (if (i32.eqz (call $int (local.get $len)))
      (then (return (global.get $unit))))
    (if (ref.test (ref $FloatArray) (local.get $arr))
      (then
        (array.fill $FloatArray (ref.cast (ref $FloatArray) (local.get $arr))
          (call $int (local.get $pos)) (call $float (local.get $v))
          (call $int (local.get $len)))
        (return (global.get $unit))))
    (array.fill $Gen_block (ref.cast (ref $Gen_block) (local.get $arr))
      (i32.add (call $int (local.get $pos)) (call $first (local.get $arr)))
      (local.get $v) (call $int (local.get $len)))
    (global.get $unit))

  (func (export "caml_floatarray_make_unboxed") (param $size i32) (param $v f64)
    (result (ref eq))
    (if (i32.eqz (local.get $size))
      (then (return_call $new_array (i32.const 1) (i32.const 0))))
    (if (i32.gt_u (local.get $size) (global.get $max_floatarray_length))
      (then
        (return_call $caml_invalid_argument
          (array.new_data $String $make_array (i32.const 0) (i32.const 10)))))
    (array.new $FloatArray (local.get $v) (local.get $size)))

  (func (export "caml_floatarray_fill_unboxed") (param $arr (ref eq))
    (param $pos i32) (param $len i32) (param $v f64) (result (ref eq))
    (if (local.get $len)
      (then
        (array.fill $FloatArray (ref.cast (ref $FloatArray) (local.get $arr))
          (local.get $pos) (local.get $v) (local.get $len))))
    (global.get $unit))

  (func (export "caml_floatarray_get") (param $arr (ref eq)) (param $i (ref eq))
    (result (ref eq))
    (if
      (i32.ge_u (call $int (local.get $i)) (call $size (local.get $arr)))
      (then (return_call $caml_array_bound_error)))
    (struct.new $Float
      (array.get $FloatArray (ref.cast (ref $FloatArray) (local.get $arr))
        (call $int (local.get $i)))))

  (func (export "caml_floatarray_set") (param $arr (ref eq)) (param $i (ref eq))
    (param $v (ref eq)) (result (ref eq))
    (if
      (i32.ge_u (call $int (local.get $i)) (call $size (local.get $arr)))
      (then (return_call $caml_array_bound_error)))
    (array.set $FloatArray (ref.cast (ref $FloatArray) (local.get $arr))
      (call $int (local.get $i)) (call $float (local.get $v)))
    (global.get $unit))

  ;; ===============
  ;; Weak/Ephemerons
  ;; ===============

  ;; An abstract block: unused, data, keys. $none marks an unset slot.
  (global $none (ref eq) (struct.new $Float (f64.const 0)))

  (func (export "caml_ephe_create") (export "caml_weak_create")
    (param $len (ref eq)) (result (ref eq))
    (local $e (ref $Gen_block))
    (local.set $e
      (array.new $Gen_block (global.get $none)
        (i32.add (call $int (local.get $len)) (i32.const 3))))
    (array.set $Gen_block (local.get $e) (i32.const 0)
      (ref.i31 (i32.const 251)))
    (local.get $e))

  (func $slot (param $i (ref eq)) (result i32)
    (i32.add (call $int (local.get $i)) (i32.const 2)))

  (func $get_slot (param $e (ref eq)) (param $i i32) (param $copy i32)
    (result (ref eq))
    (local $v (ref eq))
    (local.set $v (call $field (local.get $e) (local.get $i)))
    (if (ref.eq (local.get $v) (global.get $none))
      (then (return (ref.i31 (i32.const 0)))))
    (if
      (i32.and (local.get $copy)
        (i32.eqz (ref.test (ref i31) (local.get $v))))
      (then
        (if (i32.ne (call $tag (local.get $v)) (i32.const 247))
          (then (local.set $v (call $caml_obj_dup (local.get $v)))))))
    (array.new_fixed $Gen_block 2 (ref.i31 (i32.const 0)) (local.get $v)))

  (func $check_slot (param $e (ref eq)) (param $i i32) (result (ref eq))
    (ref.i31
      (i32.eqz
        (ref.eq (call $field (local.get $e) (local.get $i))
          (global.get $none)))))

  (func (export "caml_ephe_get_key") (export "caml_weak_get")
    (param $e (ref eq)) (param $i (ref eq)) (result (ref eq))
    (return_call $get_slot (local.get $e) (call $slot (local.get $i))
      (i32.const 0)))

  (func (export "caml_ephe_get_key_copy") (export "caml_weak_get_copy")
    (param $e (ref eq)) (param $i (ref eq)) (result (ref eq))
    (return_call $get_slot (local.get $e) (call $slot (local.get $i))
      (i32.const 1)))

  (func (export "caml_ephe_get_data") (param $e (ref eq)) (result (ref eq))
    (return_call $get_slot (local.get $e) (i32.const 1) (i32.const 0)))

  (func (export "caml_ephe_get_data_copy") (param $e (ref eq))
    (result (ref eq))
    (return_call $get_slot (local.get $e) (i32.const 1) (i32.const 1)))

  (func (export "caml_ephe_set_key") (param $e (ref eq)) (param $i (ref eq))
    (param $v (ref eq)) (result (ref eq))
    (call $set_field (local.get $e) (call $slot (local.get $i))
      (local.get $v))
    (global.get $unit))

  (func (export "caml_ephe_unset_key") (param $e (ref eq)) (param $i (ref eq))
    (result (ref eq))
    (call $set_field (local.get $e) (call $slot (local.get $i))
      (global.get $none))
    (global.get $unit))

  (func (export "caml_ephe_set_data") (param $e (ref eq)) (param $v (ref eq))
    (result (ref eq))
    (call $set_field (local.get $e) (i32.const 1) (local.get $v))
    (global.get $unit))

  (func (export "caml_ephe_unset_data") (param $e (ref eq)) (result (ref eq))
    (call $set_field (local.get $e) (i32.const 1) (global.get $none))
    (global.get $unit))

  (func (export "caml_ephe_check_key") (export "caml_weak_check")
    (param $e (ref eq)) (param $i (ref eq)) (result (ref eq))
    (return_call $check_slot (local.get $e) (call $slot (local.get $i))))

  (func (export "caml_ephe_check_data") (param $e (ref eq)) (result (ref eq))
    (return_call $check_slot (local.get $e) (i32.const 1)))

  (func (export "caml_ephe_blit_key") (export "caml_weak_blit")
    (param $src (ref eq)) (param $src_pos (ref eq))
    (param $dst (ref eq)) (param $dst_pos (ref eq)) (param $len (ref eq))
    (result (ref eq))
    (call $blit (local.get $src) (call $slot (local.get $src_pos))
      (local.get $dst) (call $slot (local.get $dst_pos))
      (call $int (local.get $len)))
    (global.get $unit))

  (func (export "caml_ephe_blit_data") (param $src (ref eq))
    (param $dst (ref eq)) (result (ref eq))
    (call $set_field (local.get $dst) (i32.const 1)
      (call $field (local.get $src) (i32.const 1)))
    (global.get $unit))

  ;; ========
  ;; Channels
  ;; ========

  ;; A channel is its file descriptor. Both sets below have one bit for each.
  (global $closed (mut i32) (i32.const 0))
  (global $unbuffered (mut i32) (i32.const 0))

  (func $mem (param $set i32) (param $channel (ref eq)) (result i32)
    (i32.and (i32.shr_u (local.get $set) (call $int (local.get $channel)))
      (i32.const 1)))

  (func $add (param $set i32) (param $channel (ref eq)) (result i32)
    (i32.or (local.get $set)
      (i32.shl (i32.const 1) (call $int (local.get $channel)))))

  (func (export "caml_ml_open_descriptor_out")
    (export "caml_ml_open_descriptor_in") (param $fd (ref eq)) (result (ref eq))
    (local.get $fd))

  (func (export "caml_ml_set_channel_name") (export "caml_ml_set_binary_mode")
    (param (ref eq) (ref eq)) (result (ref eq))
    (global.get $unit))

  (func (export "caml_ml_out_channels_list") (param (ref eq)) (result (ref eq))
    (local $l (ref eq)) (local $fd i32)
    (local.set $l (ref.i31 (i32.const 0)))
    (local.set $fd (i32.const 2))
    (loop $next
      (if
        (i32.eqz
          (call $mem (global.get $closed) (ref.i31 (local.get $fd))))
        (then
          (local.set $l
            (call $pair (ref.i31 (local.get $fd)) (local.get $l)))))
      (local.set $fd (i32.sub (local.get $fd) (i32.const 1)))
      (br_if $next (local.get $fd)))
    (local.get $l))

  (func $caml_ml_flush (export "caml_ml_flush") (param $channel (ref eq))
    (result (ref eq))
    (if (i32.eqz (call $mem (global.get $closed) (local.get $channel)))
      (then (call $js_flush (call $int (local.get $channel)))))
    (global.get $unit))

  (func (export "caml_ml_close_channel") (param $channel (ref eq))
    (result (ref eq))
    (if (call $int (local.get $channel))
      (then (drop (call $caml_ml_flush (local.get $channel)))))
    (global.set $closed
      (call $add (global.get $closed) (local.get $channel)))
    (global.get $unit))

  (func (export "caml_ml_is_binary_mode") (param (ref eq)) (result (ref eq))
    (ref.i31 (i32.const 1)))

  (func (export "caml_ml_output_bigarray")
    (param (ref eq) (ref eq) (ref eq) (ref eq)) (result (ref eq))
    (return_call $no_bigarray))

  (func (export "caml_ml_is_buffered") (param $channel (ref eq))
    (result (ref eq))
    (ref.i31
      (i32.eqz (call $mem (global.get $unbuffered) (local.get $channel)))))

  (func (export "caml_ml_set_buffered") (param $channel (ref eq))
    (param $buffered (ref eq)) (result (ref eq))
    (global.set $unbuffered
      (i32.xor (call $add (global.get $unbuffered) (local.get $channel))
        (i32.shl (call $int (local.get $buffered))
          (call $int (local.get $channel)))))
    (if (i32.eqz (call $int (local.get $buffered)))
      (then (return_call $caml_ml_flush (local.get $channel))))
    (global.get $unit))

  (data $bad_descriptor "Bad file descriptor")

  (func $bad_descriptor (result (ref eq))
    (return_call $caml_raise_sys_error
      (array.new_data $String $bad_descriptor (i32.const 0) (i32.const 19))))

  (func $written (param $channel (ref eq)) (result (ref eq))
    (if (call $mem (global.get $unbuffered) (local.get $channel))
      (then (call $js_flush (call $int (local.get $channel)))))
    (global.get $unit))

  (func (export "caml_ml_output") (export "caml_ml_output_bytes")
    (param $channel (ref eq)) (param $s (ref eq)) (param $pos (ref eq))
    (param $len (ref eq)) (result (ref eq))
    (if (call $mem (global.get $closed) (local.get $channel))
      (then (return_call $bad_descriptor)))
    (call $to_memory (call $string (local.get $s)) (call $int (local.get $pos))
      (call $int (local.get $len)))
    (call $js_write (call $int (local.get $channel))
      (call $int (local.get $len)))
    (return_call $written (local.get $channel)))

  (func (export "caml_ml_output_char") (param $channel (ref eq))
    (param $c (ref eq)) (result (ref eq))
    (if (call $mem (global.get $closed) (local.get $channel))
      (then (return_call $bad_descriptor)))
    (call $js_putchar (call $int (local.get $channel))
      (call $int (local.get $c)))
    (return_call $written (local.get $channel)))

  (func (export "caml_ml_output_int") (param $channel (ref eq))
    (param $n (ref eq)) (result (ref eq))
    (local $fd i32) (local $shift i32)
    (if (call $mem (global.get $closed) (local.get $channel))
      (then (return_call $bad_descriptor)))
    (local.set $shift (i32.const 24))
    (loop $next
      (call $js_putchar (call $int (local.get $channel))
        (i32.shr_s (call $int (local.get $n)) (local.get $shift)))
      (local.set $shift (i32.sub (local.get $shift) (i32.const 8)))
      (br_if $next (i32.ge_s (local.get $shift) (i32.const 0))))
    (return_call $written (local.get $channel)))

  ;; ======
  ;; System
  ;; ======

  (func (export "caml_sys_exit") (param $code (ref eq)) (result (ref eq))
    (call $js_exit (call $int (local.get $code)))
    (unreachable))

  (func $getenv (param $name (ref eq)) (result i32)
    (return_call $js_getenv (call $string_to_memory (local.get $name))))

  (func (export "caml_sys_getenv") (param $name (ref eq)) (result (ref eq))
    (local $len i32)
    (local.set $len (call $getenv (local.get $name)))
    (if (i32.lt_s (local.get $len) (i32.const 0))
      (then (return_call $caml_raise_not_found)))
    (return_call $of_memory (local.get $len)))

  (func (export "caml_sys_getenv_opt") (param $name (ref eq))
    (result (ref eq))
    (local $len i32)
    (local.set $len (call $getenv (local.get $name)))
    (if (i32.lt_s (local.get $len) (i32.const 0))
      (then (return (ref.i31 (i32.const 0)))))
    (array.new_fixed $Gen_block 2 (ref.i31 (i32.const 0))
      (call $of_memory (local.get $len))))

  (func (export "caml_sys_proc_self_exe") (param (ref eq)) (result (ref eq))
    (ref.i31 (i32.const 0)))

  (func (export "caml_sys_io_buffer_size") (param (ref eq)) (result (ref eq))
    (ref.i31 (i32.const 65536)))

  (func (export "caml_sys_argv") (param (ref eq)) (result (ref eq))
    (local $args (ref $Array)) (local $i i32) (local $len i32)
    (loop $count
      (if (i32.ge_s (call $js_argv (local.get $i)) (i32.const 0))
        (then
          (local.set $i (i32.add (local.get $i) (i32.const 1)))
          (br $count))))
    (local.set $args (array.new $Array (global.get $unit) (local.get $i)))
    (loop $next
      (if (local.get $i)
        (then
          (local.set $i (i32.sub (local.get $i) (i32.const 1)))
          (array.set $Array (local.get $args) (local.get $i)
            (call $of_memory (call $js_argv (local.get $i))))
          (br $next))))
    (local.get $args))

  (func (export "caml_sys_executable_name") (param (ref eq)) (result (ref eq))
    (return_call $of_memory (call $js_argv (i32.const 0))))

  (data $os_type "Unix")

  (func (export "caml_sys_get_config") (param (ref eq)) (result (ref eq))
    (array.new_fixed $Gen_block 4 (ref.i31 (i32.const 0))
      (array.new_data $String $os_type (i32.const 0) (i32.const 4))
      (ref.i31 (i32.const 32))
      (ref.i31 (i32.const 0))))

  (func (export "caml_runtime_variant") (export "caml_runtime_parameters")
    (param (ref eq)) (result (ref eq))
    (array.new_fixed $String 0))

  (func (export "caml_sys_temp_dir_name") (param (ref eq)) (result (ref eq))
    (array.new_fixed $String 0))

  (func (export "caml_sys_time_unboxed") (param (ref eq)) (result f64)
    (return_call $js_time))

  (func (export "caml_sys_random_seed") (param (ref eq)) (result (ref eq))
    (array.new_fixed $Array 4
      (ref.i31 (call $js_random)) (ref.i31 (call $js_random))
      (ref.i31 (call $js_random)) (ref.i31 (call $js_random))))

  (data $no_signal "signal handlers not supported in Wasm")

  (func (export "caml_install_signal_handler") (param (ref eq))
    (param $action (ref eq)) (result (ref eq))
    (if (i32.eqz (ref.test (ref i31) (local.get $action)))
      (then
        (return_call $caml_raise_sys_error
          (array.new_data $String $no_signal (i32.const 0) (i32.const 37)))))
    (global.get $unit))

  (global $runtime_warnings (mut (ref eq)) (ref.i31 (i32.const 0)))

  (func (export "caml_ml_enable_runtime_warnings") (param $enabled (ref eq))
    (result (ref eq))
    (global.set $runtime_warnings (local.get $enabled))
    (global.get $unit))

  (func (export "caml_ml_runtime_warnings_enabled") (param (ref eq))
    (result (ref eq))
    (global.get $runtime_warnings))

  (global $backtrace_status (mut (ref eq)) (ref.i31 (i32.const 0)))

  (func (export "caml_record_backtrace") (param $enabled (ref eq))
    (result (ref eq))
    (global.set $backtrace_status (local.get $enabled))
    (global.get $unit))

  (func (export "caml_backtrace_status") (param (ref eq)) (result (ref eq))
    (global.get $backtrace_status))

  (func (export "caml_get_exception_raw_backtrace")
    (export "caml_get_current_callstack")
    (export "caml_convert_raw_backtrace") (param (ref eq)) (result (ref eq))
    (array.new_fixed $Array 0))

  (func (export "caml_restore_raw_backtrace") (param (ref eq) (ref eq))
    (result (ref eq))
    (global.get $unit))

  ;; =======
  ;; Domains
  ;; =======

  (data $no_spawn "Domain.spawn not supported in Wasm")

  (func (export "caml_domain_spawn") (param (ref eq) (ref eq)) (result (ref eq))
    (return_call $caml_failwith
      (array.new_data $String $no_spawn (i32.const 0) (i32.const 34))))

  (func (export "caml_ml_domain_id") (export "caml_ml_domain_index")
    (export "caml_ml_domain_cpu_relax") (param (ref eq)) (result (ref eq))
    (ref.i31 (i32.const 0)))

  (func (export "caml_domain_count") (export "caml_recommended_domain_count")
    (param (ref eq)) (result (ref eq))
    (ref.i31 (i32.const 1)))

  (func (export "caml_domain_dls_set") (param $state (ref eq))
    (result (ref eq))
    (call $dls_set (local.get $state))
    (global.get $unit))

  (func (export "caml_domain_dls_compare_and_set") (param $old (ref eq))
    (param $new (ref eq)) (result (ref eq))
    (if
      (i32.eqz (ref.eq (call $dls_get (global.get $unit)) (local.get $old)))
      (then (return (ref.i31 (i32.const 0)))))
    (call $dls_set (local.get $new))
    (ref.i31 (i32.const 1)))

  (global $last_sync (mut i32) (i32.const 0))

  (func (export "caml_ml_mutex_new") (export "caml_ml_condition_new")
    (param (ref eq)) (result (ref eq))
    (global.set $last_sync (i32.add (global.get $last_sync) (i32.const 1)))
    (struct.new $Sync (global.get $last_sync) (i32.const 0)))

  (data $mutex_lock "Mutex.lock: Resource deadlock avoided")
  (data $mutex_unlock "Mutex.unlock: Operation not permitted")
  (data $condition_wait "Condition.wait: Resource deadlock avoided")

  (func (export "caml_ml_mutex_lock") (param $mutex (ref eq)) (result (ref eq))
    (if (struct.get $Sync $locked (ref.cast (ref $Sync) (local.get $mutex)))
      (then
        (return_call $caml_raise_sys_error
          (array.new_data $String $mutex_lock (i32.const 0) (i32.const 37)))))
    (struct.set $Sync $locked (ref.cast (ref $Sync) (local.get $mutex))
      (i32.const 1))
    (global.get $unit))

  (func (export "caml_ml_mutex_try_lock") (param $mutex (ref eq))
    (result (ref eq))
    (if (struct.get $Sync $locked (ref.cast (ref $Sync) (local.get $mutex)))
      (then (return (ref.i31 (i32.const 0)))))
    (struct.set $Sync $locked (ref.cast (ref $Sync) (local.get $mutex))
      (i32.const 1))
    (ref.i31 (i32.const 1)))

  (func (export "caml_ml_mutex_unlock") (param $mutex (ref eq))
    (result (ref eq))
    (if (i32.eqz (struct.get $Sync $locked (ref.cast (ref $Sync) (local.get $mutex))))
      (then
        (return_call $caml_raise_sys_error
          (array.new_data $String $mutex_unlock (i32.const 0) (i32.const 37)))))
    (struct.set $Sync $locked (ref.cast (ref $Sync) (local.get $mutex))
      (i32.const 0))
    (global.get $unit))

  ;; Nobody else can signal it
  (func (export "caml_ml_condition_wait") (param (ref eq) (ref eq))
    (result (ref eq))
    (return_call $caml_raise_sys_error
          (array.new_data $String $condition_wait (i32.const 0) (i32.const 41))))

  (func (export "caml_ml_condition_signal")
    (export "caml_ml_condition_broadcast") (param (ref eq)) (result (ref eq))
    (global.get $unit))

  (func (export "caml_atomic_make_contended") (param $v (ref eq))
    (result (ref eq))
    (array.new_fixed $Gen_block 2 (ref.i31 (i32.const 0)) (local.get $v)))

  (func (export "caml_atomic_exchange_field") (param $block (ref eq))
    (param $i (ref eq)) (param $v (ref eq)) (result (ref eq))
    (local $old (ref eq))
    (local.set $old
      (call $field (local.get $block) (call $int (local.get $i))))
    (call $set_field (local.get $block) (call $int (local.get $i))
      (local.get $v))
    (local.get $old))

  (func (export "caml_atomic_cas_field") (param $block (ref eq))
    (param $i (ref eq)) (param $old (ref eq)) (param $new (ref eq))
    (result (ref eq))
    (if
      (i32.eqz
        (ref.eq (call $field (local.get $block) (call $int (local.get $i)))
          (local.get $old)))
      (then (return (ref.i31 (i32.const 0)))))
    (call $set_field (local.get $block) (call $int (local.get $i))
      (local.get $new))
    (ref.i31 (i32.const 1)))

  (func (export "caml_atomic_fetch_add_field") (param $block (ref eq))
    (param $i (ref eq)) (param $n (ref eq)) (result (ref eq))
    (local $old i32)
    (local.set $old
      (call $int_field (local.get $block) (call $int (local.get $i))))
    (call $set_int_field (local.get $block) (call $int (local.get $i))
      (i32.add (local.get $old) (call $int (local.get $n))))
    (ref.i31 (local.get $old)))

  (func $continuation_use (export "caml_continuation_use_noexc")
    (param $k (ref eq)) (result (ref eq))
    (local $stack (ref eq))
    (local.set $stack (call $field (local.get $k) (i32.const 0)))
    (call $set_field (local.get $k) (i32.const 0) (ref.i31 (i32.const 0)))
    (local.get $stack))

  (func (export "caml_get_continuation_callstack") (param (ref eq) (ref eq))
    (result (ref eq))
    (array.new_fixed $Array 0))

  (func (export "caml_alloc_stack") (param $retc (ref eq))
    (param $exnc (ref eq)) (param $effc (ref eq)) (result (ref eq))
    (return_call $alloc_stack (local.get $retc) (local.get $exnc)
      (local.get $effc)))

  (func (export "caml_continuation_use_and_update_handler_noexc")
    (param $k (ref eq)) (param $retc (ref eq)) (param $exnc (ref eq))
    (param $effc (ref eq)) (result (ref eq))
    (local $stack (ref eq)) (local $last (ref $Fiber))
    (local.set $stack (call $continuation_use (local.get $k)))
    (if (ref.test (ref i31) (local.get $stack))
      (then (return (local.get $stack))))
    (local.set $last
      (ref.cast (ref $Fiber) (call $field (local.get $k) (i32.const 1))))
    (struct.set $Fiber $retc (local.get $last) (local.get $retc))
    (struct.set $Fiber $exnc (local.get $last) (local.get $exnc))
    (struct.set $Fiber $effc (local.get $last) (local.get $effc))
    (local.get $stack))

  ;; =========
  ;; Bigarrays
  ;; =========

  ;; Only one-dimensional int64 arrays with the C layout, for Random
  (func (export "caml_ba_create") (param $kind (ref eq)) (param $layout (ref eq))
    (param $dims (ref eq)) (result (ref eq))
    (if
      (i32.or
        (i32.ne (call $int (local.get $kind)) (i32.const 7))
        (i32.or
          (call $int (local.get $layout))
          (i32.ne (call $size (local.get $dims)) (i32.const 1))))
      (then (return_call $no_bigarray)))
    (if
      (i32.gt_u (call $int (call $element (local.get $dims) (i32.const 0)))
        (global.get $max_array_length))
      (then
        (return_call $caml_invalid_argument
          (array.new_data $String $negative_dim (i32.const 0)
            (i32.const 35)))))
    (array.new_default $Int64s
      (call $int (call $element (local.get $dims) (i32.const 0)))))

  (data $negative_dim "Bigarray.create: negative dimension")
  (data $blit_dim "Bigarray.blit: dimension mismatch")

  (func (export "caml_ba_int64_get") (param $a (ref eq)) (param $i (ref eq))
    (result (ref eq))
    (local $b (ref $Int64s))
    (local.set $b (ref.cast (ref $Int64s) (local.get $a)))
    (if (i32.ge_u (call $int (local.get $i)) (array.len (local.get $b)))
      (then (return_call $caml_array_bound_error)))
    (struct.new $Int64
      (array.get $Int64s (local.get $b) (call $int (local.get $i)))))

  (func (export "caml_ba_int64_set") (param $a (ref eq)) (param $i (ref eq))
    (param $v (ref eq)) (result (ref eq))
    (local $b (ref $Int64s))
    (local.set $b (ref.cast (ref $Int64s) (local.get $a)))
    (if (i32.ge_u (call $int (local.get $i)) (array.len (local.get $b)))
      (then (return_call $caml_array_bound_error)))
    (array.set $Int64s (local.get $b) (call $int (local.get $i))
      (struct.get $Int64 0 (ref.cast (ref $Int64) (local.get $v))))
    (global.get $unit))

  (func (export "caml_ba_num_dims") (param (ref eq)) (result (ref eq))
    (ref.i31 (i32.const 1)))

  (func (export "caml_ba_kind") (param (ref eq)) (result (ref eq))
    (ref.i31 (i32.const 7)))

  (func (export "caml_ba_layout") (param (ref eq)) (result (ref eq))
    (ref.i31 (i32.const 0)))

  (data $ba_dim "Bigarray.dim")

  (func (export "caml_ba_dim") (param $a (ref eq)) (param $i (ref eq))
    (result (ref eq))
    (if (call $int (local.get $i))
      (then
        (return_call $caml_invalid_argument
          (array.new_data $String $ba_dim (i32.const 0) (i32.const 12)))))
    (ref.i31 (array.len (ref.cast (ref $Int64s) (local.get $a)))))

  (func (export "caml_ba_fill") (param $a (ref eq)) (param $v (ref eq))
    (result (ref eq))
    (local $b (ref $Int64s))
    (local.set $b (ref.cast (ref $Int64s) (local.get $a)))
    (array.fill $Int64s (local.get $b) (i32.const 0)
      (struct.get $Int64 0 (ref.cast (ref $Int64) (local.get $v)))
      (array.len (local.get $b)))
    (global.get $unit))

  (func (export "caml_ba_blit") (param $src (ref eq)) (param $dst (ref eq))
    (result (ref eq))
    (local $s (ref $Int64s)) (local $d (ref $Int64s))
    (local.set $s (ref.cast (ref $Int64s) (local.get $src)))
    (local.set $d (ref.cast (ref $Int64s) (local.get $dst)))
    (if (i32.ne (array.len (local.get $s)) (array.len (local.get $d)))
      (then
        (return_call $caml_invalid_argument
          (array.new_data $String $blit_dim (i32.const 0)
            (i32.const 33)))))
    (array.copy $Int64s $Int64s (local.get $d) (i32.const 0)
      (local.get $s) (i32.const 0) (array.len (local.get $s)))
    (global.get $unit))

  ;; ======
  ;; Random
  ;; ======

  (func (export "caml_lxm_next_unboxed") (param $state (ref eq)) (result i64)
    (local $st (ref $Int64s)) (local $z i64) (local $q0 i64) (local $q1 i64)
    (local.set $st (ref.cast (ref $Int64s) (local.get $state)))
    (local.set $q0 (array.get $Int64s (local.get $st) (i32.const 2)))
    (local.set $q1 (array.get $Int64s (local.get $st) (i32.const 3)))
    (local.set $z
      (i64.add (array.get $Int64s (local.get $st) (i32.const 1))
        (local.get $q0)))
    (local.set $z
      (i64.mul
        (i64.xor (local.get $z) (i64.shr_u (local.get $z) (i64.const 32)))
        (i64.const 0xdaba0b6eb09322e3)))
    (local.set $z
      (i64.mul
        (i64.xor (local.get $z) (i64.shr_u (local.get $z) (i64.const 32)))
        (i64.const 0xdaba0b6eb09322e3)))
    (array.set $Int64s (local.get $st) (i32.const 1)
      (i64.add
        (i64.mul (array.get $Int64s (local.get $st) (i32.const 1))
          (i64.const 0xd1342543de82ef95))
        (array.get $Int64s (local.get $st) (i32.const 0))))
    (local.set $q1 (i64.xor (local.get $q1) (local.get $q0)))
    (array.set $Int64s (local.get $st) (i32.const 2)
      (i64.xor
        (i64.xor (i64.rotl (local.get $q0) (i64.const 24)) (local.get $q1))
        (i64.shl (local.get $q1) (i64.const 16))))
    (array.set $Int64s (local.get $st) (i32.const 3)
      (i64.rotl (local.get $q1) (i64.const 37)))
    (i64.xor (local.get $z) (i64.shr_u (local.get $z) (i64.const 32))))

  ;; ==
  ;; GC
  ;; ==

  (func (export "caml_ml_gc_ramp_up") (param $f (ref eq)) (result (ref eq))
    (local $v (ref eq)) (local $raised i32)
    (local.set $raised
      (local.set $v (call $callback (local.get $f) (global.get $unit))))
    (if (local.get $raised) (then (return_call $caml_raise (local.get $v))))
    (array.new_fixed $Gen_block 3
      (ref.i31 (i32.const 0)) (local.get $v) (ref.i31 (i32.const 0))))

  (func (export "caml_gc_minor") (export "caml_gc_major")
    (export "caml_gc_full_major") (export "caml_gc_compaction")
    (export "caml_gc_set") (export "caml_gc_major_slice")
    (export "caml_get_minor_free") (export "caml_get_major_bucket")
    (export "caml_get_major_credit") (export "caml_gc_huge_fallback_count")
    (export "caml_eventlog_pause") (export "caml_eventlog_resume")
    (export "caml_ml_gc_ramp_down") (export "caml_final_release")
    (export "caml_ml_debug_info_status")
    (export "caml_sys_const_naked_pointers_checked")
    (param (ref eq)) (result (ref eq))
    (global.get $unit))

  (func (export "caml_memprof_is_sampling") (export "caml_sys_isatty")
    (export "caml_gc_tweak_list_active") (param (ref eq)) (result (ref eq))
    (ref.i31 (i32.const 0)))

  (func (export "caml_gc_minor_words_unboxed") (param (ref eq)) (result f64)
    (f64.const 0))

  (func $zero (result (ref eq)) (struct.new $Float (f64.const 0)))

  (func (export "caml_gc_counters") (param (ref eq)) (result (ref eq))
    (array.new_fixed $Gen_block 4 (ref.i31 (i32.const 0))
      (call $zero) (call $zero) (call $zero)))

  (func (export "caml_gc_stat") (export "caml_gc_quick_stat") (param (ref eq))
    (result (ref eq))
    (local $stat (ref $Gen_block))
    (local.set $stat (call $make_block (ref.i31 (i32.const 0)) (i32.const 17)))
    (array.fill $Gen_block (local.get $stat) (i32.const 1) (call $zero)
      (i32.const 3))
    (local.get $stat))

  (func (export "caml_gc_get") (param (ref eq)) (result (ref eq))
    (array.new_fixed $Gen_block 12 (ref.i31 (i32.const 0))
      (ref.i31 (i32.const 262144)) (ref.i31 (i32.const 15))
      (ref.i31 (i32.const 120)) (ref.i31 (i32.const 0))
      (ref.i31 (i32.const 500)) (ref.i31 (i32.const 1048576))
      (ref.i31 (i32.const 2)) (ref.i31 (i32.const 1))
      (ref.i31 (i32.const 44)) (ref.i31 (i32.const 100))
      (ref.i31 (i32.const 8192))))

  (data $finalise "Gc.finalise")

  (func (export "caml_final_register")
    (export "caml_final_register_called_without_value")
    (param (ref eq)) (param $v (ref eq)) (result (ref eq))
    (if (ref.test (ref i31) (local.get $v))
      (then
        (return_call $caml_invalid_argument
          (array.new_data $String $finalise (i32.const 0) (i32.const 11)))))
    (global.get $unit))

  ;; =================
  ;; Lexers and parsers
  ;; =================

  (func $short (param $table (ref eq)) (param $n i32) (result i32)
    (local $s (ref $String))
    (local.set $s (call $string (local.get $table)))
    (local.set $n (i32.shl (local.get $n) (i32.const 1)))
    (i32.or (array.get_u $String (local.get $s) (local.get $n))
      (i32.shl
        (array.get_s $String (local.get $s)
          (i32.add (local.get $n) (i32.const 1)))
        (i32.const 8))))

  (func $lookup (param $tables (ref eq)) (param $table i32) (param $n i32)
    (result i32)
    (return_call $short (call $field (local.get $tables) (local.get $table))
      (local.get $n)))

  ;; Tables 5 to 8 of a lexer have unsigned entries
  (func $lookup_code (param $tables (ref eq)) (param $table i32) (param $n i32)
    (result i32)
    (i32.and
      (call $lookup (local.get $tables) (local.get $table) (local.get $n))
      (i32.const 0xffff)))

  (func $run_code (param $code (ref eq)) (param $pc i32) (param $mem (ref eq))
    (param $pos i32)
    (local $s (ref $String)) (local $dst i32) (local $src i32)
    (local.set $s (call $string (local.get $code)))
    (loop $next
      (local.set $dst (array.get_u $String (local.get $s) (local.get $pc)))
      (if (i32.eq (local.get $dst) (i32.const 255)) (then (return)))
      (local.set $src
        (array.get_u $String (local.get $s)
          (i32.add (local.get $pc) (i32.const 1))))
      (call $set_element (local.get $mem) (local.get $dst)
        (if (result (ref eq)) (i32.eq (local.get $src) (i32.const 255))
          (then (ref.i31 (local.get $pos)))
          (else (call $element (local.get $mem) (local.get $src)))))
      (local.set $pc (i32.add (local.get $pc) (i32.const 2)))
      (br $next)))

  (data $empty_token "lexing: empty token")

  (func $lex_engine (param $tables (ref eq)) (param $start (ref eq))
    (param $lexbuf (ref eq)) (param $with_mem i32) (result (ref eq))
    (local $state i32) (local $previous i32) (local $base i32)
    (local $action i32) (local $c i32) (local $pc i32)
    (local.set $state (call $int (local.get $start)))
    (if (i32.ge_s (local.get $state) (i32.const 0))
      (then
        (call $set_field (local.get $lexbuf) (i32.const 4)
          (call $field (local.get $lexbuf) (i32.const 5)))
        (call $set_field (local.get $lexbuf) (i32.const 6)
          (call $field (local.get $lexbuf) (i32.const 5)))
        (call $set_int_field (local.get $lexbuf) (i32.const 7)
          (i32.const -1)))
      (else
        (local.set $state (i32.sub (i32.const -1) (local.get $state)))))
    (loop $next
      (local.set $base
        (call $lookup (local.get $tables) (i32.const 0) (local.get $state)))
      (if (i32.lt_s (local.get $base) (i32.const 0))
        (then
          (if (local.get $with_mem)
            (then
              (call $run_code (call $field (local.get $tables) (i32.const 10))
                (call $lookup_code (local.get $tables) (i32.const 5)
                  (local.get $state))
                (call $field (local.get $lexbuf) (i32.const 9))
                (i32.const -1))))
          (return (ref.i31 (i32.sub (i32.const -1) (local.get $base))))))
      (local.set $action
        (call $lookup (local.get $tables) (i32.const 1) (local.get $state)))
      (if (i32.ge_s (local.get $action) (i32.const 0))
        (then
          (if (local.get $with_mem)
            (then
              (call $run_code (call $field (local.get $tables) (i32.const 10))
                (call $lookup_code (local.get $tables) (i32.const 6)
                  (local.get $state))
                (call $field (local.get $lexbuf) (i32.const 9))
                (i32.const -1))))
          (call $set_field (local.get $lexbuf) (i32.const 6)
            (call $field (local.get $lexbuf) (i32.const 5)))
          (call $set_int_field (local.get $lexbuf) (i32.const 7)
            (local.get $action))))
      (if
        (i32.ge_s (call $int_field (local.get $lexbuf) (i32.const 5))
          (call $int_field (local.get $lexbuf) (i32.const 2)))
        (then
          (if (i32.eqz (call $int_field (local.get $lexbuf) (i32.const 8)))
            (then
              (return
                (ref.i31 (i32.sub (i32.const -1) (local.get $state))))))
          (local.set $c (i32.const 256)))
        (else
          (local.set $c
            (array.get_u $String
              (call $string (call $field (local.get $lexbuf) (i32.const 1)))
              (call $int_field (local.get $lexbuf) (i32.const 5))))
          (call $set_int_field (local.get $lexbuf) (i32.const 5)
            (i32.add (call $int_field (local.get $lexbuf) (i32.const 5))
              (i32.const 1)))))
      (local.set $previous (local.get $state))
      (if
        (i32.eq
          (call $lookup (local.get $tables) (i32.const 4)
            (i32.add (local.get $base) (local.get $c)))
          (local.get $state))
        (then
          (local.set $state
            (call $lookup (local.get $tables) (i32.const 3)
              (i32.add (local.get $base) (local.get $c)))))
        (else
          (local.set $state
            (call $lookup (local.get $tables) (i32.const 2)
              (local.get $state)))))
      (if (i32.lt_s (local.get $state) (i32.const 0))
        (then
          (call $set_field (local.get $lexbuf) (i32.const 5)
            (call $field (local.get $lexbuf) (i32.const 6)))
          (if
            (i32.eq (call $int_field (local.get $lexbuf) (i32.const 7))
              (i32.const -1))
            (then
              (return_call $caml_failwith
                (array.new_data $String $empty_token
                  (i32.const 0) (i32.const 19)))))
          (return_call $field (local.get $lexbuf) (i32.const 7))))
      (if (local.get $with_mem)
        (then
          (local.set $base
            (call $lookup_code (local.get $tables) (i32.const 5)
              (local.get $previous)))
          (if
            (i32.eq
              (call $lookup (local.get $tables) (i32.const 9)
                (i32.add (local.get $base) (local.get $c)))
              (local.get $previous))
            (then
              (local.set $pc
                (call $lookup_code (local.get $tables) (i32.const 8)
                  (i32.add (local.get $base) (local.get $c)))))
            (else
              (local.set $pc
                (call $lookup_code (local.get $tables) (i32.const 7)
                  (local.get $previous)))))
          (if (i32.gt_s (local.get $pc) (i32.const 0))
            (then
              (call $run_code (call $field (local.get $tables) (i32.const 10))
                (local.get $pc)
                (call $field (local.get $lexbuf) (i32.const 9))
                (call $int_field (local.get $lexbuf) (i32.const 5)))))))
      (if (i32.eq (local.get $c) (i32.const 256))
        (then
          (call $set_int_field (local.get $lexbuf) (i32.const 8)
            (i32.const 0))))
      (br $next))
    (unreachable))

  (func (export "caml_lex_engine") (param $tables (ref eq))
    (param $start (ref eq)) (param $lexbuf (ref eq)) (result (ref eq))
    (return_call $lex_engine (local.get $tables) (local.get $start)
      (local.get $lexbuf) (i32.const 0)))

  (func (export "caml_new_lex_engine") (param $tables (ref eq))
    (param $start (ref eq)) (param $lexbuf (ref eq)) (result (ref eq))
    (return_call $lex_engine (local.get $tables) (local.get $start)
      (local.get $lexbuf) (i32.const 1)))

  (func (export "caml_set_parser_trace") (param $trace (ref eq))
    (result (ref eq))
    (if (call $int (local.get $trace)) (then (return_call $unsupported)))
    (ref.i31 (i32.const 0)))

  ;; The index of the action for $key in row $n of $table, or -1
  (func $find_action (param $tables (ref eq)) (param $table i32) (param $n i32)
    (param $key i32) (result i32)
    (local $base i32) (local $i i32)
    (local.set $base
      (call $lookup (local.get $tables) (local.get $table) (local.get $n)))
    (local.set $i (i32.add (local.get $base) (local.get $key)))
    (if
      (i32.or (i32.eqz (local.get $base))
        (i32.or (i32.lt_s (local.get $i) (i32.const 0))
          (i32.gt_s (local.get $i)
            (call $int_field (local.get $tables) (i32.const 10)))))
      (then (return (i32.const -1))))
    (select (local.get $i) (i32.const -1)
      (i32.eq
        (call $lookup (local.get $tables) (i32.const 12) (local.get $i))
        (local.get $key))))

  (func (export "caml_parse_engine") (param $tables (ref eq))
    (param $env (ref eq)) (param $cmd (ref eq)) (param $arg (ref eq))
    (result (ref eq))
    (local $state i32) (local $sp i32) (local $errflag i32) (local $n i32)
    (local $m i32) (local $index i32) (local $answer i32) (local $asp i32)
    (local.set $sp (call $int_field (local.get $env) (i32.const 13)))
    (if (call $int (local.get $cmd))
      (then
        (local.set $state (call $int_field (local.get $env) (i32.const 14)))
        (local.set $errflag
          (call $int_field (local.get $env) (i32.const 15)))))
    (block $save
      (block $error
        (block $semantic_action
          (loop $start
            (block $shifted
              (block $reduce
                (block $push
                  (block $shift_recover
                    (block $shift
                      (block $recover
                        (block $test_shift
                          (block $loop
                            (block $semantic_action_computed
                              (block $token_read
                                (br_table $loop $token_read $push
                                  $semantic_action $semantic_action_computed
                                  $recover
                                  (call $int (local.get $cmd))))
                              (if (ref.test (ref i31) (local.get $arg))
                                (then
                                  (call $set_field (local.get $env)
                                    (i32.const 6)
                                    (call $element
                                      (call $field (local.get $tables)
                                        (i32.const 1))
                                      (call $int (local.get $arg))))
                                  (call $set_int_field (local.get $env)
                                    (i32.const 7) (i32.const 0)))
                                (else
                                  (call $set_field (local.get $env)
                                    (i32.const 6)
                                    (call $element
                                      (call $field (local.get $tables)
                                        (i32.const 2))
                                      (call $tag (local.get $arg))))
                                  (call $set_field (local.get $env)
                                    (i32.const 7)
                                    (call $field (local.get $arg)
                                      (i32.const 0)))))
                              (br $test_shift))
                            (call $set_element
                              (call $field (local.get $env) (i32.const 0))
                              (local.get $sp) (ref.i31 (local.get $state)))
                            (call $set_element
                              (call $field (local.get $env) (i32.const 1))
                              (local.get $sp) (local.get $arg))
                            (local.set $asp
                              (call $int_field (local.get $env)
                                (i32.const 10)))
                            (call $set_element
                              (call $field (local.get $env) (i32.const 3))
                              (local.get $sp)
                              (call $element
                                (call $field (local.get $env) (i32.const 3))
                                (local.get $asp)))
                            (if (i32.gt_s (local.get $sp) (local.get $asp))
                              (then
                                (call $set_element
                                  (call $field (local.get $env) (i32.const 2))
                                  (local.get $sp)
                                  (call $element
                                    (call $field (local.get $env)
                                      (i32.const 3))
                                    (local.get $asp))))))
                          (local.set $n
                            (call $lookup (local.get $tables) (i32.const 5)
                              (local.get $state)))
                          (br_if $reduce (local.get $n))
                          (br_if $test_shift
                            (i32.ge_s
                              (call $int_field (local.get $env) (i32.const 6))
                              (i32.const 0)))
                          (local.set $answer (i32.const 0))
                          (br $save))
                        (local.set $index
                          (call $find_action (local.get $tables) (i32.const 7)
                            (local.get $state)
                            (call $int_field (local.get $env) (i32.const 6))))
                        (br_if $shift
                          (i32.ge_s (local.get $index) (i32.const 0)))
                        (local.set $index
                          (call $find_action (local.get $tables) (i32.const 8)
                            (local.get $state)
                            (call $int_field (local.get $env) (i32.const 6))))
                        (if (i32.ge_s (local.get $index) (i32.const 0))
                          (then
                            (local.set $n
                              (call $lookup (local.get $tables) (i32.const 11)
                                (local.get $index)))
                            (br $reduce)))
                        (br_if $recover
                          (i32.gt_s (local.get $errflag) (i32.const 0)))
                        (local.set $answer (i32.const 5))
                        (br $save))
                      (if (i32.lt_s (local.get $errflag) (i32.const 3))
                        (then
                          (local.set $errflag (i32.const 3))
                          (loop $discard
                            (local.set $index
                              (call $find_action (local.get $tables)
                                (i32.const 7)
                                (call $int
                                  (call $element
                                    (call $field (local.get $env)
                                      (i32.const 0))
                                    (local.get $sp)))
                                (i32.const 256)))
                            (br_if $shift_recover
                              (i32.ge_s (local.get $index) (i32.const 0)))
                            (br_if $error
                              (i32.le_s (local.get $sp)
                                (call $int_field (local.get $env)
                                  (i32.const 5))))
                            (local.set $sp
                              (i32.sub (local.get $sp) (i32.const 1)))
                            (br $discard))))
                      (br_if $error
                        (i32.eqz
                          (call $int_field (local.get $env) (i32.const 6))))
                      (call $set_int_field (local.get $env) (i32.const 6)
                        (i32.const -1))
                      (br $shifted))
                    (call $set_int_field (local.get $env) (i32.const 6)
                      (i32.const -1))
                    (if (i32.gt_s (local.get $errflag) (i32.const 0))
                      (then
                        (local.set $errflag
                          (i32.sub (local.get $errflag) (i32.const 1))))))
                  (local.set $state
                    (call $lookup (local.get $tables) (i32.const 11)
                      (local.get $index)))
                  (local.set $sp (i32.add (local.get $sp) (i32.const 1)))
                  (br_if $push
                    (i32.lt_s (local.get $sp)
                      (call $int_field (local.get $env) (i32.const 4))))
                  (local.set $answer (i32.const 2))
                  (br $save))
                (call $set_element
                  (call $field (local.get $env) (i32.const 0))
                  (local.get $sp) (ref.i31 (local.get $state)))
                (call $set_element
                  (call $field (local.get $env) (i32.const 1))
                  (local.get $sp) (call $field (local.get $env) (i32.const 7)))
                (call $set_element
                  (call $field (local.get $env) (i32.const 2))
                  (local.get $sp) (call $field (local.get $env) (i32.const 8)))
                (call $set_element
                  (call $field (local.get $env) (i32.const 3))
                  (local.get $sp) (call $field (local.get $env) (i32.const 9)))
                (br $shifted))
              (local.set $m
                (call $lookup (local.get $tables) (i32.const 4)
                  (local.get $n)))
              (call $set_int_field (local.get $env) (i32.const 10)
                (local.get $sp))
              (call $set_int_field (local.get $env) (i32.const 12)
                (local.get $n))
              (call $set_int_field (local.get $env) (i32.const 11)
                (local.get $m))
              (local.set $sp
                (i32.add (i32.sub (local.get $sp) (local.get $m))
                  (i32.const 1)))
              (local.set $m
                (call $lookup (local.get $tables) (i32.const 3)
                  (local.get $n)))
              (local.set $index
                (call $find_action (local.get $tables) (i32.const 9)
                  (local.get $m)
                  (call $int
                    (call $element
                      (call $field (local.get $env) (i32.const 0))
                      (i32.sub (local.get $sp) (i32.const 1))))))
              (if (i32.ge_s (local.get $index) (i32.const 0))
                (then
                  (local.set $state
                    (call $lookup (local.get $tables) (i32.const 11)
                      (local.get $index))))
                (else
                  (local.set $state
                    (call $lookup (local.get $tables) (i32.const 6)
                      (local.get $m)))))
              (br_if $semantic_action
                (i32.lt_s (local.get $sp)
                  (call $int_field (local.get $env) (i32.const 4))))
              (local.set $answer (i32.const 3))
              (br $save))
            (local.set $cmd (ref.i31 (i32.const 0)))
            (br $start)))
        (local.set $answer (i32.const 4))
        (br $save))
      (return (ref.i31 (i32.const 1))))
    (call $set_int_field (local.get $env) (i32.const 13) (local.get $sp))
    (call $set_int_field (local.get $env) (i32.const 14) (local.get $state))
    (call $set_int_field (local.get $env) (i32.const 15) (local.get $errflag))
    (ref.i31 (local.get $answer)))
)
