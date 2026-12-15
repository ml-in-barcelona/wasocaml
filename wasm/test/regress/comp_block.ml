let id = Sys.opaque_identity
let show name i = print_string name; print_char ' '; print_int i; print_newline ()
let check name b = print_string name; print_string (if b then " ok" else " WRONG"); print_newline ()

let force_twice name l f =
  let a = Lazy.force l in
  let b = Lazy.force l in
  check name (a == b && f a)

let () =
  force_twice "lazy int" (lazy (print_endline "forced"; id 3)) (fun x -> x = 3);
  force_twice "lazy string" (lazy (id "abc")) (fun s -> String.length s = 3);
  force_twice "lazy float" (lazy (id 2.5)) (fun x -> x = 2.5);
  force_twice "lazy closure" (lazy (id (fun x -> x + 1))) (fun f -> f 1 = 2);
  force_twice "lazy array 246" (lazy (id [| 246; 1 |])) (fun a -> a.(0) = 246 && a.(1) = 1);
  force_twice "lazy array 250" (lazy (id [| 250; 1 |])) (fun a -> a.(0) = 250 && a.(1) = 1);
  force_twice "lazy list" (lazy (id [ 1; 2 ])) (fun l -> List.length l = 2);
  let from_val = Lazy.from_val (id [| 250; 17 |]) in
  show "from_val" (Lazy.force from_val).(1);
  let failing = lazy (if id true then failwith "no" else 1) in
  let attempt () = match Lazy.force failing with _ -> "WRONG" | exception Failure m -> m in
  print_endline (attempt () ^ attempt ())

let () =
  let block = Obj.repr (id (1, 2, 3)) in
  show "Obj.size" (Obj.size block);
  show "Obj.tag" (Obj.tag block);
  show "Obj.field" (Obj.obj (Obj.field block 2));
  Obj.set_field block 0 (Obj.repr 9);
  show "Obj.set_field" (Obj.obj (Obj.field block 0));
  show "tag after" (Obj.tag block);
  show "array size" (Obj.size (Obj.repr (id [| 4; 5 |])));
  show "array tag" (Obj.tag (Obj.repr (id [| 4; 5 |])));
  let empty = id [||] in
  show "empty" (Array.length empty);
  show "append" (Array.length (Array.append empty [| 1 |]))

type big = { a : int; b : int; c : int; d : int; e : int; f : int; mutable g : int; h : int }

let () =
  let r = id { a = 1; b = 2; c = 3; d = 4; e = 5; f = 6; g = 7; h = 8 } in
  let s = { r with a = 10 } in
  s.g <- 70;
  show "with" (s.a + s.b + s.h + s.g);
  show "original" (r.a + r.g)

type t = A | B | C of int | D of string | E of { x : int; y : int } | F

let name = function
  | A -> "A" | B -> "B" | C n -> "C" ^ string_of_int n | D s -> "D" ^ s
  | E { x; y } -> "E" ^ string_of_int (x + y) | F -> "F"

let partial = function C _ -> 1 | F -> 2 | _ -> 3

let () =
  let all = [ A; B; C 3; D "d"; E { x = 1; y = 2 }; F ] in
  print_endline (String.concat " " (List.map name all));
  List.iter (fun v -> print_int (partial v)) all;
  print_newline ();
  let f = function 0 -> "zero" | 1 -> "one" | 5 -> "five" | -3 -> "minus" | 1000 -> "mille" | _ -> "other" in
  print_endline (String.concat " " (List.map f [ 0; 1; 2; 5; -3; -4; 1000; 1001; max_int; min_int ]));
  let g = function 'a' .. 'f' -> 1 | '0' .. '9' -> 2 | '\200' .. '\255' -> 3 | _ -> 4 in
  List.iter (fun c -> print_int (g c)) [ 'a'; 'f'; 'g'; '0'; '\199'; '\200'; '\255' ];
  print_newline ();
  let h = function `Foo -> 1 | `Bar n -> n | `Baz -> 3 in
  show "variants" (h (id `Foo) + h (id (`Bar 10)) + h (id `Baz))

let () =
  let trace = ref [] in
  let f n = trace := n :: !trace; n in
  let r = (f 1, f 2) in
  ignore (id r);
  let x = ref 1 in
  let y = !x in
  x := 5;
  show "sequence" (y + !x);
  show "evaluation order" (List.fold_left (fun acc n -> (acc * 10) + n) 0 !trace);
  let i = ref 0 in
  while (incr i; !i < 5) do trace := !i :: !trace done;
  show "while" (List.length !trace)
