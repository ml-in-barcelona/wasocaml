type t =
  | A
  | B
  | C of int
  | D of string * t
  | E of float
  | F of { mutable x : int; y : t list }
  | G of (int -> int)

type floats = { u : float; v : float }

let id = Sys.opaque_identity

let result f = match f () with
  | b -> string_of_bool b
  | exception Invalid_argument m -> m

let check name a b =
  let a = id a and b = id b in
  let order =
    match compare a b with
    | n -> string_of_int n
    | exception Invalid_argument m -> m
  in
  Printf.printf "%s: %s %s %s %s %s %s %s\n" name order
    (result (fun () -> a = b))
    (result (fun () -> a <> b))
    (result (fun () -> a < b))
    (result (fun () -> a <= b))
    (result (fun () -> a > b))
    (result (fun () -> a >= b))

let both name a b =
  check name a b;
  check (name ^ " swapped") b a;
  check (name ^ " same") a a

let rec left n t = if n = 0 then t else left (n - 1) (D ("", t))

let rec nest n l = if n = 0 then l else nest (n - 1) [ Obj.repr l ]

let () =
  both "int" 1 2;
  both "extreme ints" min_int max_int;
  both "string" "abc" "abd";
  both "string prefix" "ab" "abc";
  both "string high" "a\200" "a\100";
  both "bytes" (Bytes.of_string "x") (Bytes.of_string "\255");
  both "float" 1. 2.;
  both "nan" nan 1.;
  both "nan infinity" nan neg_infinity;
  both "zeros" 0. (-0.);
  both "int32" 5l (-5l);
  both "int64" Int64.max_int Int64.min_int;
  both "nativeint" 3n 4n;
  both "constants" A B;
  both "constant and block" B (C 0);
  both "tags" (C 5) (D ("", A));
  both "same tag" (C 5) (C 6);
  both "nested" (D ("a", D ("b", C 1))) (D ("a", D ("b", C 2)));
  both "inline record" (F { x = 1; y = [ A ] }) (F { x = 1; y = [ A; B ] });
  both "float record" { u = 1.; v = 2. } { u = 1.; v = nan };
  both "float argument" (E nan) (E 1.);
  both "tuple" (1, "b", 2.) (1, "b", 3.);
  both "list" [ 1; 2; 3 ] [ 1; 2; 4 ];
  both "list length" [ 1; 2 ] [ 1; 2; 0 ];
  both "array length first" [| 5; 1 |] [| 3; 1; 2 |];
  both "array" [| 5; 1 |] [| 3; 9 |];
  both "array of blocks" [| [ 1 ]; [ 2 ] |] [| [ 1 ]; [ 1 ] |];
  both "float array" [| 1.; 2. |] [| 1.; 3. |];
  both "float array length" [| 9. |] [| 1.; 3. |];
  both "empty arrays" [||] (Array.sub [| 1.; 2. |] 0 (id 0));
  both "empty and full" [||] [| 1 |];
  both "option" None (Some 0);
  both "variant" `Foo (`Bar 1);
  both "ref" (ref 1) (ref 2);
  both "closure" succ pred;
  both "closure in block" (G succ) (G pred);
  both "closure after difference" (1, succ) (2, pred);
  both "exception" (Failure "a") (Failure "b")

let () =
  let long n = List.init 300_000 (fun i -> if i = 299_999 then n else i) in
  check "long lists" (long 1) (long 2);
  check "equal long lists" (long 1) (long 1);
  check "left nested" (left 200_000 A) (left 200_000 B);
  check "deep first field" (nest 200_000 [ Obj.repr 1 ])
    (nest 200_000 [ Obj.repr 2 ])

let () =
  let rec cycle = 1 :: 2 :: cycle in
  Printf.printf "cycle: %d\n" (compare (id cycle) cycle);
  let f = id succ in
  Printf.printf "closure compare same: %d\n" (compare f f);
  let l = lazy (id 3) in
  ignore (Lazy.force l);
  Printf.printf "forced lazy: %b\n" (l = Lazy.from_val 3)

let specialised name direct first_class values =
  List.iter
    (fun a ->
      List.iter
        (fun b -> Printf.printf "%s %d %d\n" name (direct a b) (first_class a b))
        values)
    values

let () =
  specialised "float" (fun (a : float) b -> compare a b)
    (id (compare : float -> float -> int)) [ nan; neg_infinity; -0.; 0.; 1.5 ];
  specialised "int32" (fun (a : int32) b -> compare a b)
    (id (compare : int32 -> int32 -> int)) [ Int32.min_int; -1l; 0l; Int32.max_int ];
  specialised "int64" (fun (a : int64) b -> compare a b)
    (id (compare : int64 -> int64 -> int))
    [ Int64.min_int; -1L; 0x1_0000_0000L; Int64.max_int ];
  specialised "nativeint" (fun (a : nativeint) b -> compare a b)
    (id (compare : nativeint -> nativeint -> int)) [ -2_000_000_000n; 0n; 5n ];
  specialised "int" (fun (a : int) b -> compare a b)
    (id (compare : int -> int -> int)) [ -5; 0; 7 ];
  specialised "string" (fun (a : string) b -> compare a b)
    (id (compare : string -> string -> int)) [ ""; "a"; "b\255"; "ba" ]

let () =
  let sorted l = List.sort compare l in
  List.iter (Printf.printf "%g ") (sorted [ 3.; nan; -1.; infinity; 0. ]);
  List.iter (Printf.printf "%S ") (sorted [ "b"; "a\255"; "a"; ""; "ab" ]);
  print_newline ();
  Printf.printf "%b %b %b\n" (min (id nan) 1. = 1.) (max (id 2) 3 = 3)
    (List.mem_assoc "k" [ "j", 1; "k", 2 ]);
  let s = id "x" in
  Printf.printf "%b %b %b %d\n" (s <> "x") (s <> "y") (s = "x")
    (String.compare "abcdef" "a")
