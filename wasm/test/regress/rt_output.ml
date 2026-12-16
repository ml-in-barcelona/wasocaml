let () =
  print_string "ordered\n";
  for i = 0 to 255 do print_char (Char.chr i) done;
  print_newline ();
  print_bytes (Bytes.of_string "\xe2\x82\xac \xff\n");
  output_byte stdout 0x141;
  output_binary_int stdout 0x21424344;
  output_substring stdout "xx-sub-xx" 3 4;
  output stdout (Bytes.of_string "bytes\n") 0 6;
  print_int (-12);
  print_float 1.5;
  print_endline "";
  print_string (String.make 200_000 'a');
  for i = 1 to 20_000 do Printf.printf "%d," i done;
  print_newline ();
  prerr_endline "on stderr";
  Printf.printf "%b\n" (Out_channel.is_buffered stdout);
  Out_channel.set_buffered stdout false;
  Printf.printf "%b\n" (Out_channel.is_buffered stdout);
  Out_channel.set_buffered stdout true;
  set_binary_mode_out stdout true;
  at_exit (fun () -> print_string "at exit, not flushed by hand");
  at_exit (fun () -> print_string "first at exit\n");
  close_out stderr;
  (match prerr_endline "closed" with
   | () -> print_endline "WRONG"
   | exception Sys_error m -> print_endline m);
  exit 7
