external raise : exn -> 'a = "%raise"
external register : string -> 'a -> unit = "caml_register_named_value"
external with_async_exns : (unit -> 'a) -> 'a = "caml_with_async_exns"
exception E of int
external opaque : 'a -> 'a = "%opaque"
let[@inline never] handler k e _ = match e with E i -> print_int (i + k) | _ -> print_int (-1)
let () =
  let n = arg () in
  register "Printexc.handle_uncaught_exception" ((opaque handler) (n + 100));
  print_int (with_async_exns (fun () -> n * 7));
  print_int (with_async_exns (fun () -> with_async_exns (fun () -> n + 1) * 2));
  print_int (with_async_exns (fun () -> if n = 0 then 0 else raise (E n)))
