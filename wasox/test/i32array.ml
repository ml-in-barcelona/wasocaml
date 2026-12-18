external magic : 'a -> 'b = "%identity"
external glen : 'a array -> int = "%array_length"
external i32_of_int : int -> int32 = "%int32_of_int"
external int_of_i32 : int32 -> int = "%int32_to_int"
external unbox32 : int32 -> int32_u = "%unbox_int32"
external box32 : int32_u -> int32 = "%box_int32"
external n_of_int : int -> nativeint = "%nativeint_of_int"
external int_of_n : nativeint -> int = "%nativeint_to_int"
external unboxn : nativeint -> nativeint_u = "%unbox_nativeint"
external boxn : nativeint_u -> nativeint = "%box_nativeint"
external make32 : int -> int32_u -> int32_u array = "%makearray_dynamic"
external uninit32 : int -> int32_u array = "%makearray_dynamic_uninit"
external len32 : int32_u array -> int = "%array_length"
external get32 : int32_u array -> int -> int32_u = "%array_safe_get"
external set32 : int32_u array -> int -> int32_u -> unit = "%array_safe_set"
external uget32 : int32_u array -> int -> int32_u = "%array_unsafe_get"
external maken : int -> nativeint_u -> nativeint_u array = "%makearray_dynamic"
external lenn : nativeint_u array -> int = "%array_length"
external getn : nativeint_u array -> int -> nativeint_u = "%array_safe_get"
external setn : nativeint_u array -> int -> nativeint_u -> unit = "%array_safe_set"
type v = T0 of int | T1 of int | T2 of int | T3 of int | T4 of int | T5 of int
       | T6 of int | T7 of int | T8 of int | T9 of int | T10 of int
let[@inline never] tag (x : v) =
  match x with
  | T0 _ -> 0 | T1 _ -> 1 | T2 _ -> 2 | T3 _ -> 3 | T4 _ -> 4 | T5 _ -> 5
  | T6 _ -> 6 | T7 _ -> 7 | T8 _ -> 8 | T9 _ -> 9 | T10 _ -> 10
let[@inline never] gl (a : 'a array) = glen a
let[@inline never] show32 (a : int32_u array) =
  let n = len32 a in
  print_int n; print_int (tag (magic a)); print_int (gl (magic a));
  let s = { c = 0 } in
  for i = 0 to n - 1 do s.c <- s.c + int_of_i32 (box32 (get32 a i)) done;
  print_int s.c
let[@inline never] fill32 (a : int32_u array) =
  for i = 0 to len32 a - 1 do set32 a i (unbox32 (i32_of_int (i * 3 - 7))) done
let[@inline never] shown (a : nativeint_u array) =
  let n = lenn a in
  print_int n; print_int (tag (magic a)); print_int (gl (magic a));
  let s = { c = 0 } in
  for i = 0 to n - 1 do s.c <- s.c + int_of_n (boxn (getn a i)) done;
  print_int s.c
let () =
  let m = arg () in
  let x = unbox32 (i32_of_int m) in
  show32 [||];
  show32 [| x |];
  show32 [| x; #2l |];
  show32 [| #5l; x; -#9l |];
  for n = 0 to 5 do
    let a = make32 n (unbox32 (i32_of_int (n + 40))) in
    show32 a; fill32 a; show32 a;
    let u = uninit32 n in
    fill32 u; show32 u
  done;
  let big = make32 (m * 37 + 1) x in
  fill32 big; show32 big;
  let s = { c = 0 } in
  for i = 0 to len32 big - 1 do s.c <- s.c + int_of_i32 (box32 (uget32 big i)) done;
  print_int s.c;
  for n = 0 to 3 do
    let a = maken n (unboxn (n_of_int (n - m))) in
    shown a;
    for i = 0 to n - 1 do setn a i (unboxn (n_of_int (i * 1000))) done;
    shown a
  done;
  shown [| unboxn (n_of_int m); unboxn (n_of_int 4) |]
