let[@inline never] step (x : float#) (v : float#) : float# = unbox (box x +. box v *. 0.5)
let () =
  let n = arg () in
  let x = { c = 1.0 } in
  for i = 1 to n do
    x.c <- box (step (unbox x.c) (unbox (float_of_int i)))
  done;
  print_float x.c
