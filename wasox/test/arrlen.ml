external magic : 'a -> 'b = "%identity"
external length : 'a array -> int = "%array_length"
external imake : int -> int64_u -> int64_u array = "%makearray_dynamic"
external nmake : int -> int# -> int# array = "%makearray_dynamic"
external unbox64 : int64 -> int64_u = "%unbox_int64"
external untag : int -> int# = "%int#_of_int"
let[@inline never] len (a : 'a array) = length a
let () =
  let n = arg () in
  let i64 = imake n (unbox64 7L) in
  print_int (len (magic i64));
  let ni = nmake (n + 1) (untag 3) in
  print_int (len (magic ni))

