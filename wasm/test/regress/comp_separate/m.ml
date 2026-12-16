let () =
  print_int (A.f 1 2);
  print_int (B.f 2 3);
  print_newline ();
  Printf.printf "%b %b\n" (A.even 10) (B.odd 10)
