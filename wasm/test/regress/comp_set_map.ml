let sizes n =
  let module S = Set.Make (Int) in
  let module M = Map.Make (Int) in
  let module H = Hashtbl.Make (struct include Int let hash x = x end) in
  let l = List.init n (fun i -> i * i mod 7) in
  let s = List.fold_left (fun s x -> S.add x s) S.empty l in
  let m = List.fold_left (fun m x -> M.add x (x + 1) m) M.empty l in
  let h = H.create 8 in
  List.iter (fun x -> H.replace h x x) l;
  Printf.printf "%d %d %d %d\n" (S.cardinal s) (M.cardinal m) (M.find 4 m)
    (H.length h)

let () = sizes 3; sizes 20
