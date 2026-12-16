let opaque = Sys.opaque_identity

let check name b =
  print_string name;
  print_string (if b then " ok" else " WRONG");
  print_newline ()

let wrap () =
  let top = opaque max_int and one = opaque 1 in
  let over = top + one in
  check "add wraps" (over < 0 && over = min_int);
  let back = over - one in
  check "sub wraps" (back = max_int && back > 0);
  let twice = top * 2 in
  check "mul wraps" (twice = -2 && twice asr 1 = -1);
  let left = one lsl (Sys.int_size - 1) in
  check "shift wraps" (left = min_int && left / 2 < 0);
  check "div wraps" (min_int / opaque (-1) = min_int);
  check "neg wraps" (-opaque min_int = min_int);
  let shifted = opaque (-1) lsr 0 in
  check "lsr 0" (shifted = -1 && shifted < 0);
  check "lsr 1" (opaque (-1) lsr 1 = max_int);
  let mixed = (top + top) lxor (over + over) in
  check "chain wraps" (mixed = -2 && mixed < 0);
  let r = ref top in
  incr r;
  check "ref wraps" (!r < 0 && !r = over);
  check "wrapped index"
    (match [| 1 |].(over) with
    | exception Invalid_argument _ -> true
    | _ -> false)

let kept = ref []

let keep x = kept := x :: !kept

let both_forms a b =
  let x = a +. b in
  keep x;
  keep x;
  let y = x *. 2. in
  List.iter (Printf.printf "%h ") !kept;
  Printf.printf "%h %h\n" x y

let join c a =
  let x = if c then a +. 1. else a *. 3. in
  let y = if c then 0.5 else x in
  let n = if c then 7 else int_of_float a in
  Printf.printf "%h %h %d\n" (x +. y) y (n + 1)

let loops n =
  let f = ref 0. and i32 = ref 1l and i64 = ref 1L and nat = ref 1n in
  let count = ref 0 and last = ref nan and any = ref (opaque None) in
  for i = 1 to n do
    f := !f +. (1. /. float i);
    i32 := Int32.add (Int32.mul !i32 31l) (Int32.of_int i);
    i64 := Int64.add (Int64.mul !i64 1_000_003L) (Int64.of_int i);
    nat := Nativeint.logxor !nat (Nativeint.of_int i);
    if i land 1 = 0 then begin
      incr count;
      last := !f;
      any := Some !f
    end
  done;
  Printf.printf "%h %ld %Ld %nd %d %h %s\n" !f !i32 !i64 !nat !count !last
    (match !any with None -> "none" | Some x -> Printf.sprintf "%h" x)

let nested n =
  let total = ref 0. in
  for i = 1 to n do
    let row = ref 0. in
    let j = ref 0 in
    while !j < 1500 do
      row := !row +. float (i * !j);
      incr j
    done;
    total := !total +. !row
  done;
  Printf.printf "%h\n" !total

exception Stop of float

let leave limit =
  let sum = ref 0. in
  match
    for i = 1 to 5000 do
      sum := !sum +. float i;
      if !sum > limit then raise (Stop !sum)
    done
  with
  | () -> Printf.printf "end %h\n" !sum
  | exception Stop x -> Printf.printf "stop %h %h\n" x !sum

let captured n =
  let x = float n +. 0.25 in
  let k = n * 3 in
  let f y = (x *. y) +. float k in
  let sum = ref 0. in
  for i = 1 to 2100 do sum := !sum +. f (float i) done;
  Printf.printf "%h %d\n" !sum k

let rec recursive depth acc =
  let total = ref acc in
  for i = 1 to 3 do
    let part = float (i * depth) in
    if depth > 0 then total := recursive (depth - 1) (!total +. part)
  done;
  !total

let switch n =
  let k = match n land 3 with 0 -> 10 | 1 -> n + 5 | 2 -> n * 2 | _ -> -n in
  let x = match k land 3 with 0 -> 1.5 | 1 -> float k | _ -> float n /. 3. in
  Printf.printf "%d %h\n" (k + 1) (x +. 1.)

let not_an_int (b : bool) =
  let r = ref b in
  if opaque true then r := opaque b;
  if !r then "true" else "false"

let floats = [| 1.5; 2.5; 3.5 |]

let array_access i =
  match floats.(i) +. 1. with
  | x -> Printf.printf "%h\n" x
  | exception Invalid_argument _ -> print_endline "out of bounds"

let () =
  wrap ();
  both_forms (opaque 1.5) (opaque 2.25);
  join (opaque true) (opaque 4.);
  join (opaque false) (opaque 4.);
  loops (opaque 2500);
  nested (opaque 4);
  leave (opaque 1e6);
  leave (opaque 1e9);
  captured (opaque 11);
  Printf.printf "%h\n" (recursive (opaque 6) 0.5);
  for i = 0 to 7 do switch (opaque i) done;
  print_endline (not_an_int (opaque false));
  print_endline (not_an_int (Obj.magic (Some 1)));
  array_access (opaque 2);
  array_access (opaque 3);
  array_access (opaque (-1))
