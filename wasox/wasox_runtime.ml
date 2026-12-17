let provided =
  [ "caml_make_vect"; "caml_make_unboxed_float64_vect"; "caml_make_unboxed_int64_vect" ]

let types =
  {|  (type $mixed (sub (struct (field i32))))
  (rec
    (type $block (array (mut eqref)))
    (type $bytes (array (mut i8)))
    (type $float (struct (field f64)))
    (type $float32 (struct (field f32)))
    (type $int32 (struct (field i32)))
    (type $int64 (struct (field i64)))
    (type $nativeint (struct (field i64)))
    (type $vec128 (struct (field v128)))
    (type $large (struct (field i64)))
    (type $float_array (array (mut f64)))
    (type $float32_array (array (mut f32)))
    (type $int_array (array (mut i64)))
    (type $int64_array (array (mut i64)))
    (type $int32_array (array (mut i32)))
    (type $vec128_array (array (mut v128)))
    (type $closure (struct)))
|}

let imports = ""

let funcs =
  {|  (func $norm63 (param $x i64) (result i64)
    (i64.shr_s (i64.shl (local.get $x) (i64.const 1)) (i64.const 1)))
  (func $box_int (param $x i64) (result eqref)
    (if (result eqref)
      (i64.lt_u (i64.add (local.get $x) (i64.const 0x40000000)) (i64.const 0x80000000))
      (then (ref.i31 (i32.wrap_i64 (local.get $x))))
      (else (struct.new $large (local.get $x)))))
  (func $unbox_int (param $x eqref) (result i64)
    (if (result i64) (ref.test (ref i31) (local.get $x))
      (then (i64.extend_i32_s (i31.get_s (ref.cast (ref i31) (local.get $x)))))
      (else (struct.get $large 0 (ref.cast (ref $large) (local.get $x))))))
  (func $is_int (param $x eqref) (result i32)
    (i32.or (ref.test (ref i31) (local.get $x)) (ref.test (ref $large) (local.get $x))))
  (func $phys_equal (param $a eqref) (param $b eqref) (result i32)
    (if (result i32) (ref.eq (local.get $a) (local.get $b))
      (then (i32.const 1))
      (else
        (if (result i32)
          (i32.and (ref.test (ref $large) (local.get $a)) (ref.test (ref $large) (local.get $b)))
          (then
            (i64.eq (struct.get $large 0 (ref.cast (ref $large) (local.get $a)))
                    (struct.get $large 0 (ref.cast (ref $large) (local.get $b)))))
          (else (i32.const 0))))))
  (func $get_tag (param $x eqref) (result i32)
    (if (ref.test (ref $block) (local.get $x))
      (then
        (return
          (i31.get_u
            (ref.cast (ref i31)
              (array.get $block (ref.cast (ref $block) (local.get $x)) (i32.const 0)))))))
    (if (ref.test (ref $mixed) (local.get $x))
      (then (return (struct.get $mixed 0 (ref.cast (ref $mixed) (local.get $x))))))
    (if (ref.test (ref $float) (local.get $x)) (then (return (i32.const 253))))
    (if (ref.test (ref $float_array) (local.get $x)) (then (return (i32.const 254))))
    (if (ref.test (ref $bytes) (local.get $x)) (then (return (i32.const 252))))
    (i32.const 255))
  (func $array_length (param $x eqref) (result i64)
    (if (result i64) (ref.test (ref $float_array) (local.get $x))
      (then (i64.extend_i32_u (array.len (ref.cast (ref $float_array) (local.get $x)))))
      (else
        (i64.extend_i32_u
          (i32.sub (array.len (ref.cast (ref $block) (local.get $x))) (i32.const 1))))))
  (func $caml_make_vect (param $len eqref) (param $init eqref) (result eqref)
    (local $n i32) (local $a (ref $block))
    (local.set $n (i32.wrap_i64 (call $unbox_int (local.get $len))))
    (if (ref.test (ref $float) (local.get $init))
      (then
        (return
          (array.new $float_array
            (struct.get $float 0 (ref.cast (ref $float) (local.get $init)))
            (local.get $n)))))
    (local.set $a
      (array.new $block (local.get $init) (i32.add (local.get $n) (i32.const 1))))
    (array.set $block (local.get $a) (i32.const 0) (ref.i31 (i32.const 0)))
    (local.get $a))
  (func $caml_make_unboxed_float64_vect (param $len eqref) (result eqref)
    (array.new_default $float_array (i32.wrap_i64 (call $unbox_int (local.get $len)))))
  (func $caml_make_unboxed_int64_vect (param $len eqref) (result eqref)
    (array.new_default $int64_array (i32.wrap_i64 (call $unbox_int (local.get $len)))))
  (func $raise_unsupported (unreachable))
|}
