let provided =
  [ "caml_make_vect"; "caml_make_unboxed_float64_vect"; "caml_make_unboxed_int64_vect";
    "caml_fresh_oo_id"; "caml_make_untagged_int_vect"; "caml_make_unboxed_nativeint_vect";
    "caml_make_unboxed_int32_vect"; "caml_make_unboxed_float32_vect";
    "caml_make_untagged_int16_vect"; "caml_make_untagged_int8_vect";
    "caml_make_unboxed_vec128_vect" ]

let i32_results =
  [ "caml_compare"; "caml_equal"; "caml_notequal"; "caml_lessthan"; "caml_lessequal";
    "caml_greaterthan"; "caml_greaterequal" ]

let padded =
  [ "$int8_array", 8, 16, "caml_make_untagged_int8_vect";
    "$int16_array", 4, 12, "caml_make_untagged_int16_vect";
    "$int32_array", 2, 2, "caml_make_unboxed_int32_vect";
    "$float32_array", 2, 4, "caml_make_unboxed_float32_vect" ]

let pad_of ty =
  if ty = "$float32_array" then "f32.reinterpret_i32", "i32.reinterpret_f32" else "", ""

let types =
  {|  (type $block (array (mut (ref eq))))
  (type $bytes (array (mut i8)))
  (type $float (struct (field f64)))
  (type $float_array (array (mut f64)))
  (type $large (struct (field i64)))
  (type $compare (func (param (ref eq)) (param (ref eq)) (param i32) (result i32)))
  (type $hash (func (param (ref eq)) (result i32)))
  (type $fixed_length (struct (field i32) (field i32)))
  (type $serialize (func (param (ref eq)) (param (ref eq)) (result i32) (result i32)))
  (type $deserialize (func (param (ref eq)) (result (ref eq)) (result i32)))
  (type $dup (func (param (ref eq)) (result (ref eq))))
  (type $custom_operations
    (struct (field (ref $bytes)) (field (ref null $compare)) (field (ref null $compare))
      (field (ref null $hash)) (field (ref null $fixed_length)) (field (ref null $serialize))
      (field (ref null $deserialize)) (field (ref null $dup))))
  (type $custom (sub (struct (field (ref $custom_operations)))))
  (type $int32 (sub final $custom (struct (field (ref $custom_operations)) (field i32))))
  (type $int64 (sub final $custom (struct (field (ref $custom_operations)) (field i64))))
  (type $float32 (sub final $custom (struct (field (ref $custom_operations)) (field f32))))
  (type $apply1 (func (param eqref eqref) (result eqref eqref)))
  (rec
    (type $mixed (sub (struct (field i32))))
    (type $vec128 (struct (field v128)))
    (type $float32_array (array (mut f32)))
    (type $int_array (array (mut i64)))
    (type $int64_array (array (mut i64)))
    (type $int32_array (array (mut i32)))
    (type $int16_array (array (mut i32)))
    (type $int8_array (array (mut i32)))
    (type $nativeint_array (array (mut i64)))
    (type $vec128_array (array (mut v128)))
    (type $closure (sub (struct (field (ref $apply1)))))
    (type $pap (sub final $closure
      (struct (field (ref $apply1)) (field (ref $closure)) (field (ref $block))))))
|}

let imports = ""

let funcs =
  {|  (func $box_int (param $x i64) (result eqref)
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
    (if (ref.test (ref $bytes) (local.get $x)) (then (return (i32.const 252))))
    (if (ref.test (ref $closure) (local.get $x)) (then (return (i32.const 247))))
|}
  ^ String.concat ""
      (List.map
         (fun (ty, _, zero, _) ->
           Printf.sprintf
             {|    (if (ref.test (ref %s) (local.get $x))
      (then
        (return
          (if (result i32)
            (i32.eq (array.len (ref.cast (ref %s) (local.get $x))) (i32.const 1))
            (then (i32.const 0))
            (else (i32.add (i32.const %d) (call %s_pad (ref.cast (ref %s) (local.get $x)))))))))
|}
             ty ty zero ty ty)
         padded)
  ^ {|    (if (ref.test (ref array) (local.get $x))
      (then (if (i32.eqz (array.len (ref.cast (ref array) (local.get $x))))
        (then (return (i32.const 0))))))
    (if (ref.test (ref $float_array) (local.get $x)) (then (return (i32.const 254))))
    (if (ref.test (ref $int64_array) (local.get $x)) (then (return (i32.const 1))))
    (if (ref.test (ref $nativeint_array) (local.get $x)) (then (return (i32.const 9))))
    (if (ref.test (ref $vec128_array) (local.get $x)) (then (return (i32.const 6))))
    (if (ref.test (ref $int_array) (local.get $x)) (then (return (i32.const 10))))
    (i32.const 255))
  (func $array_length (param $x eqref) (result i64)
    (if (ref.test (ref $block) (local.get $x))
      (then
        (return
          (i64.extend_i32_u
            (i32.sub (array.len (ref.cast (ref $block) (local.get $x))) (i32.const 1))))))
|}
  ^ String.concat ""
      (List.map
         (fun (ty, width, _, _) ->
           Printf.sprintf
             {|    (if (ref.test (ref %s) (local.get $x))
      (then
        (return
          (i64.extend_i32_u
            (i32.div_u
              (i32.sub (array.len (ref.cast (ref %s) (local.get $x))) (i32.const 1))
              (i32.const %d))))))
|}
             ty ty width)
         padded)
  ^ {|    (i64.extend_i32_u (array.len (ref.cast (ref array) (local.get $x)))))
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
      (array.new $block (ref.as_non_null (local.get $init)) (i32.add (local.get $n) (i32.const 1))))
    (array.set $block (local.get $a) (i32.const 0) (ref.i31 (i32.const 0)))
    (local.get $a))
  (func $caml_make_unboxed_float64_vect (param $len eqref) (result eqref)
    (array.new_default $float_array (i32.wrap_i64 (call $unbox_int (local.get $len)))))
  (func $caml_make_unboxed_int64_vect (param $len eqref) (result eqref)
    (array.new_default $int64_array (i32.wrap_i64 (call $unbox_int (local.get $len)))))
  (func $caml_make_untagged_int_vect (param $len eqref) (result eqref)
    (array.new_default $int_array (i32.wrap_i64 (call $unbox_int (local.get $len)))))
  (func $caml_make_unboxed_nativeint_vect (param $len eqref) (result eqref)
    (array.new_default $nativeint_array (i32.wrap_i64 (call $unbox_int (local.get $len)))))
  (func $caml_make_unboxed_vec128_vect (param $len eqref) (result eqref)
    (array.new_default $vec128_array (i32.wrap_i64 (call $unbox_int (local.get $len)))))
|}
  ^ String.concat ""
      (List.map
         (fun (ty, width, _, make) ->
           let to_elt, of_elt = pad_of ty in
           Printf.sprintf
             {|  (func %s_pad (param $a (ref %s)) (result i32)
    (array.get %s (local.get $a) (i32.sub (array.len (local.get $a)) (i32.const 1)))
    %s)
  (func %s_length (param $a (ref %s)) (result i32)
    (i32.sub (i32.sub (array.len (local.get $a)) (i32.const 1)) (call %s_pad (local.get $a))))
  (func $%s (param $len eqref) (result eqref)
    (local $n i32) (local $p i32) (local $a (ref %s))
    (local.set $n (i32.wrap_i64 (call $unbox_int (local.get $len))))
    (local.set $p (i32.and (i32.sub (i32.const 0) (local.get $n)) (i32.const %d)))
    (local.set $a
      (array.new_default %s (i32.add (i32.add (local.get $n) (local.get $p)) (i32.const 1))))
    (local.get $a) (i32.add (local.get $n) (local.get $p)) (local.get $p) %s
    (array.set %s)
    (local.get $a))
|}
             ty ty ty of_elt ty ty ty make ty (width - 1) ty to_elt ty)
         padded)
  ^ {|

  (func $closure_deleted (type $apply1) (unreachable))
  (global $oo_id (mut i32) (i32.const 0))
  (func $caml_fresh_oo_id (param eqref) (result eqref)
    (global.set $oo_id (i32.add (global.get $oo_id) (i32.const 1)))
    (ref.i31 (global.get $oo_id)))
|}

let tag_module = "(module\n" ^ types ^ imports ^ funcs ^ "  (export \"get_tag\" (func $get_tag)))\n"
