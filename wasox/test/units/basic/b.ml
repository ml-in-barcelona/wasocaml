external raise : exn -> 'a = "%raise"
let () = print_int A.v
let () = print_float A.f
let () = A.cell.c <- A.cell.c + 1
let () = print_int (A.add 3 4)
let () = print_int (try A.fail 5 with A.E n -> n + 1)
let () = print_int (try A.find 0 with Not_found -> 99)
exception F of int
let g n = if n = 0 then raise (F 10) else A.find n
let add3 = A.add 3
