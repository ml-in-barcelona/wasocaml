let () =
  let n = arg () in
  let rounds = 100_000_000 / n in
  let a = A.init n in
  let add = A.adder #1.0 in
  let acc = { A.c = 0. } in
  for _ = 1 to rounds do
    for i = 0 to n - 1 do
      let v = A.step (A.fget a i) in
      A.fset a i v;
      add acc (box v)
    done
  done;
  print_float acc.A.c
