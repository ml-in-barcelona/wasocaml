exception Simple
exception With_args of int * string
exception Record of { code : int }

let id = Sys.opaque_identity

let () =
  List.iter (fun e -> print_endline (Printexc.to_string e))
    [ Not_found; End_of_file; Division_by_zero; Out_of_memory; Stack_overflow;
      Sys_blocked_io; Failure "f"; Invalid_argument "i"; Sys_error "s";
      Match_failure ("file", 1, 2); Assert_failure ("file", 3, 4);
      Undefined_recursive_module ("m", 5, 6); Simple; With_args (1, "x");
      Record { code = 3 }; Exit ];
  Printexc.register_printer (function Simple -> Some "simple!" | _ -> None);
  print_endline (Printexc.to_string Simple);
  Printexc.record_backtrace true;
  Printf.printf "%b\n" (Printexc.backtrace_status ());
  (try failwith "x" with Failure _ -> print_string (Printexc.get_backtrace ()));
  Printexc.record_backtrace false

module M = Map.Make (String)
module S = Set.Make (Int)

let () =
  let m = List.fold_left (fun m (k, v) -> M.add k v m) M.empty
      [ "b", 2; "a", 1; "c", 3; "a", 4 ] in
  M.iter (Printf.printf "%s=%d ") m;
  let s = S.of_list [ 3; 1; 2; 3; -5 ] in
  S.iter (Printf.printf "%d ") (S.union s (S.singleton 10));
  Printf.printf "%b %b\n" (S.mem 2 s) (M.mem "z" m)

let () =
  let b = Buffer.create 1 in
  for i = 0 to 50 do Buffer.add_string b (string_of_int i) done;
  Buffer.add_char b '\200';
  Buffer.add_utf_8_uchar b (Uchar.of_int 0x20ac);
  Buffer.add_int32_be b 0x41424344l;
  Printf.bprintf b "%d" 7;
  Printf.printf "%d %S\n" (Buffer.length b) (Buffer.contents b);
  print_endline (Buffer.sub b 3 4);
  Buffer.clear b;
  Buffer.add_substitute b (fun v -> "<" ^ v ^ ">") "a $x b ${yy}";
  print_endline (Buffer.contents b)

let () =
  print_endline (String.concat "," (String.split_on_char ' ' "a b  c"));
  print_endline (String.uppercase_ascii "abc\233z");
  print_endline (String.trim "  x y \n");
  Printf.printf "%d %d\n" (String.index "hello" 'l') (String.rindex "hello" 'l');
  Printf.printf "%S %S\n" (String.escaped "\t\\\001") (Scanf.unescaped "\\tx\\065");
  Printf.printf "%b\n" (Char.lowercase_ascii 'Q' = 'q')

let () =
  let pp_list = Format.(pp_print_list ~pp_sep:(fun f () -> fprintf f ";@ ") pp_print_int) in
  Format.printf "@[<hov 2>[%a]@]@." pp_list (List.init 60 Fun.id);
  Format.printf "@[<v>%s@,%d@]@." "x" 3;
  print_endline (Format.asprintf "%5.2f|%a" 3.14159 pp_list [ 1; 2 ])

let () =
  Scanf.sscanf "12 abc 3.5 0x1f 'c' \"q s\"" "%d %s %f %i %C %S"
    (fun a b c d e f -> Printf.printf "%d %s %g %d %c %s\n" a b c d e f);
  Scanf.sscanf "k=v;" "%[a-z]=%[^;];" (Printf.printf "%s %s\n");
  (match Scanf.sscanf "x" "%d" Fun.id with
   | _ -> print_endline "WRONG"
   | exception Scanf.Scan_failure m -> print_endline m)

let () =
  let count = ref 0 in
  let l = lazy (incr count; !count) in
  Printf.printf "%b %d %d %b\n" (Lazy.is_val l) (Lazy.force l) (Lazy.force l)
    (Lazy.is_val l);
  let rec loop = lazy (1 + Lazy.force loop) in
  match Lazy.force loop with
  | _ -> print_endline "WRONG"
  | exception Lazy.Undefined -> print_endline "undefined"

let () =
  let w = Weak.create 3 in
  let v = id (ref 5) in
  Weak.set w 1 (Some v);
  Printf.printf "%d %b %b %s\n" (Weak.length w) (Weak.check w 0) (Weak.check w 1)
    (match Weak.get w 1 with Some r -> string_of_int !r | None -> "none");
  (match Weak.get_copy w 1 with
   | Some r -> r := 6; Printf.printf "%d %d\n" !v !r
   | None -> print_endline "none");
  Weak.blit w 1 w 2 1;
  Weak.set w 1 None;
  Printf.printf "%b %b\n" (Weak.check w 1) (Weak.check w 2);
  (match Weak.get w 3 with
   | _ -> print_endline "WRONG"
   | exception Invalid_argument m -> print_endline m);
  let module W = Weak.Make (struct
    type t = string
    let equal = String.equal
    let hash = Hashtbl.hash
  end) in
  let set = W.create 10 in
  let a = W.merge set (id "hello") in
  Printf.printf "%b %b\n" (W.mem set "hello") (W.merge set (String.concat "" [ "hel"; "lo" ]) == a);
  let module K = Ephemeron.K1.Make (struct
    type t = string
    let equal = String.equal
    let hash = Hashtbl.hash
  end) in
  let table = K.create 10 in
  K.add table a 1;
  Printf.printf "%d\n" (K.find table "hello")

let () =
  let o = Obj.repr (id (1, "a")) in
  Printf.printf "%d %d %d %d %d %d %d\n" (Obj.tag o) (Obj.size o)
    (Obj.tag (Obj.repr "s")) (Obj.tag (Obj.repr 1.5))
    (Obj.tag (Obj.repr [| 1.5 |])) (Obj.tag (Obj.repr (id 1)))
    (Obj.tag (Obj.repr (id 1L)));
  let copy = Obj.dup o in
  Obj.set_field copy 0 (Obj.repr 2);
  Printf.printf "%d %d\n" (fst (Obj.obj o)) (fst (Obj.obj copy));
  Printf.printf "%s %b\n" Obj.Extension_constructor.(name (of_val (With_args (1, ""))))
    (Obj.Extension_constructor.(id (of_val Simple)) >= 0)

let () =
  print_endline Sys.os_type;
  Printf.printf "%b %b\n" Sys.unix (Sys.time () >= 0.);
  print_endline (try Sys.getenv "WASOCAML_SURELY_UNSET" with Not_found -> "unset");
  Printf.printf "%b\n" (Sys.getenv "PATH" <> "");
  Printf.printf "%d\n" (Array.length Sys.argv);
  (match open_in "/nonexistent/file" with
   | _ -> print_endline "WRONG"
   | exception Sys_error _ -> print_endline "Sys_error");
  Gc.full_major ();
  Gc.compact ();
  Printf.printf "%b\n" ((Gc.stat ()).minor_words >= 0.);
  Gc.set { (Gc.get ()) with space_overhead = 200 }
