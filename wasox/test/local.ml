type p = { mutable a : int; b : int }
let[@inline never] sum (local_ q : p) = q.a + q.b
let[@inline never] mk x = exclave_ { a = x; b = x + 1 }
let[@inline never] step i =
  let local_ q = { a = i; b = 2 } in
  q.a <- q.a + 1;
  let r = mk i in
  sum q + sum r
let () =
  let n = arg () in
  let acc = { c = 0 } in
  for i = 1 to n do acc.c <- acc.c + step i done;
  print_int acc.c
