let p fmt = Printf.printf (fmt ^^ "\n")

let () =
  List.iter
    (fun n ->
      p "%d|%i|%5d|%-5d|%05d|%+d|% d|%.3d" n n n n n n n n;
      p "%s" (string_of_int n);
      p "%ld|%ld|%+08ld" (Int32.of_int n) (Int32.mul 1000l (Int32.of_int n))
        (Int32.of_int n);
      p "%lx|%lu|%lo" (Int32.of_int n) (Int32.of_int n) (Int32.of_int n);
      p "%Ld|%Lx|%Lu|%LX" (Int64.of_int n) (Int64.of_int n) (Int64.of_int n)
        (Int64.of_int n);
      p "%nd" (Nativeint.of_int n))
    [ 0; 1; -1; 42; -12345; 1073741823; -1073741824 ];
  p "%x|%X|%#x|%#X|%o|%#o|%08x|%u" 48879 48879 48879 48879 48879 48879 48879 48879;
  p "%#d|%#Ld" 1234567 (-1234567890123L);
  p "%Ld %Ld %Lx" Int64.max_int Int64.min_int Int64.min_int;
  p "%ld %ld" Int32.max_int Int32.min_int;
  p "%c|%C|%s|%S|%10s|%-10s|%b|%B" 'a' '\200' "x" "q\"\n\255" "r" "l" true false;
  p "%*d|%-*d|%.*f" 6 42 6 42 2 3.14159;
  p "%%|%a|%t" (fun oc () -> output_string oc "a") () (fun oc -> output_string oc "t")

let floats =
  [ 0.; -0.; 1.; -1.; 0.1; 1. /. 3.; 123456.789; 1e21; 1e22; 1.5e300; 2.5e-310;
    5e-324; max_float; min_float; epsilon_float; infinity; neg_infinity; nan;
    0.5; 1.5; 2.5; 1e15; 1e16; 999999.5; 100000.; 1000000. ]

let () =
  List.iter
    (fun x ->
      p "%f|%e|%g|%F|%h|%H" x x x x x x;
      p "%.17g|%.3f|%.0f|%.0e|%10.2f|%-10.1e|%+g|% g|%010.3f" x x x x x x x x x;
      p "%E|%G|%#F|%.3h|%+h" x x x x x;
      p "%s" (string_of_float x);
      print_float x;
      print_newline ())
    floats;
  List.iter
    (fun x -> p "%.15g|%.16g|%.17g|%.15e|%.16e|%.17e" x x x x x x)
    [ 1e-7; 1e-5; 1e23; 9.9999999999999995e-8; 0.00099999999999999998;
      999999999999999.9; 9999999999999998.; 1e-300; 1e300 ]

let attempt name f print s =
  match f s with
  | v -> p "%s %S = %s" name s (print v)
  | exception Failure m -> p "%s %S: %s" name s m

let () =
  List.iter
    (fun s ->
      attempt "int" int_of_string string_of_int s;
      attempt "int32" Int32.of_string Int32.to_string s;
      attempt "int64" Int64.of_string Int64.to_string s;
      attempt "float" float_of_string (Printf.sprintf "%h") s)
    [ "0"; "-0"; "+5"; "12"; "-12"; "1_000"; "_1"; "1_"; "0x1f"; "0X1F"; "-0x1f";
      "0o17"; "0b101"; "0b102"; "0u42"; "-0u42"; "0x"; "0b"; ""; "-"; "+"; " 1";
      "1 "; "1a"; "a"; "--1"; "1.5"; "1."; ".5"; "."; "1e3"; "1e"; "1E-3";
      "-1.5e+3"; "nan"; "-inf"; "Infinity"; "infinit"; "0x1p3"; "0x1.8p1";
      "0x.8"; "0x1p"; "0x1.8p-1074"; "0x1p-1075"; "0x1.fffffffffffff8p0";
      "0x123456789abcdef012345"; "1e400"; "1e-400"; "1_0.5_0"; "1\0002";
      "1073741823"; "-1073741824"; "123456789012345678901234567890" ];
  attempt "int32" Int32.of_string Int32.to_string "2147483647";
  attempt "int32" Int32.of_string Int32.to_string "2147483648";
  attempt "int32" Int32.of_string Int32.to_string "-2147483648";
  attempt "int32" Int32.of_string Int32.to_string "0xffffffff";
  attempt "int32" Int32.of_string Int32.to_string "0x100000000";
  attempt "int64" Int64.of_string Int64.to_string "9223372036854775807";
  attempt "int64" Int64.of_string Int64.to_string "9223372036854775808";
  attempt "int64" Int64.of_string Int64.to_string "-9223372036854775808";
  attempt "int64" Int64.of_string Int64.to_string "0xffffffffffffffff";
  attempt "int64" Int64.of_string Int64.to_string "0u18446744073709551615";
  attempt "int64" Int64.of_string Int64.to_string "0u18446744073709551616";
  attempt "nativeint" Nativeint.of_string Nativeint.to_string "0x7f";
  attempt "nativeint" Nativeint.of_string Nativeint.to_string "x";
  p "%b %b" (int_of_string_opt "z" = None) (float_of_string_opt "1.5" = Some 1.5)
