let id = Sys.opaque_identity
let show name x = Printf.printf "%s: %.10g\n" name x
let exact name x = Printf.printf "%s: %h\n" name x

let () =
  List.iter
    (fun (name, f) ->
      List.iter
        (fun x -> show (Printf.sprintf "%s %g" name x) (f (id x)))
        [ 0.; 0.25; 0.5; 1. ])
    [ "exp", exp; "log1p", log1p; "expm1", expm1; "cos", cos; "sin", sin;
      "tan", tan; "acos", acos; "asin", asin; "atan", atan; "cosh", cosh;
      "sinh", sinh; "tanh", tanh; "sqrt", sqrt; "log", log; "log10", log10;
      "cbrt", Float.cbrt; "exp2", Float.exp2; "log2", Float.log2;
      "erf", Float.erf; "erfc", Float.erfc; "asinh", Float.asinh;
      "atanh", Float.atanh ];
  show "acosh" (Float.acosh (id 2.));
  show "erfc 3" (Float.erfc (id 3.));
  show "erf -7" (Float.erf (id (-7.)));
  show "atan2" (atan2 (id 1.) (-2.));
  show "atan2 swapped" (atan2 (id (-2.)) 1.);
  show "hypot" (hypot (id 3.) 4.);
  show "pow" (id 2. ** 10.);
  show "pow swapped" (id 10. ** 2.);
  show "pow 1 nan" (id 1. ** (id 0. /. id 0.));
  show "pow -1 inf" (id (-1.) ** infinity);
  Printf.printf "pow literal: %b %b %b\n" (id 10. ** -5. = 1e-5)
    (id 10. ** -24. = 1e-24) (id 10. ** 29. = 1e29);
  exact "pow near one" (id 0.9999996883598964 ** 2236600412.2478385);
  exact "pow negative" (id (-1.1) ** 33.);
  show "mod_float" (mod_float (id 7.) 3.);
  show "mod_float negative" (mod_float (id (-7.)) 3.)

let () =
  List.iter
    (fun x ->
      exact "floor" (floor (id x));
      exact "ceil" (ceil (id x));
      exact "trunc" (Float.trunc (id x));
      exact "round" (Float.round (id x));
      exact "abs" (abs_float (id x));
      exact "succ" (Float.succ (id x));
      exact "pred" (Float.pred (id x));
      exact "copysign" (copysign (id x) (-1.));
      let m, e = frexp (id x) in
      Printf.printf "frexp %h %d\n" m e;
      let f, i = modf (id x) in
      Printf.printf "modf %h %h\n" f i;
      Printf.printf "signbit %b integer %b\n" (Float.sign_bit (id x))
        (Float.is_integer (id x));
      print_endline
        (match classify_float (id x) with
         | FP_normal -> "normal"
         | FP_subnormal -> "subnormal"
         | FP_zero -> "zero"
         | FP_infinite -> "infinite"
         | FP_nan -> "nan"))
    [ 0.; -0.; 0.5; -0.5; 0.49999999999999994; 1.5; -2.5; 1e300; 5e-324;
      min_float; max_float; -1e-310; 4503599627370497.5; infinity; neg_infinity;
      3.75; -3.75 ];
  Printf.printf "%b\n" (classify_float (id nan) = FP_nan);
  exact "ldexp" (ldexp (id 1.5) 10);
  exact "ldexp subnormal" (ldexp (id 1.7) (-1074));
  exact "ldexp overflow" (ldexp (id 1.) 5000);
  exact "ldexp underflow" (ldexp (id 1.) (-5000));
  exact "ldexp wide" (ldexp (id 5e-324) 2000);
  exact "fma" (Float.fma (id 0.1) 10. (-1.));
  exact "fma cancel" (Float.fma (id 0x1.0000001p0) 0x1.0000001p0 (-1.));
  exact "fma overflow" (Float.fma (id max_float) 2. (-.max_float));
  exact "fma infinite" (Float.fma (id 1e300) 1e300 neg_infinity);
  exact "fma tiny" (Float.fma (id 1e-200) (-1e-200) 0.);
  exact "fma subnormal" (Float.fma (id 0x1.8p-540) 0x1.8p-535 5e-324)

let () =
  Printf.printf "%ld %ld\n" (Int32.of_float (id (-3.9))) (Int32.of_float 2e9);
  Printf.printf "%Ld\n" (Int64.of_float (id 1e18));
  Printf.printf "%nd\n" (Nativeint.of_float (id 12.7));
  Printf.printf "%g %g\n" (Int32.to_float Int32.min_int) (Int64.to_float 3L);
  Printf.printf "%lx %Lx\n" (Int32.bits_of_float (id 1.1)) (Int64.bits_of_float (id 1.1));
  exact "float_of_bits" (Int32.float_of_bits 0x3f8ccccdl);
  exact "float_of_bits" (Int64.float_of_bits 0x3ff199999999999aL);
  Printf.printf "%d\n" (Hashtbl.hash (Float.of_string "0x1p-3"))
