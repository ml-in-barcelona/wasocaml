type t = A | B of int * string | C of { f : float; l : t list }

let show name v = Printf.printf "%s: %d\n" name (Hashtbl.hash v)

let () =
  List.iter (fun n -> show (string_of_int n) n)
    [ 0; 1; -1; 42; 1073741823; -1073741824 ];
  List.iter (fun s -> show (String.escaped s) s)
    [ ""; "a"; "ab"; "abc"; "abcd"; "abcde"; "\255\254\253\252\251";
      String.make 1000 'x' ];
  List.iter (fun x -> show (string_of_float x) x)
    [ 0.; -0.; 1.; -1.5; infinity; 1e300; 5e-324 ];
  Printf.printf "%b\n" (Hashtbl.hash nan = Hashtbl.hash (-.nan));
  show "int32" (-7l);
  show "int64" 0x123456789abcdefL;
  show "nativeint" (-7n);
  show "constant" A;
  show "block" (B (3, "x"));
  show "record" (C { f = 1.5; l = [ A; B (1, "y") ] });
  show "tuple" (1, "two", 3., 4L);
  show "list" [ 1; 2; 3 ];
  show "long list" (List.init 1000 Fun.id);
  show "array" [| 1; 2; 3 |];
  show "empty array" [||];
  show "float array" [| 1.; 2.; 3. |];
  show "long float array" (Array.init 100 float_of_int);
  show "bytes" (Bytes.of_string "abc");
  show "option" (Some (Some 1));
  show "variant" `Foo;
  show "ref" (ref 5);
  show "lazy" (Lazy.from_val 5);
  Printf.printf "%d %d\n" (Hashtbl.seeded_hash 17 "abc")
    (Hashtbl.hash_param 2 5 [ 1; 2; 3; 4; 5; 6; 7 ]);
  Printf.printf "%d\n" (Hashtbl.hash_param 100 1 [ 1; 2; 3 ])

let () =
  let h = Hashtbl.create 4 in
  for i = 0 to 99 do Hashtbl.add h (string_of_int i) i done;
  Hashtbl.replace h "5" 500;
  Hashtbl.remove h "7";
  Hashtbl.add h "8" 800;
  Hashtbl.iter (Printf.printf "%s=%d ") h;
  print_newline ();
  Printf.printf "%d %d %s %s\n" (Hashtbl.length h) (Hashtbl.find h "8")
    (match Hashtbl.find h "7" with _ -> "found" | exception Not_found -> "none")
    (String.concat "," (List.map string_of_int (Hashtbl.find_all h "8")));
  Printf.printf "%d\n" (Hashtbl.fold (fun _ v acc -> acc + v) h 0);
  let stats = Hashtbl.stats h in
  Printf.printf "%d %d\n" stats.num_buckets stats.max_bucket_length

let () =
  List.iter (fun s -> print_endline (Digest.to_hex (Digest.string s)))
    [ ""; "a"; "message digest"; String.make 55 'a'; String.make 56 'b';
      String.make 64 'c'; String.init 1000 (fun i -> Char.chr (i land 255)) ];
  print_endline (Digest.to_hex (Digest.substring "xxabcxx" 2 3))

let () =
  Random.init 42;
  for _ = 1 to 5 do
    Printf.printf "%d %d %b %ld %Ld %.10f\n" (Random.bits ()) (Random.int 1000)
      (Random.bool ()) (Random.int32 1000000l) (Random.int64 1000000000000L)
      (Random.float 1.)
  done;
  let s = Random.State.make [| 1; 2; 3 |] in
  Printf.printf "%d %d\n" (Random.State.int s 100000) (Random.State.bits s);
  Random.self_init ();
  Printf.printf "%b\n" (Random.int 10 < 10)
