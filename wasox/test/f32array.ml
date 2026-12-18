external magic : 'a -> 'b = "%identity"
external glen : 'a array -> int = "%array_length"
external s_of_int : int -> float32 = "%float32ofint"
external int_of_s : float32 -> int = "%intoffloat32"
external unboxs : float32 -> float32_u = "%unbox_float32"
external boxs : float32_u -> float32 = "%box_float32"
external make : int -> float32_u -> float32_u array = "%makearray_dynamic"
external uninit : int -> float32_u array = "%makearray_dynamic_uninit"
external len : float32_u array -> int = "%array_length"
external get : float32_u array -> int -> float32_u = "%array_safe_get"
external set : float32_u array -> int -> float32_u -> unit = "%array_safe_set"
external uget : float32_u array -> int -> float32_u = "%array_unsafe_get"
type v = T0 of int | T1 of int | T2 of int | T3 of int | T4 of int | T5 of int
       | T6 of int | T7 of int | T8 of int | T9 of int | T10 of int
let[@inline never] tag (x : v) =
  match x with
  | T0 _ -> 0 | T1 _ -> 1 | T2 _ -> 2 | T3 _ -> 3 | T4 _ -> 4 | T5 _ -> 5
  | T6 _ -> 6 | T7 _ -> 7 | T8 _ -> 8 | T9 _ -> 9 | T10 _ -> 10
let[@inline never] gl (a : 'a array) = glen a
let[@inline never] show (a : float32_u array) =
  let n = len a in
  print_int n; print_int (tag (magic a)); print_int (gl (magic a));
  let s = { c = 0 } in
  for i = 0 to n - 1 do s.c <- s.c + int_of_s (boxs (get a i)) done;
  print_int s.c
let[@inline never] fill (a : float32_u array) =
  for i = 0 to len a - 1 do set a i (unboxs (s_of_int (i * 3 - 7))) done
let () =
  let m = arg () in
  let x = unboxs (s_of_int m) in
  show [||];
  show [| x |];
  show [| x; #2.s |];
  show [| #5.s; x; -#9.s |];
  for n = 0 to 5 do
    let a = make n (unboxs (s_of_int (n + 40))) in
    show a; fill a; show a;
    let u = uninit n in
    fill u; show u
  done;
  let big = make (m * 37 + 1) x in
  fill big; show big;
  let s = { c = 0 } in
  for i = 0 to len big - 1 do s.c <- s.c + int_of_s (boxs (uget big i)) done;
  print_int s.c
