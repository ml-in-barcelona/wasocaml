let nested n =
  let rec a =
    let rec i x = if x = 0 then n else j (x - 1)
    and j x = if x = 0 then List.length a else i (x - 1) in
    [ i; j ]
  in
  match a with
  | [ i; j ] -> Printf.printf "%d %d %d\n" (i 3) (i 4) (j 1)
  | _ -> ()

let constant x y =
  let rec l =
    let rec f x y = if x = 0 then y else g (x - 1)
    and g x = if x = 0 then List.length l else f (x - 1) 7
    and h () = f 1 2 + g 1 in
    [ (fun x -> f x x); g; (fun _ -> h ()) ]
  in
  List.iter (fun f -> Printf.printf "%d " (f x + f y)) l;
  print_newline ()

let () =
  nested 1;
  nested 10;
  constant 3 4
