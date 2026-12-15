let ( .%() ) a i = a.(i)
let ( .%()<- ) a i x = a.(i) <- x
let ( .%[] ) a i = a.(i) + 10
let ( .%[]<- ) a i x = a.(i) <- x + 10
let ( .%{} ) a i = a.(i) + 20
let ( .%{}<- ) a i x = a.(i) <- x + 20
let ( .%(;..) ) a i = Array.fold_left (fun n i -> n + a.(i)) 100 i
let ( .%[;..] ) a i = Array.fold_left (fun n i -> n + a.(i)) 200 i
let ( .%{;..} ) a i = Array.fold_left (fun n i -> n + a.(i)) 300 i

module M = struct
  let ( .@() ) a i = a.(i) - 1
  let ( .@[] ) a i = a.(i) - 2
  let ( .@{} ) a i = a.(i) - 3
  let ( let* ) x f = f x
  let ( and* ) x y = (x, y * 10)
  let ( |-.: ) x y = x - y
  let ( ||.: ) x y = x * y
  let f' x = x + 1
  let f_ x = x + 2
end

let () =
  let a = [| 1; 2; 3 |] in
  Printf.printf "%d %d %d\n" a.%(1) a.%[1] a.%{1};
  Printf.printf "%d %d %d\n" a.%(0; 1) a.%[0; 2] a.%{1; 2};
  a.%(0) <- 5;
  a.%[1] <- 5;
  a.%{2} <- 5;
  Printf.printf "%d %d %d\n" a.(0) a.(1) a.(2);
  let open M in
  Printf.printf "%d %d %d\n" a.@(0) a.@[0] a.@{0};
  Printf.printf "%d\n" (let* x = 3 and* y = 4 in x - y);
  Printf.printf "%d %d %d %d\n" (7 |-.: 2) (7 ||.: 2) (f' 1) (f_ 1);
  List.iter (fun f -> Printf.printf "%d " (f a 1))
    [ ( .%() ); ( .%[] ); ( .%{} ); ( .@() ); ( .@[] ); ( .@{} ) ];
  print_newline ()
