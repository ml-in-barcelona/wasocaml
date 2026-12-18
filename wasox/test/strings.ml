type chan
external open_out : int -> chan = "caml_ml_open_descriptor_out"
external output : chan -> string -> int -> int -> unit = "caml_ml_output"
external flush : chan -> unit = "caml_ml_flush"
external string_length : string -> int = "%string_length"
external format_int : string -> int -> string = "caml_format_int"
external format_int32 : string -> int32 -> string = "caml_int32_format"
external format_int64 : string -> int64 -> string = "caml_int64_format"
external format_nativeint : string -> nativeint -> string = "caml_nativeint_format"
external int32_of_int : int -> int32 = "%int32_of_int"
external int64_of_int : int -> int64 = "%int64_of_int"
external nativeint_of_int : int -> nativeint = "%nativeint_of_int"

let o = open_out 1
let line s = output o s 0 (string_length s); output o "\n" 0 1

let () =
  let n = arg () * 7 + 6 in
  line (format_int "%d" n);
  line (format_int32 "%x" (int32_of_int (n - 100)));
  line (format_int64 "%d" (int64_of_int (n * 1000000007)));
  line (format_nativeint "%d" (nativeint_of_int (0 - n)));
  flush o
