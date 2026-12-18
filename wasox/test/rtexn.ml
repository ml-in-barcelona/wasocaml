external raise : exn -> 'a = "%raise"
external int_of_string : string -> int = "caml_int_of_string"
external create_bytes : int -> bytes = "caml_create_bytes"
external bytes_length : bytes -> int = "%bytes_length"
external ba_create : int -> int -> int array -> 'a = "caml_ba_create"
external ba_get : 'a -> int -> int = "caml_ba_get_1"
external length : string -> int = "%string_length"
external with_async_exns : (unit -> 'a) -> 'a = "caml_with_async_exns"
exception E of int
let[@inline never] bytes n = bytes_length (create_bytes n)
let () =
  let n = arg () in
  let ba = ba_create 3 0 (make_vect 1 3) in
  print_int (try int_of_string (if n = 0 then "12" else "x") with Failure s -> 100 + length s);
  print_int (try bytes (2 - n) with Invalid_argument s -> 200 + length s);
  print_int (try ba_get ba n with Invalid_argument s -> 300 + length s);
  print_int (try with_async_exns (fun () -> if n = 0 then 7 else raise (E n)) with E k -> 400 + k);
  print_int (try with_async_exns (fun () -> int_of_string (if n = 0 then "5" else "y")) with Failure s -> 500 + length s);
  if n = 3 then raise (E n)
