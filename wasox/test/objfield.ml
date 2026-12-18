external opaque : 'a -> 'a = "%opaque"
external field : 'a -> int -> 'b = "%obj_field"
external set_field : 'a -> int -> 'b -> unit = "%obj_set_field"
type fr = { mutable x : float; y : float }
let () =
  let n = arg () in
  let x = float_of_int n in
  let r = opaque { x = 1.5; y = x } in
  print_float (field r 1);
  set_field r 0 2.5;
  print_float r.x;
  let p = opaque (n, "p") in
  print_int (field p 0);
  set_field p 0 7;
  print_int (field p 0);
  let a = opaque [| 0.5; x |] in
  print_float (field a 1);
  set_field a 0 (x +. 1.0);
  print_float (unsafe_get a 0);
  let v = opaque [| n; 2 |] in
  set_field v 1 (n + 5);
  print_int (field v 1)
