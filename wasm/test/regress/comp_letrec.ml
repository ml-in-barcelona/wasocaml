let id = Sys.opaque_identity
let show name i = print_string name; print_char ' '; print_int i; print_newline ()
let check name b = print_string name; print_string (if b then " ok" else " WRONG"); print_newline ()

let rec take n l = if n = 0 then [] else match l with [] -> [] | x :: l -> x :: take (n - 1) l
let sum l = List.fold_left ( + ) 0 l

let rec ones = 1 :: ones
let () = show "ones" (sum (take 5 ones)); check "ones cyclic" (List.tl ones == ones)

let cycle a b = let rec x = a :: y and y = b :: x in x

let () =
  let l = id cycle 1 2 in
  show "cycle" (sum (take 5 l));
  check "cycle cyclic" (List.tl (List.tl l) == l)

type node = { value : int; next : node; get : unit -> int }

let node n =
  let rec a = { value = n; next = b; get = (fun () -> b.value + n) }
  and b = { value = n * 10; next = a; get = (fun () -> a.value) } in
  a

let () =
  let a = id node 3 in
  show "get" (a.get ());
  show "next get" (a.next.get ());
  check "record cyclic" (a.next.next == a)

let mixed n =
  let rec f x = if x = 0 then List.length (take 3 l) else g (x - 1)
  and g x = f x + n
  and l = n :: l in
  (f, g, l)

let () =
  let f, g, l = id mixed 7 in
  show "f" (f 2);
  show "g" (g 3);
  show "l" (sum (take 3 l))

let closure_in_data n =
  let rec f x = x + n + fst data and data = (n, f) in
  data

let () =
  let n, f = id closure_in_data 5 in
  show "closure in data" (f n)

let lazies n =
  let rec a = lazy (n + fst (Lazy.force b)) and b = lazy (n, a) in
  (a, b)

let () =
  let a, b = id lazies 21 in
  show "lazy" (Lazy.force a);
  check "lazy shared" (snd (Lazy.force b) == a)

let nested n =
  let rec x = let y = n + 1 in print_endline "once"; (y, fun () -> fst x + snd z)
  and z = (n, n * 2) in
  x

let () = show "nested" ((snd (id nested 4)) ())

type farr = { arr : farr array; tag : int }

let in_array n = let rec r = { arr = [| r; r |]; tag = n } in r

let () =
  let r = id in_array 9 in
  show "array" r.arr.(1).arr.(0).tag;
  check "array cyclic" (r.arr.(0) == r)

type shape = Leaf | Tree of { left : shape; label : int; right : shape }

let tree n =
  let rec t = Tree { left = t; label = n; right = Leaf } in
  match t with Tree { left; _ } -> left == t && left != Leaf | Leaf -> false

let () = check "inline record" (id tree 1)
