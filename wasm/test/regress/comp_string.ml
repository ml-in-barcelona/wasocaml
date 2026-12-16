let id = Sys.opaque_identity
let show name i = print_string name; print_char ' '; print_int i; print_newline ()
let check name b = print_string name; print_string (if b then " ok" else " WRONG"); print_newline ()

let bytes = Bytes.of_string "\000\127\128\255abcdefghij"

let () =
  let s = id "\000\127\128\255" in
  show "unsafe_get" (Char.code (String.unsafe_get s 3));
  show "get" (Char.code s.[2]);
  show "bytes unsafe_get" (Char.code (Bytes.unsafe_get bytes 3));
  show "bytes get" (Char.code (Bytes.get bytes 2));
  check "above 127" (s.[3] > 'a');
  Bytes.set bytes 0 '\200';
  Bytes.unsafe_set bytes 1 '\201';
  show "set" (Char.code (Bytes.get bytes 0));
  show "unsafe_set" (Char.code (Bytes.get bytes 1))

let () =
  let s = id "\001\002\003\004\005\006\007\255" in
  show "get_uint16_le" (String.get_uint16_le s 0);
  show "get_int16_be" (String.get_int16_be s 6);
  check "get_int32_le" (String.get_int32_le s 0 = 0x04030201l);
  check "get_int32_be" (String.get_int32_be s 0 = 0x01020304l);
  check "get_int64_le" (String.get_int64_le s 0 = 0xff07060504030201L);
  let b = Bytes.make 16 '.' in
  Bytes.set_uint16_le b 0 0x4142;
  Bytes.set_int32_le b 2 0x43444546l;
  Bytes.set_int64_be b 6 0x6162636465666768L;
  print_endline (Bytes.to_string b);
  show "bytes get_uint16" (Bytes.get_uint16_be b 0);
  check "bytes get_int64" (Bytes.get_int64_be b 6 = 0x6162636465666768L)

let bound name f =
  match f () with
  | _ -> print_endline (name ^ " WRONG")
  | exception Invalid_argument msg -> print_endline (name ^ " " ^ msg)

let () =
  let s = id "abc" in
  bound "string" (fun () -> Char.code s.[id 3]);
  bound "string negative" (fun () -> Char.code s.[id (-1)]);
  bound "bytes set" (fun () -> Bytes.set bytes (id 100) 'x'; 0);
  bound "string 32" (fun () -> Int32.to_int (String.get_int32_le s (id 0)));
  bound "string 64" (fun () -> Int64.to_int (String.get_int64_le s (id (-1))));
  bound "bytes set 16" (fun () -> Bytes.set_uint16_le bytes (id 1000) 1; 0)

let () =
  let f = function "un" -> 1 | "deux" -> 2 | "\255" -> 255 | _ -> 0 in
  show "match" (f (id "deux"));
  show "match high" (f (id "\255"));
  show "match default" (f (id "trois"))
