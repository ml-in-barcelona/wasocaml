external raise : exn -> 'a = "%raise"
external reraise : exn -> 'a = "%reraise"
exception E of int
exception G of int * int
exception H
let[@inline never] f x = if x < 0 then raise (E x) else x + 1
let[@inline never] g x = f (x - 5) * 2
let[@inline never] h x = try g x with E n -> n * 100
let[@inline never] rr x = try g x with E n when n = -1 -> raise H | e -> reraise e
let[@inline never] fl x = try box (unbox (float_of_int (g x)) ) with E _ -> 0.5
let rec down n = if n = 0 then raise (E 42) else 1 + down (n - 1)
let rec tl n = if n = 0 then raise H else tl (n - 1)
let rec ev n = if n = 0 then raise (E 5) else od (n - 1)
and od n = if n = 0 then 1 else ev (n - 1)
let[@inline never] fu x : float# = if x < 0 then (let () = raise (E 1) in unbox 0.0) else unbox (float_of_int x)
let () =
  let n = arg () in
  print_int (try down (n * 100) with E k -> k);
  print_int (try tl n with H -> 9);
  print_int (try ev (n * 1000) with E k -> k);
  print_int (try ev (n * 1000 + 1) with E k -> k);
  print_float (box (try fu (n - 10) with E _ -> unbox 2.5));
  print_float (box (try fu n with E _ -> unbox 2.5));
  print_int (h n);
  print_int (h 2);
  print_int (try rr 4 with H -> 7);
  print_int (try rr 1 with E n -> n | H -> 8);
  print_float (fl 1);
  let acc = { c = 0 } in
  for i = 0 to n do
    acc.c <- acc.c + (try if i = 3 then raise (G (i, 4)) else g i with G (a, b) -> a * b | E k -> k)
  done;
  print_int acc.c
