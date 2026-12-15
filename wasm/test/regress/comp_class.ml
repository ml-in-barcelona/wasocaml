let id = Sys.opaque_identity

class ['a] stack = object
  val mutable items : 'a list = []
  method push x = items <- x :: items
  method pop =
    match items with
    | [] -> raise Not_found
    | x :: rest -> items <- rest; x
  method size = List.length items
end

let local n =
  let module M = struct
    class c = object
      inherit [int] stack
      method v : int = n
      initializer print_endline "init"
    end
  end in
  (new M.c :> < v : int; push : int -> unit; pop : int; size : int >)

class a = object (self)
  method f = 1.5
  method g = self#f +. 1.
  method private p = 3
  method q = self#p
end

class b = object
  inherit a as super
  method! f = super#f *. 2.
end

let half x y = x /. 2. +. y
let three = 3.
let apply f x = f x

class measure = object (self)
  val mutable scale = 2.5
  val offset = 0.5
  method scale = scale
  method set_scale x = scale <- x
  method private shift x = x +. offset
  method value = self#shift scale
  method halved = half three
  method applied = apply (half 4.) scale
  method constant = 6.25
  method with_scale x = {< scale = x >}
end

class shifted = object
  inherit measure as super
  val offset = 10.
  method! value = super#value *. offset
end

let show x = print_float x; print_newline ()

let () =
  let s = local 5 in
  s#push 1;
  s#push s#v;
  print_int (s#pop + s#size);
  print_newline ();
  (try ignore (id s)#pop; ignore s#pop with Not_found -> print_endline "empty");
  show (id (new b))#g;
  print_int (new b)#q;
  print_newline ();
  print_endline (string_of_bool (compare (new a) (new a) = 0));
  let o = object method x = 2.5 end in
  show o#x;
  print_int (Oo.id (Oo.copy o) - Oo.id o);
  print_newline ()

let () =
  let test (m : measure) =
    show m#value;
    show (m#halved 1.);
    show m#applied;
    show m#constant;
    let copy = m#with_scale 8. in
    m#set_scale 4.;
    show copy#value;
    show m#value;
    show (Oo.copy m)#scale
  in
  test (id (new measure));
  test (id (new shifted :> measure))
