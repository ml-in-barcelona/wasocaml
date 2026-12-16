open Effect
open Effect.Deep
type _ Effect.t += Get : int t | Put : int -> unit t | Yield : unit t

let state (n : int) body =
  let s : int ref = ref n in
  match_with body ()
    { retc = (fun x -> (x, !s));
      exnc = raise;
      effc = fun (type a) (e : a Effect.t) ->
        match e with
        | Get -> Some (fun (k : (a, _) continuation) -> continue k !s)
        | Put v -> Some (fun k -> s := v; continue k ())
        | _ -> None }

let check name ok = Printf.printf "%s: %s\n%!" name (if ok then "ok" else "WRONG")

let () =
  let n = 1_000_000 in
  let r, s = state 0 (fun () ->
    for _ = 1 to n do perform (Put (perform Get + 1)) done; perform Get) in
  check "a million gets and puts" (r = n && s = n);
  let rec nest d = if d = 0 then perform Get else fst (state d (fun () -> perform Yield; nest (d - 1))) in
  let yields = ref 0 in
  let r = match_with (fun d -> fst (state 1 (fun () -> nest d))) 200
    { retc = Fun.id; exnc = raise; effc = fun (type a) (e : a Effect.t) ->
        match e with Yield -> Some (fun (k : (a, _) continuation) -> incr yields; continue k ()) | _ -> None } |> fun r -> r in
  check "effects through 200 handlers" (r = 1 && !yields = 200);
  let rec deep d = if d = 0 then perform Get else 1 + deep (d - 1) in
  check "deep recursion in a fiber" (fst (state 5 (fun () -> deep 50_000)) = 50_005);
  let dropped = ref 0 in
  for _ = 1 to 100_000 do
    match_with (fun () -> perform Yield; assert false) ()
      { retc = ignore; exnc = raise; effc = fun (type a) (e : a Effect.t) ->
          match e with Yield -> Some (fun (_ : (a, _) continuation) -> incr dropped) | _ -> None }
  done;
  check "dropped continuations" (!dropped = 100_000);
  let r = state 1 (fun () -> try perform (Put 2); failwith "x" with Failure _ -> perform Get) in
  check "exceptions inside" (r = (2, 2));
  let l = List.map (fun x -> fst (state x (fun () -> perform Get * 2))) [ 1; 2; 3 ] in
  check "inside List.map" (l = [ 2; 4; 6 ])
