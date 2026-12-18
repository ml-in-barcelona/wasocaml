external obj_tag : 'a -> int = "caml_obj_tag"
external dup : 'a -> 'a = "caml_obj_dup"
external mk64 : int -> int64_u -> int64_u array = "%makearray_dynamic"
external get64 : int64_u array -> int -> int64_u = "%array_safe_get"
external set64 : int64_u array -> int -> int64_u -> unit = "%array_safe_set"
external i64_of_int : int -> int64_u = "%int64#_of_int"
external int_of_i64 : int64_u -> int = "%int_of_int64#"
external mkf : int -> float# -> float# array = "%makearray_dynamic"
external getf : float# array -> int -> float# = "%array_safe_get"
external setf : float# array -> int -> float# -> unit = "%array_safe_set"
external mk32 : int -> int32_u -> int32_u array = "%makearray_dynamic"
external get32 : int32_u array -> int -> int32_u = "%array_safe_get"
external set32 : int32_u array -> int -> int32_u -> unit = "%array_safe_set"
external i32_of_int : int -> int32_u = "%int32#_of_int"
external int_of_i32 : int32_u -> int = "%int_of_int32#"
external mks : int -> float32_u -> float32_u array = "%makearray_dynamic"
external gets : float32_u array -> int -> float32_u = "%array_safe_get"
external sets : float32_u array -> int -> float32_u -> unit = "%array_safe_set"
external s_of_int : int -> float32_u = "%float32#_of_int"
external int_of_s : float32_u -> int = "%int_of_float32#"
external mk8 : int -> int8# -> int8# array = "%makearray_dynamic"
external get8 : int8# array -> int -> int8# = "%array_safe_get"
external set8 : int8# array -> int -> int8# -> unit = "%array_safe_set"
external i8 : int -> int8# = "%int8#_of_int"
external of_i8 : int8# -> int = "%int_of_int8#"
external mk16 : int -> int16# -> int16# array = "%makearray_dynamic"
external get16 : int16# array -> int -> int16# = "%array_safe_get"
external set16 : int16# array -> int -> int16# -> unit = "%array_safe_set"
external i16 : int -> int16# = "%int16#_of_int"
external of_i16 : int16# -> int = "%int_of_int16#"
external mkn : int -> nativeint_u -> nativeint_u array = "%makearray_dynamic"
external getn : nativeint_u array -> int -> nativeint_u = "%array_safe_get"
external setn : nativeint_u array -> int -> nativeint_u -> unit = "%array_safe_set"
external n_of_int : int -> nativeint_u = "%nativeint#_of_int"
external int_of_n : nativeint_u -> int = "%int_of_nativeint#"
external mki : int -> int# -> int# array = "%makearray_dynamic"
external geti : int# array -> int -> int# = "%array_safe_get"
external seti : int# array -> int -> int# -> unit = "%array_safe_set"
external untag : int -> int# = "%int#_of_int"
external tag : int# -> int = "%int_of_int#"
external mkv : int -> int64x2# array = "%makearray_dynamic_uninit"
external lenv : int64x2# array -> int = "%array_length"
let () =
  let n = arg () in
  for len = n to n + 3 do
    let a = mk64 len (i64_of_int 5) in
    let b = dup a in
    if 0 < len then set64 a 0 (i64_of_int 9);
    print_int (obj_tag a); print_int (obj_tag b);
    if 0 < len then print_int (int_of_i64 (get64 b 0));
    let a = mkf len #1.5 in
    let b = dup a in
    if 0 < len then setf a 0 #9.5;
    print_int (obj_tag a); print_int (obj_tag b);
    if 0 < len then print_float (box (getf b 0));
    let a = mk32 len (i32_of_int 5) in
    let b = dup a in
    if 0 < len then set32 a 0 (i32_of_int 9);
    print_int (obj_tag a); print_int (obj_tag b);
    if 0 < len then print_int (int_of_i32 (get32 b 0));
    let a = mks len (s_of_int 5) in
    let b = dup a in
    if 0 < len then sets a 0 (s_of_int 9);
    print_int (obj_tag a); print_int (obj_tag b);
    if 0 < len then print_int (int_of_s (gets b 0));
    let a = mk8 len (i8 5) in
    let b = dup a in
    if 0 < len then set8 a 0 (i8 9);
    print_int (obj_tag a); print_int (obj_tag b);
    if 0 < len then print_int (of_i8 (get8 b 0));
    let a = mk16 len (i16 5) in
    let b = dup a in
    if 0 < len then set16 a 0 (i16 9);
    print_int (obj_tag a); print_int (obj_tag b);
    if 0 < len then print_int (of_i16 (get16 b 0));
    let a = mkn len (n_of_int 5) in
    let b = dup a in
    if 0 < len then setn a 0 (n_of_int 9);
    print_int (obj_tag a); print_int (obj_tag b);
    if 0 < len then print_int (int_of_n (getn b 0));
    let a = mki len (untag 5) in
    let b = dup a in
    if 0 < len then seti a 0 (untag 9);
    print_int (obj_tag a); print_int (obj_tag b);
    if 0 < len then print_int (tag (geti b 0));
    let a = mkv len in
    let b = dup a in
    print_int (obj_tag a); print_int (obj_tag b); print_int (lenv b)
  done
