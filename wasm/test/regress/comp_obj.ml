let id = Sys.opaque_identity
let show name i = print_string name; print_char ' '; print_int i; print_newline ()

let probe name (o : Obj.t) =
  show (name ^ " size") (Obj.size o);
  show (name ^ " tag") (Obj.tag o);
  show (name ^ " first") (Obj.obj (Obj.field o 0));
  Obj.set_field o 1 (Obj.repr 42);
  show (name ^ " last") (Obj.obj (Obj.field o (Obj.size o - 1)));
  show (name ^ " set") (Obj.obj (Obj.field o 1))

let () =
  probe "tuple" (Obj.repr (id (246, 2, 3)));
  probe "array" (Obj.repr (id [| 246; 2; 3 |]));
  let tuple = id (1, 2) and array = id [| 1; 2 |] in
  Obj.set_field (Obj.repr tuple) 0 (Obj.repr 7);
  Obj.set_field (Obj.repr array) 0 (Obj.repr 8);
  show "tuple after" (fst tuple);
  show "array after" array.(0);
  show "array length" (Array.length array)

let force name first =
  let l = lazy (id [| first; 5 |]) in
  let a = Lazy.force (id l) in
  let b = Lazy.force l in
  show name (a.(0) + b.(1));
  let c = Lazy.force (Lazy.from_val (id [| first; 6 |])) in
  show name (c.(0) + c.(1))

let () =
  force "lazy 246" 246;
  force "forward 250" 250
