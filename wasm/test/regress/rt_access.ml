let id = Sys.opaque_identity

let attempt name f =
  match f () with
  | v -> Printf.printf "%s: %d\n" name v
  | exception Invalid_argument m -> Printf.printf "%s: Invalid_argument %s\n" name m
  | exception Failure m -> Printf.printf "%s: Failure %s\n" name m

let get (type a) (a : a array) i = (id a).(id i)
let set (type a) (a : a array) i (v : a) = (id a).(id i) <- v

let () =
  let ints = id [| 10; 20; 30 |] in
  let strings = id [| "a"; "bc" |] in
  let floats = id [| 1.5; 2.5 |] in
  List.iter
    (fun i ->
      attempt (Printf.sprintf "ints.(%d)" i) (fun () -> ints.(id i));
      attempt (Printf.sprintf "generic ints.(%d)" i) (fun () -> get ints i);
      attempt (Printf.sprintf "strings.(%d)" i) (fun () ->
        String.length strings.(id i));
      attempt (Printf.sprintf "floats.(%d)" i) (fun () ->
        int_of_float (2. *. floats.(id i)));
      attempt (Printf.sprintf "generic floats.(%d)" i) (fun () ->
        int_of_float (2. *. get floats i));
      attempt (Printf.sprintf "ints.(%d) <-" i) (fun () ->
        ints.(id i) <- 7; ints.(id i));
      attempt (Printf.sprintf "generic floats.(%d) <-" i) (fun () ->
        set floats i 4.; int_of_float floats.(id i));
      attempt (Printf.sprintf "floats.(%d) <-" i) (fun () ->
        floats.(id i) <- 5.; int_of_float floats.(id i));
      attempt (Printf.sprintf "nested.(%d)" i) (fun () ->
        let next = id [| 2; 0; 1; 9 |] in
        next.(next.(id i)));
      attempt (Printf.sprintf "tuple.(%d)" i) (fun () ->
        let tuple : int array = Obj.magic (id (4, 5)) in
        tuple.(id i) <- tuple.(id i) + 1; tuple.(id i)))
    [ -1; 0; 1; 2; 3; 1000 ];
  attempt "empty" (fun () -> get (id [||]) 0);
  attempt "empty length" (fun () -> Array.length (id [||] : int array))

let () =
  let s = id "a\200\255\000z" in
  let b = Bytes.of_string s in
  List.iter
    (fun i ->
      attempt (Printf.sprintf "s.[%d]" i) (fun () -> Char.code s.[id i]);
      attempt (Printf.sprintf "Bytes.get %d" i) (fun () ->
        Char.code (Bytes.get b (id i)));
      attempt (Printf.sprintf "Bytes.set %d" i) (fun () ->
        Bytes.set b (id i) '\254'; Char.code (Bytes.get b (id i))))
    [ -1; 0; 1; 2; 3; 4; 5; 1_000_000_000; -1_000_000_000 ];
  List.iter
    (fun i ->
      attempt (Printf.sprintf "get_uint16_le %d" i) (fun () ->
        Bytes.get_uint16_le b (id i));
      attempt (Printf.sprintf "get_int16_be %d" i) (fun () ->
        Bytes.get_int16_be b (id i));
      attempt (Printf.sprintf "get_int32_le %d" i) (fun () ->
        Int32.to_int (Int32.shift_right (Bytes.get_int32_le b (id i)) 2));
      attempt (Printf.sprintf "get_int64_be %d" i) (fun () ->
        Int64.to_int (Int64.shift_right (Bytes.get_int64_be b (id i)) 40));
      attempt (Printf.sprintf "set_int16_be %d" i) (fun () ->
        Bytes.set_int16_be b (id i) (-2); 0);
      attempt (Printf.sprintf "set_int32_be %d" i) (fun () ->
        Bytes.set_int32_be b (id i) 0x01020304l; 0);
      attempt (Printf.sprintf "set_int64_le %d" i) (fun () ->
        Bytes.set_int64_le b (id i) 0x1122334455667788L; 0))
    [ -8; -2; -1; 0; 1; 2; 3; 4; 5 ];
  let b = Bytes.make 12 '\000' in
  Bytes.set_int16_be b 0 (-2);
  Bytes.set_int32_be b 1 0x01828304l;
  Bytes.set_int64_le b 4 0x1122334455667788L;
  print_endline (String.escaped (Bytes.to_string b));
  Printf.printf "%x %d %lx %lx %Lx %Lx\n" (Bytes.get_uint16_be b 1)
    (Bytes.get_int16_le b 2) (Bytes.get_int32_le b 1) (Bytes.get_int32_be b 1)
    (Bytes.get_int64_le b 3) (Bytes.get_int64_be b 3)

let show_floats a =
  Array.iter (fun x -> Printf.printf " %g" x) a;
  print_newline ()

let show_ints a =
  Array.iter (fun x -> Printf.printf " %d" x) a;
  print_newline ()

let () =
  let f = Array.make (id 3) (id 1.5) in
  f.(1) <- 2.5;
  show_floats f;
  attempt "Array.make -1" (fun () -> Array.length (Array.make (id (-1)) 0));
  attempt "Array.make -1 float" (fun () ->
    Array.length (Array.make (id (-1)) 0.));
  show_floats (Array.append f (id [||]));
  show_floats (Array.append (id [||]) f);
  show_floats (Array.concat [ f; [||]; [| 9. |]; f ]);
  show_floats (Array.sub f 1 2);
  show_floats (Array.copy f);
  show_floats (Array.make (id 0) 1.);
  show_ints (Array.append [| 1; 2 |] [| 3 |]);
  show_ints (Array.concat []);
  show_ints (Array.concat [ [| 1 |]; [||]; [| 2; 3 |] ]);
  let a = Array.init 8 Fun.id in
  Array.blit a 0 a 2 5;
  show_ints a;
  let a = Array.init 8 Fun.id in
  Array.blit a 2 a 0 5;
  show_ints a;
  Array.fill a 3 4 (-1);
  show_ints a;
  Array.fill f 0 2 8.;
  Array.blit f 0 f 1 2;
  show_floats f;
  attempt "Array.sub" (fun () -> Array.length (Array.sub a 5 4));
  attempt "Array.blit" (fun () -> Array.blit a 0 a 5 4; 0);
  attempt "Array.fill" (fun () -> Array.fill a (-1) 4 0; 0);
  let fa = Float.Array.make 3 0.5 in
  Float.Array.set fa 1 7.;
  Float.Array.blit fa 0 fa 1 2;
  Printf.printf "%g %g %g\n" (Float.Array.get fa 0) (Float.Array.get fa 1)
    (Float.Array.get fa 2);
  attempt "Float.Array.get" (fun () ->
    int_of_float (Float.Array.get fa (id 3)))

let () =
  let empty : float array = id [||] in
  let full = [| 1.; 2. |] in
  attempt "empty float length" (fun () -> Array.length empty);
  attempt "empty float get" (fun () -> int_of_float empty.(id 0));
  attempt "empty float set" (fun () -> empty.(id 0) <- 1.; 0);
  Array.blit empty 0 full 1 0;
  Array.blit full 1 empty 0 0;
  Array.fill empty 0 0 3.;
  show_floats (Array.sub empty 0 0);
  show_floats (Array.copy empty);
  show_floats (Array.map (fun x -> x +. 1.) empty);
  show_floats (Array.append empty empty);
  show_floats (Array.concat [ empty; full; empty ]);
  let fa = Float.Array.of_list [] in
  Printf.printf "%d %d\n" (Float.Array.length fa)
    (Float.Array.length (Float.Array.append fa (Float.Array.make 2 1.)))

let () =
  let b = Bytes.make 10 '.' in
  Bytes.blit_string "hello" 1 b 2 4;
  print_endline (Bytes.to_string b);
  Bytes.blit b 2 b 4 5;
  print_endline (Bytes.to_string b);
  Bytes.blit b 4 b 1 5;
  print_endline (Bytes.to_string b);
  Bytes.fill b 3 4 '\233';
  print_endline (String.escaped (Bytes.to_string b));
  attempt "Bytes.create -1" (fun () -> Bytes.length (Bytes.create (id (-1))));
  attempt "Bytes.sub" (fun () -> Bytes.length (Bytes.sub b 8 3))

let () =
  let too_long name max create =
    attempt name (fun () -> create (id max + 1); 0) in
  too_long "Array.make too long" Sys.max_array_length (fun n ->
    ignore (id (Array.make n 0)));
  too_long "Array.make too long, floats" Sys.max_floatarray_length (fun n ->
    ignore (id (Array.make n 0.)));
  too_long "Float.Array.create too long" Sys.max_floatarray_length (fun n ->
    ignore (id (Float.Array.create n)));
  too_long "Float.Array.make too long" Sys.max_floatarray_length (fun n ->
    ignore (id (Float.Array.make n 0.)));
  too_long "Bytes.create too long" Sys.max_string_length (fun n ->
    ignore (id (Bytes.create n)));
  let buffer = Buffer.create 16 in
  let chunk = String.make 1_000_000 'x' in
  for _ = 1 to 20 do Buffer.add_string buffer chunk done;
  attempt "long buffer" (fun () -> Buffer.length buffer);
  attempt "long array" (fun () -> Array.length (Array.make 5_000_000 0))
