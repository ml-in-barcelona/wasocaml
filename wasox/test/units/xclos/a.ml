external raise : exn -> 'a = "%raise"
exception Neg of int
let[@inline never] scale (k : float#) (o : float#) =
  fun x y -> if x < 0 then raise (Neg x) else box k *. float_of_int x +. box o +. y
let made = scale (unbox 2.0) (unbox 0.5)
let[@inline] mk (k : float#) n =
  fun x -> if x = n then raise (Neg n) else box k *. float_of_int (x + n)
let[@inline] pair (k : float#) =
  let rec ev n = if n = 0 then box k else od (n - 1)
  and od n = if n = 0 then 0.0 -. box k else ev (n - 1) in
  ev
let[@inline never] callf f x = f x
let[@inline never] direct a b = a * 10 + b
let base = float_of_int (arg ())
let g = let k = unbox base in fun x -> box k *. x +. 0.5
