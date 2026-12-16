let opaque = Sys.opaque_identity

let rec even n = if n = 0 then true else odd (n - 1) [@@inline never]
and odd n = if n = 0 then false else even (n - 1) [@@inline never]

let rec steps n acc =
  if n = 0 then A.count 10 acc
  else if acc < 0 then failwith "negative"
  else steps (n - 1) (A.add acc 1)
[@@inline never]

let rec finish n = if n < 0 then raise Exit else A.count n 0 [@@inline never]

let rec inside n =
  if n = 0 then 0
  else
    let x = try A.checked (-n) with Invalid_argument _ -> n in
    inside (n - 1) + (x land 1)
[@@inline never]

let loop n =
  let total = ref 0 in
  for i = 1 to n do total := (!total + A.add i 1) land 0xffff done;
  !total
[@@inline never]

let rec guarded n = try step n with Exit -> -1 [@@inline never]
and step n =
  if n < 0 then raise Exit else if n = 0 then 0 else guarded (n - 1)
[@@inline never]

let show name f =
  match f () with
  | n -> Printf.printf "%s %d\n" name n
  | exception e -> Printf.printf "%s raised %s\n" name (Printexc.to_string e)

let () =
  Printf.printf "%b %b\n" (even (opaque 1_000_000)) (odd (opaque 1_000_000));
  show "count" (fun () -> A.count (opaque 1_000_000) 0);
  show "steps" (fun () -> steps (opaque 1_000_000) 0);
  show "steps raises" (fun () -> steps (opaque 3) (-5));
  show "finish" (fun () -> finish (opaque 500_000));
  show "finish raises" (fun () -> finish (opaque (-1)));
  show "checked" (fun () -> A.checked (opaque (-1)));
  show "handled" (fun () -> A.handled (opaque (-1)) + A.handled (opaque 4));
  show "inside" (fun () -> inside (opaque 100));
  show "guarded" (fun () -> guarded (opaque 1000) + guarded (opaque (-1)));
  show "loop" (fun () -> loop (opaque 5000));
  show "divide" (fun () -> A.divide (opaque 7) (opaque 2));
  show "divide raises" (fun () -> A.divide (opaque 7) (opaque 0));
  show "get" (fun () -> A.get [| 1; 2 |] (opaque 1));
  show "get raises" (fun () -> A.get [| 1; 2 |] (opaque 2));
  show "twice" (fun () -> A.twice (A.add (opaque 3)) 4);
  show "twice raises" (fun () -> A.twice A.checked (opaque (-2)));
  show "closure" (fun () ->
      List.fold_left (opaque A.add) 0 (List.map (A.count 2) [ 1; 2; 3 ]))
