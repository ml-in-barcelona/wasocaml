let () =
  at_exit (fun () -> print_endline "at_exit");
  print_endline "before";
  let a = Sys.opaque_identity [| 1; 2 |] in
  print_int a.(Sys.opaque_identity 2);
  print_endline "after"
