external imake : int -> int64_u -> int64_u array = "%makearray_dynamic"
external iget : int64_u array -> int -> int64_u = "%array_unsafe_get"
external iset : int64_u array -> int -> int64_u -> unit = "%array_unsafe_set"
external box64 : int64_u -> int64 = "%box_int64"
external unbox64 : int64 -> int64_u = "%unbox_int64"
external add64 : int64 -> int64 -> int64 = "%int64_add"
external mul64 : int64 -> int64 -> int64 = "%int64_mul"
external xor64 : int64 -> int64 -> int64 = "%int64_xor"
external lsr64 : int64 -> int -> int64 = "%int64_lsr"
external of_int : int -> int64 = "%int64_of_int"
external to_int : int64 -> int = "%int64_to_int"
let () =
  let n = arg () in
  let rounds = 200_000_000 / n in
  let a = imake n #0L in
  for i = 0 to n - 1 do iset a i (unbox64 (of_int i)) done;
  let h = { c = 0xcbf29ce484222325L } in
  for _ = 1 to rounds do
    for i = 0 to n - 1 do
      let x = box64 (iget a i) in
      let x = mul64 (xor64 x (lsr64 x 29)) 0x100000001b3L in
      iset a i (unbox64 x);
      h.c <- mul64 (xor64 h.c x) 0x100000001b3L
    done
  done;
  print_int (to_int (add64 h.c (lsr64 h.c 32)))
