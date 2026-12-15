let f x y = print_string "B"; print_int x; y [@@inline never]

let rec even x = x = 0 || odd (x - 1)
and odd x = x <> 0 && even (x - 1)
