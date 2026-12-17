let rec depth n = if n = 0 then 0 else 1 + depth (n - 1)

let () = Printf.printf "plain %d\n" (depth 1_000_000)

let () =
  Printf.printf "in a handler %d\n"
    (Effect.Deep.match_with depth 1_000_000
       { retc = Fun.id; exnc = raise; effc = (fun _ -> None) })
