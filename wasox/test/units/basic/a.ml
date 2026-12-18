external raise : exn -> 'a = "%raise"
let v = 42
let f = 2.5
let cell = { c = 7 }
let add x y = x + y
let apply f x = f x
exception E of int
let fail n = raise (E n)
let find n = if n = 0 then raise Not_found else n
type p = { id : int; mutable x : float# }
let p = { id = 1; x = #2.5 }
let mk x = let u = unbox x in fun y -> box u +. y
