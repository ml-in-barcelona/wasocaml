external untag : int -> int# = "%int#_of_int"
external tag : int# -> int = "%int_of_int#"
type cell = { v : float#; mutable n : int#; mutable k : int }
let[@inline never] bump c = c.n <- untag (tag c.n + c.k); c.k <- c.k + 1
let () =
  let n = arg () in
  let c = { v = #1.5; n = untag 40; k = 2 } in
  for _ = 1 to n do bump c done;
  print_int (tag c.n);
  print_int c.k;
  print_float (box c.v)
