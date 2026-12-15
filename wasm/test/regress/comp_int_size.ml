let check name b =
  print_string name;
  print_string (if b then " ok" else " WRONG");
  print_newline ()

let bits n =
  let n = ref n and count = ref 0 in
  while !n <> 0 do
    n := !n land (!n - 1);
    incr count
  done;
  !count

let () =
  check "int_size" (Sys.int_size = bits (Sys.opaque_identity (-1)));
  check "max_int is positive" (Sys.opaque_identity max_int > 0);
  check "max_int bits" (bits (Sys.opaque_identity max_int) = Sys.int_size - 1);
  check "min_int bits" (bits (Sys.opaque_identity min_int) = 1);
  check "max_int text" ((string_of_int (Sys.opaque_identity max_int)).[0] <> '-');
  check "word_size" (Sys.word_size = Sys.int_size + 1)
