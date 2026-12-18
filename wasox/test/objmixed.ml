external obj_tag : 'a -> int = "caml_obj_tag"
external dup : 'a -> 'a = "caml_obj_dup"
external with_tag : int -> 'a -> 'a = "caml_obj_with_tag"
external i64_of_int : int -> int64_u = "%int64#_of_int"
external int_of_i64 : int64_u -> int = "%int_of_int64#"
external i32_of_int : int -> int32_u = "%int32#_of_int"
external int_of_i32 : int32_u -> int = "%int_of_int32#"
external s_of_int : int -> float32_u = "%float32#_of_int"
external int_of_s : float32_u -> int = "%int_of_float32#"
type a = { mutable x : int; mutable f : float# }
type b = { s : int option; mutable w : int32_u; mutable l : int64_u; mutable g : float32_u }
type m = { mf : float#; next : m; id : int }
type v = B of int | A of int * float# * v
let[@inline never] rec_record n =
  let rec r = { mf = #1.5; next = r; id = n } in
  r
let[@inline never] rec_variant n =
  let rec x = A (n, #2.5, x) in
  x
let () =
  let n = arg () in
  let a = { x = n; f = #2.5 } in
  let a' = dup a in
  a.x <- 7; a.f <- #9.5;
  print_int (obj_tag a');
  print_int a'.x;
  print_float (box a'.f);
  let a5 = with_tag 5 a in
  print_int (obj_tag a5);
  print_int (obj_tag a);
  print_float (box a5.f);
  let b = { s = Some n; w = i32_of_int 3; l = i64_of_int (n * 1000); g = s_of_int 4 } in
  let b' = dup b in
  b.w <- i32_of_int 30; b.l <- i64_of_int 0; b.g <- s_of_int 40;
  print_int (int_of_i32 b'.w);
  print_int (int_of_i64 b'.l);
  print_int (int_of_s b'.g);
  print_int (match b'.s with Some k -> k | None -> -1);
  print_int (obj_tag (with_tag 3 b));
  let r = rec_record n in
  print_int r.next.next.id;
  print_float (box r.next.mf);
  print_int (obj_tag r);
  match rec_variant n with
  | A (k, f, A (k', _, _)) -> print_int (k + k'); print_float (box f)
  | _ -> print_int (-1)
