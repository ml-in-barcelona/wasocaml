let make n = object method get = n method next = n + 1 end

class type counter = object method incr : int method get : int end

module Make (X : sig val start : int end) = struct
  class c : counter = object
    val mutable n = X.start
    method incr = n <- n + 1; n
    method get = n
  end
end

module A = Make (struct let start = 10 end)
module B = Make (struct let start = 20 end)

let repeat n =
  let total = ref 0 in
  for i = 1 to n do
    let module C = Make (struct let start = i end) in
    let o = new C.c in
    total := !total + o#incr + (object method v = i end)#v
  done;
  !total

let () =
  Printf.printf "%d %d\n" (make 1)#get (make 2)#next;
  let a = new A.c and b = new B.c in
  Printf.printf "%d %d %d %d\n" a#incr a#incr b#incr b#get;
  Printf.printf "%d\n" (repeat 5)

let choose (c : bool) = if c then "true" else "false"

let count (c : bool ref) =
  let n = ref 0 in
  while !c do incr n; c := false done;
  !n

let () =
  List.iter
    (fun c -> Printf.printf "%s %d\n" (choose c) (count (ref c)))
    [ true; false; Obj.magic (Some 1); Obj.magic "x"; Obj.magic (-1) ]
