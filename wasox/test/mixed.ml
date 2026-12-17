type body = { id : int; mutable x : float#; mutable y : float#; mutable z : float#;
              mutable vx : float#; mutable vy : float#; mutable vz : float# }
let () =
  let n = arg () in
  let rounds = 200_000_000 / n in
  let a = make_vect n { id = 0; x = #0.; y = #0.; z = #0.; vx = #0.; vy = #0.; vz = #0. } in
  for i = 0 to n - 1 do
    let f = unbox (float_of_int i) in
    unsafe_set a i { id = i; x = f; y = f; z = f; vx = #0.5; vy = #0.25; vz = #0.125 }
  done;
  let acc = { c = 0. } in
  for _ = 1 to rounds do
    for i = 0 to n - 1 do
      let p = unsafe_get a i in
      p.x <- unbox (box p.x +. box p.vx *. 0.01);
      p.y <- unbox (box p.y +. box p.vy *. 0.01);
      p.z <- unbox (box p.z +. box p.vz *. 0.01);
      p.vx <- unbox (box p.vx -. box p.x *. 1e-9);
      acc.c <- acc.c +. box p.x
    done
  done;
  print_int (unsafe_get a (n - 1)).id;
  print_float acc.c
