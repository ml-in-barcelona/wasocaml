external raise : exn -> 'a = "%raise"
external float_to_int : float -> int = "%intoffloat"
external box64 : int64_u -> int64 = "%box_int64"
external unbox64 : int64 -> int64_u = "%unbox_int64"
external i64_to_int : int64 -> int = "%int64_to_int"
external i64_of_int : int -> int64 = "%int64_of_int"
exception E of int
let[@inline never] adder k = fun x -> x + k
let[@inline never] apply f x = f x
let[@inline never] apply2 f x y = f x y
let[@inline never] add3 a b c = a + b * c
let[@inline never] curried a = let t = a * 2 in fun b -> t + b
let[@inline never] fadd (x : float) = fun y -> x +. y
let[@inline never] fcap (x : float#) = fun () -> box x
let[@inline never] mk k =
  let rec e n = if n = 0 then k else o (n - 1)
  and o n = if n = 0 then 0 - k else e (n - 1) in
  e
let[@inline never] thrower a b = if b = 0 then raise (E a) else a / b
let[@inline never] t3 a b c = if c = 0 then raise (E (a + b)) else a + b + c
let[@inline never] tup (a, b) = a - b
let[@inline never] mix (x : float#) (i : int64_u) k = fun j -> k + j + float_to_int (box x) + i64_to_int (box64 i)
let rec iter f n = if 0 < n then (f n; iter f (n - 1))
let () =
  let n = arg () in
  print_int (apply (adder n) 10);
  let p = add3 1 in
  print_int (apply2 p 2 3);
  let p2 = apply2 add3 n in
  print_int (p2 4 5);
  print_int (apply2 curried 3 4);
  print_float (apply (fadd 1.5) 2.25);
  print_float (apply (fcap (unbox 3.5)) ());
  print_int (apply (mk n) 7);
  print_int (apply (mk n) 8);
  print_int (try apply (thrower 7) 0 with E k -> k);
  print_int (try apply2 thrower 9 0 with E k -> k + 1);
  print_int (apply2 thrower 9 3);
  let q = apply2 t3 1 n in
  print_int (apply q 5);
  print_int (try apply q 0 with E k -> k);
  print_int (apply tup (n, 2));
  print_int (apply (mix (unbox 2.5) (unbox64 (i64_of_int n)) 100) 1);
  let r = { c = 0 } in
  iter (fun i -> r.c <- r.c + i * n) 10;
  print_int r.c
