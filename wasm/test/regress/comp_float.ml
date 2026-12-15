let id = Sys.opaque_identity
let show name i = print_string name; print_char ' '; print_int i; print_newline ()
let check name b = print_string name; print_string (if b then " ok" else " WRONG"); print_newline ()

let () =
  show "trunc" (int_of_float (id 3.99));
  show "trunc neg" (int_of_float (id (-3.99)));
  ignore (Sys.opaque_identity (int_of_float (id nan)));
  ignore (Sys.opaque_identity (int_of_float (id infinity)));
  ignore (Sys.opaque_identity (int_of_float (id 1e300)));
  print_endline "no trap";
  check "wraps" (int_of_float (id 1099511627781.) land 0xff = 5)

let () =
  check "nan" (id nan <> id nan);
  check "infinity" (id infinity > 1e308);
  check "neg_infinity" (id neg_infinity < -1e308);
  check "neg zero" (1. /. id (-0.) = neg_infinity);
  show "cmp nan" (compare (id nan) 1.);
  show "cmp" (compare (id 2.) 1.)

type point = { x : float; y : float; z : float }
type mpoint = { mutable a : float; mutable b : float }

let origin = { x = 0.; y = 0.; z = 0. }
let constant = { x = 1.5; y = 2.5; z = 3.5 }
let add p q = { x = p.x +. q.x; y = p.y +. q.y; z = p.z +. q.z }
let show_point p =
  show "x" (int_of_float (10. *. p.x));
  show "y" (int_of_float (10. *. p.y));
  show "z" (int_of_float (10. *. p.z))

let () =
  show_point origin;
  show_point (add (id constant) constant);
  show_point { (id constant) with y = 9. };
  let m = { a = 1.; b = 2. } in
  m.a <- m.b +. 4.;
  (id m).b <- 0.5;
  show "m.a" (int_of_float m.a);
  show "m.b" (int_of_float (m.b *. 10.))

let table = [| 1.; 2.; 3.; 4.; 5.; 6. |]
let points = [| constant; origin; constant |]

let () =
  table.(id 0) <- 10.;
  show "length" (Array.length table);
  show "sum" (int_of_float (Array.fold_left ( +. ) 0. table));
  show "points" (int_of_float (points.(id 2).x *. 10.));
  let poly a i = a.(i) in
  show "poly float" (int_of_float (poly (id table) 1));
  show "poly int" (poly (id [| 7; 8 |]) 1);
  let pair x = [| x; x |] in
  show "generic float" (int_of_float (id pair 2.5).(1));
  show "generic int" (id pair 4).(1);
  let empty : float array = id [||] in
  show "empty" (Array.length empty);
  let fresh () = [| 1.; 2.; 3.; 4.; 5.; 6. |] in
  let a = id fresh () in
  a.(0) <- 100.;
  show "not shared" (int_of_float (id fresh ()).(0))
