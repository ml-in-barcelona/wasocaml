let id = Sys.opaque_identity
let show name i = print_string name; print_char ' '; print_int i; print_newline ()

exception Local of int

let int_array = [| 1; 2; 3 |]
let float_array = [| 1.; 2.; 3. |]

let catch name f =
  match f () with
  | (_ : int) -> print_endline (name ^ ": no exception")
  | exception Invalid_argument msg -> print_endline (name ^ ": " ^ msg)
  | exception Failure msg -> print_endline (name ^ ": failure " ^ msg)
  | exception Not_found -> print_endline (name ^ ": not found")
  | exception Local n -> show name n

let poly a i = a.(i)
let poly_set a i v = a.(i) <- v

let () =
  catch "int array" (fun () -> int_array.(id 3));
  catch "int array negative" (fun () -> int_array.(id (-1)));
  catch "float array" (fun () -> int_of_float float_array.(id 3));
  catch "generic array" (fun () -> id poly int_array 5);
  catch "generic float array" (fun () -> int_of_float (id poly float_array 5));
  catch "array set" (fun () -> int_array.(id 3) <- 0; 0);
  catch "float array set" (fun () -> float_array.(id 3) <- 0.; 0);
  catch "generic set" (fun () -> id poly_set int_array 7 0; 0);
  catch "empty float" (fun () -> int_of_float (id ([||] : float array)).(id 0));
  catch "int_of_string" (fun () -> int_of_string (id "x"));
  catch "hashtbl" (fun () -> Hashtbl.find (Hashtbl.create 3) (id 3));
  catch "array make" (fun () -> Array.length (Array.make (id (-1)) 0));
  catch "valid" (fun () -> int_array.(id 2))

let () =
  let nested () =
    try int_array.(id 10)
    with Invalid_argument _ -> (
      try float_array.(id 10) |> int_of_float
      with Invalid_argument _ -> raise (Local 42) )
  in
  catch "nested" nested

let () =
  let total = ref 0 in
  for i = 0 to 1000 do
    match int_array.(i) with
    | n -> total := !total + n
    | exception Invalid_argument _ -> incr total
  done;
  show "loop" !total

let () =
  match Fun.protect ~finally:(fun () -> print_endline "finally") (fun () -> int_array.(id 4)) with
  | _ -> print_endline "WRONG"
  | exception Invalid_argument _ -> print_endline "protected"
