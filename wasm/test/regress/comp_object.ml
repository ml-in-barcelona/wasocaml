let id = Sys.opaque_identity
let show name i = print_string name; print_char ' '; print_int i; print_newline ()

class counter init = object (self)
  val mutable count = init
  val step = 2
  method get = count
  method incr = count <- count + step
  method twice = self#incr; self#incr
  method add a b c = count <- count + a + b + c; self
  method copy = {< count = 100 >}
end

class named name = object (self)
  inherit counter 10 as super
  method name : string = name
  method! incr = super#incr; super#incr
  method describe = self#name ^ " " ^ string_of_int self#get
end

class virtual shape = object (self)
  method virtual area : int
  method double = 2 * self#area
end

class square n = object inherit shape method area = n * n end

let () =
  let c = id (new counter 1) in
  c#twice;
  show "counter" c#get;
  show "chain" ((c#add 1 2 3)#add 4 5 6)#get;
  let copy = c#copy in
  copy#incr;
  show "copy" copy#get;
  show "original" c#get;
  let n = id (new named "n") in
  n#twice;
  print_endline n#describe;
  show "virtual" (id (new square 3))#double;
  let counters = [ (n :> counter); c ] in
  show "polymorphic" (List.fold_left (fun acc o -> acc + o#get) 0 counters)

let () =
  let o = object method zero = 0 method one = 1 method a x = x * 2 method b = "b" end in
  show "immediate" (o#a (id 4) + o#one + o#zero);
  print_endline o#b;
  let call o = o#m 3 in
  show "public 1" (call (object method m x = x + 1 end));
  show "public 2" (call (object method other = 0 method m x = x * 10 method z = 1 end))
