external fmake : int -> float# -> float# array = "%makearray_dynamic"
external fget : float# array -> int -> float# = "%array_unsafe_get"
external fset : float# array -> int -> float# -> unit = "%array_unsafe_set"
let[@inline never] step (v : float#) = unbox (box v *. 0.999 +. 0.5)
let[@inline never] adder (k : float#) = fun (acc : float r) (v : float) -> acc.c <- acc.c +. v *. box k
let init n =
  let a = fmake n #0. in
  for i = 0 to n - 1 do fset a i (unbox (float_of_int i)) done;
  a
