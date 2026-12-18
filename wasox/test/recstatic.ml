let rec f x = match p with (a, g) -> if x = 0 then a else g (x - 1) + 1
and p = (1, f)
let () = print_int (f (arg ()))
