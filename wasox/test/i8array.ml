external magic : 'a -> 'b = "%identity"
external glen : 'a array -> int = "%array_length"
external i8 : int -> int8# = "%int8#_of_int"
external of_i8 : int8# -> int = "%int_of_int8#"
external i16 : int -> int16# = "%int16#_of_int"
external of_i16 : int16# -> int = "%int_of_int16#"
external make8 : int -> int8# -> int8# array = "%makearray_dynamic"
external uninit8 : int -> int8# array = "%makearray_dynamic_uninit"
external len8 : int8# array -> int = "%array_length"
external get8 : int8# array -> int -> int8# = "%array_safe_get"
external set8 : int8# array -> int -> int8# -> unit = "%array_safe_set"
external make16 : int -> int16# -> int16# array = "%makearray_dynamic"
external uninit16 : int -> int16# array = "%makearray_dynamic_uninit"
external len16 : int16# array -> int = "%array_length"
external get16 : int16# array -> int -> int16# = "%array_safe_get"
external set16 : int16# array -> int -> int16# -> unit = "%array_safe_set"
type v = T0 of int | T1 of int | T2 of int | T3 of int | T4 of int | T5 of int
       | T6 of int | T7 of int | T8 of int | T9 of int | T10 of int
let[@inline never] tag (x : v) =
  match x with
  | T0 _ -> 0 | T1 _ -> 1 | T2 _ -> 2 | T3 _ -> 3 | T4 _ -> 4 | T5 _ -> 5
  | T6 _ -> 6 | T7 _ -> 7 | T8 _ -> 8 | T9 _ -> 9 | T10 _ -> 10
let[@inline never] gl (a : 'a array) = glen a
let[@inline never] show8 (a : int8# array) =
  let n = len8 a in
  print_int n; print_int (tag (magic a)); print_int (gl (magic a));
  let s = { c = 0 } in
  for i = 0 to n - 1 do s.c <- s.c + of_i8 (get8 a i) done;
  print_int s.c
let[@inline never] show16 (a : int16# array) =
  let n = len16 a in
  print_int n; print_int (tag (magic a)); print_int (gl (magic a));
  let s = { c = 0 } in
  for i = 0 to n - 1 do s.c <- s.c + of_i16 (get16 a i) done;
  print_int s.c
let () =
  let m = arg () in
  show8 [| i8 m; i8 (-3); i8 200 |];
  show16 [| i16 m; i16 (-3); i16 70000 |];
  for n = 0 to 17 do
    let a = make8 n (i8 (n - m)) in
    show8 a;
    for i = 0 to n - 1 do set8 a i (i8 (i * 37 - 100)) done;
    show8 a;
    let u = uninit8 n in
    for i = 0 to n - 1 do set8 u i (i8 i) done;
    show8 u;
    let b = make16 n (i16 (n * 1000 - m)) in
    show16 b;
    for i = 0 to n - 1 do set16 b i (i16 (i * 5000 - 30000)) done;
    show16 b;
    let w = uninit16 n in
    for i = 0 to n - 1 do set16 w i (i16 i) done;
    show16 w
  done
