let opaque = Sys.opaque_identity

let trace name = print_string name; print_char ' '

let two a b = trace "two"; a - (2 * b)

let three a b c = trace "three"; a - (2 * b) + (3 * c)

let seven a b c d e f g = a - b + (c * d) - e + (f * g)

let one_then_two a = trace "one"; fun b c -> trace "inner"; (a * b) - c

let two_then_one a b = trace "two"; fun c -> trace "inner"; (a * b) - c

let raising a b = if a > b then raise Exit else a + b

let call2 f a b = (opaque f) a b [@@inline never]

let call3 f a b c = (opaque f) a b c [@@inline never]

let call7 f a b c d e f' g = (opaque f) a b c d e f' g [@@inline never]

let show name f =
  match f () with
  | n -> Printf.printf "%s %d\n" name n
  | exception e -> Printf.printf "%s raised %s\n" name (Printexc.to_string e)

let next = ref (fun _ acc -> acc)

let down n acc = if n = 0 then acc else !next (n - 1) (acc + 1)

let () =
  let free = opaque 10 in
  let closed a b = trace "closed"; (a * free) + b in
  show "exact 2" (fun () -> call2 two 7 2);
  show "exact 3" (fun () -> call3 three 7 2 5);
  show "exact 7" (fun () -> call7 seven 1 2 3 4 5 6 7);
  show "free variable" (fun () -> call2 closed 3 4);
  show "partial" (fun () -> call2 three 7 2 5);
  show "partial twice" (fun () -> (opaque (call2 seven 1 2)) 3 4 5 6 7);
  show "from partial" (fun () -> call2 (opaque three 7) 2 5);
  show "extra 1+2" (fun () -> call3 one_then_two 3 4 5);
  show "extra 2+1" (fun () -> call3 two_then_one 3 4 5);
  show "raises" (fun () -> call2 raising 5 4);
  show "does not raise" (fun () -> call2 raising 4 5);
  show "recursive closure" (fun () ->
      let rec f a b = if a = 0 then b else g (a - 1) (b + free)
      and g a b = if a = 0 then -b else f (a - 1) (b + 1) in
      call2 f 5 0 + call2 g 4 0);
  next := opaque down;
  show "tail" (fun () -> down 1_000_000 0);
  show "external" (fun () -> call2 compare 1 2);
  show "constructor" (fun () -> List.length (call2 List.cons 1 [ 2; 3 ]));
  show "fold" (fun () -> List.fold_left (opaque two) 100 [ 1; 2; 3 ])
