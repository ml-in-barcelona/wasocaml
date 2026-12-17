external ( + ) : int -> int -> int = "%addint"
external ( - ) : int -> int -> int = "%subint"
external ( < ) : int -> int -> bool = "%lessthan"
external print_int : (int[@untagged]) -> unit = "wasox_print_int_byte" "wasox_print_int" [@@noalloc]
let rec fib n = if n < 2 then n else fib (n - 1) + fib (n - 2)
let () = print_int (fib 30)
