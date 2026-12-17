external fmake : int -> float# -> float# array = "%makearray_dynamic"
external fget : float# array -> int -> float# = "%array_unsafe_get"
external fset : float# array -> int -> float# -> unit = "%array_unsafe_set"
let () =
  let n = arg () in
  let rounds = 200_000_000 / n in
  let a = fmake n #0. in
  for i = 0 to n - 1 do fset a i (unbox (float_of_int i)) done;
  let acc = { c = 0. } in
  for _ = 1 to rounds do
    for i = 0 to n - 1 do
      let v = box (fget a i) *. 0.999 +. 0.5 in
      fset a i (unbox v);
      acc.c <- acc.c +. v
    done
  done;
  print_float acc.c
