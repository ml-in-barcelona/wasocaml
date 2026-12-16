type eq =
  | Eq : 'a * 'a -> eq
  | Neq : 'a * 'a -> eq
  | StrictEq : 'a * 'a -> eq
  | StrictNeq : 'a * 'a -> eq
  | Ok : bool -> eq
  | Approx : float * float -> eq
  | ApproxThreshold : float * float * float -> eq
  | ThrowAny : (unit -> unit) -> eq
  | Fail : unit -> eq
  | FailWith : string -> eq

type pair_suites = (string * (unit -> eq)) list

let close_enough ?(threshold = 0.0000001) a b = abs_float (a -. b) < threshold

let passes = function
  | Eq (a, b) -> compare a b = 0
  | StrictEq (a, b) -> compare a b = 0
  | Neq (a, b) -> compare a b <> 0
  | StrictNeq (a, b) -> compare a b <> 0
  | Ok b -> b
  | Approx (a, b) -> close_enough a b
  | ApproxThreshold (threshold, a, b) -> close_enough ~threshold a b
  | ThrowAny f -> ( match f () with () -> false | exception _ -> true )
  | Fail () | FailWith _ -> false

let report suite name f =
  let result =
    match passes (f ()) with
    | true -> "ok"
    | false -> "WRONG"
    | exception e -> "raised " ^ Printexc.to_string e
  in
  Printf.printf "%s: %s: %s\n%!" suite name result

let from_pair_suites suite tests =
  List.iter (fun (name, f) -> report suite name f) tests

let from_suites suite tests =
  List.iter (fun (name, f) -> report suite name (fun () -> f (); Ok true)) tests

let add suites test_id loc test =
  incr test_id;
  suites := (loc ^ " id " ^ string_of_int !test_id, fun _ -> test) :: !suites

let eq_suites ~test_id ~suites loc x y = add suites test_id loc (Eq (x, y))

let bool_suites ~test_id ~suites loc x = add suites test_id loc (Ok x)

let throw_suites ~test_id ~suites loc x = add suites test_id loc (ThrowAny x)
