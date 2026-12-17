external i8 : int -> int8# = "%int8#_of_int"
external of_i8 : int8# -> int = "%int_of_int8#"
external i16 : int -> int16# = "%int16#_of_int"
external of_i16 : int16# -> int = "%int_of_int16#"
external untag : int -> int# = "%int#_of_int"
external tag : int# -> int = "%int_of_int#"
external box32 : int32_u -> int32 = "%box_int32"
external unbox32 : int32 -> int32_u = "%unbox_int32"
external add32 : int32 -> int32 -> int32 = "%int32_add"
external i32_of_int : int -> int32 = "%int32_of_int"
external int_of_i32 : int32 -> int = "%int32_to_int"
external box64 : int64_u -> int64 = "%box_int64"
external unbox64 : int64 -> int64_u = "%unbox_int64"
external mul64 : int64 -> int64 -> int64 = "%int64_mul"
external int_of_i64 : int64 -> int = "%int64_to_int"
external boxn : nativeint_u -> nativeint = "%box_nativeint"
external unboxn : nativeint -> nativeint_u = "%unbox_nativeint"
external subn : nativeint -> nativeint -> nativeint = "%nativeint_sub"
external n_of_int : int -> nativeint = "%nativeint_of_int"
external int_of_n : nativeint -> int = "%nativeint_to_int"
external boxs : float32_u -> float32 = "%box_float32"
external unboxs : float32 -> float32_u = "%unbox_float32"
external adds : float32 -> float32 -> float32 = "%addfloat32"
external s_of_int : int -> float32 = "%float32ofint"
external int_of_s : float32 -> int = "%intoffloat32"
type t =
  { mutable id : int; mutable boxed : float;
    mutable f : float#; mutable s : float32_u; mutable b : int8#; mutable h : int16#;
    mutable w : int32_u; mutable l : int64_u; mutable z : nativeint_u; mutable n : int# }
let[@inline never] step r i =
  r.id <- r.id + i;
  r.boxed <- r.boxed +. 0.5;
  r.f <- unbox (box r.f *. 1.5);
  r.s <- unboxs (adds (boxs r.s) (s_of_int 3));
  r.b <- i8 (of_i8 r.b + 7);
  r.h <- i16 (of_i16 r.h + 1000);
  r.w <- unbox32 (add32 (box32 r.w) (i32_of_int 100_000_000));
  r.l <- unbox64 (mul64 (box64 r.l) 3L);
  r.z <- unboxn (subn (boxn r.z) (n_of_int i));
  r.n <- untag (tag r.n * 2 + 1)
let () =
  let n = arg () in
  let r = { id = 0; boxed = 0.; f = #1.0; s = unboxs (s_of_int 1); b = i8 0; h = i16 0;
            w = unbox32 (i32_of_int 0); l = unbox64 1L; z = unboxn (n_of_int 0); n = untag 0 } in
  for i = 1 to n do step r i done;
  print_int r.id; print_float r.boxed; print_float (box r.f); print_int (int_of_s (boxs r.s));
  print_int (of_i8 r.b); print_int (of_i16 r.h); print_int (int_of_i32 (box32 r.w));
  print_int (int_of_i64 (box64 r.l)); print_int (int_of_n (boxn r.z)); print_int (tag r.n)
