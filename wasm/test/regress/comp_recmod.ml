module rec Even : sig val test : int -> bool val lazy_one : int Lazy.t module Sub : sig val name : unit -> string end end = struct
  let test n = n = 0 || Odd.test (n - 1)
  let lazy_one = lazy (if Odd.test 1 then 1 else 2)
  module Sub = struct let name () = "even" ^ Odd.suffix () end
end
and Odd : sig val test : int -> bool val suffix : unit -> string end = struct
  let test n = n <> 0 && Even.test (n - 1)
  let suffix () = "!"
end
module rec A : sig class c : object method v : int method next : B.d end end = struct
  class c = object method v = 1 method next = new B.d end
end
and B : sig class d : object method w : int end end = struct
  class d = object method w = (new A.c)#v + 1 end
end
module rec Tree : sig type t = Leaf of string | Node of Trees.t val size : t -> int end = struct
  type t = Leaf of string | Node of Trees.t
  let size = function Leaf _ -> 1 | Node s -> Trees.fold (fun t n -> Tree.size t + n) s 0
end
and Trees : Set.S with type elt = Tree.t = Set.Make (struct type t = Tree.t let compare = compare end)
let () =
  print_endline (string_of_bool (Even.test (Sys.opaque_identity 10)));
  print_int (Lazy.force Even.lazy_one); print_endline (Even.Sub.name ());
  print_int (new A.c)#next#w; print_newline ();
  print_int (Tree.size (Node (Trees.of_list [Leaf "a"; Leaf "b"; Node (Trees.singleton (Leaf "c"))]))); print_newline ();
  match (let module M = struct module rec X : sig val f : unit -> int end = struct let v = X.f () let f () = v end end in M.X.f ()) with
  | n -> print_int n
  | exception Undefined_recursive_module _ -> print_endline "undefined"
