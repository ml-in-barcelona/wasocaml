external opaque : 'a -> 'a = "%opaque"
external is_last : 'a -> (int32[@unboxed]) = "caml_is_last_arg_byte" "caml_is_last_arg"
external to_int : int32 -> int = "%int32_to_int"
let p f = print_int (to_int (is_last (opaque f)))
let[@inline never] f1 a = a + 1
let[@inline never] f2 a b = a + b
let[@inline never] f3 a b c = a + b + c
let[@inline never] f4 a b c d = a + b + c + d
let[@inline never] f5 a b c d e = a + b + c + d + e
let[@inline never] f6 a b c d e g = a + b + c + d + e + g
let () =
  let n = arg () in
  p f1; p f2; p f3; p f4; p f5; p f6;
  let g2 = opaque f2 and g3 = opaque f3 and g4 = opaque f4 in
  let g5 = opaque f5 and g6 = opaque f6 in
  p (g2 n);
  p (g3 n); p (g3 n n);
  p (g4 n); p (g4 n n); p (g4 n n n);
  p (g5 n); p (g5 n n); p (g5 n n n); p (g5 n n n n);
  p (g6 n); p (g6 n n); p (g6 n n n); p (g6 n n n n); p (g6 n n n n n);
  p (fun x -> x + n);
  p (fun x y z w v u -> x + y + z + w + v + u + n)
