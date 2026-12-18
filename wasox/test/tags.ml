external magic : 'a -> 'b = "%identity"
external length : 'a array -> int = "%array_length"
external imake : int -> int64_u -> int64_u array = "%makearray_dynamic"
external nmake : int -> int# -> int# array = "%makearray_dynamic"
external unbox64 : int64 -> int64_u = "%unbox_int64"
external untag : int -> int# = "%int#_of_int"
type v = T0 of int | T1 of int | T2 of int | T3 of int | T4 of int | T5 of int
       | T6 of int | T7 of int | T8 of int | T9 of int | T10 of int
let[@inline never] tag (x : v) =
  match x with
  | T0 _ -> 0 | T1 _ -> 1 | T2 _ -> 2 | T3 _ -> 3 | T4 _ -> 4 | T5 _ -> 5
  | T6 _ -> 6 | T7 _ -> 7 | T8 _ -> 8 | T9 _ -> 9 | T10 _ -> 10
let[@inline never] len (a : 'a array) = length a
let () =
  let n = arg () in
  let i64 = imake n (unbox64 7L) in
  print_int (tag (magic i64));
  print_int (len (magic i64));
  let ni = nmake (n + 1) (untag 3) in
  print_int (tag (magic ni));
  print_int (len (magic ni));
  print_int (tag (magic (T7 n)))
