let rec count n acc = if n = 0 then acc else count (n - 1) (acc + 1)
[@@inline never]

let checked n = if n < 0 then invalid_arg "negative" else n [@@inline never]

let handled n = try checked n with Invalid_argument _ -> -1 [@@inline never]

let twice f x = f (f x) [@@inline never]

let add x y = x + y [@@inline never]

let divide x y = x / y [@@inline never]

let get a i = a.(i) [@@inline never]
