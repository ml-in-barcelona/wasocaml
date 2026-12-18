type ('a : value_or_null) box = { mutable v : 'a }
external opaque : ('a : value_or_null). 'a -> 'a = "%opaque"
let get (x : int or_null) = match x with Null -> 0 | This n -> n
let () =
  let b = opaque { v = (Null : int or_null) } in
  print_int (get b.v);
  b.v <- This (arg ());
  print_int (get b.v);
  b.v <- opaque Null;
  print_int (get b.v)
