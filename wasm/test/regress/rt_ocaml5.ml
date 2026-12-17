let check name ok = Printf.printf "%s: %s\n%!" name (if ok then "ok" else "WRONG")

let raised f =
  match f () with
  | _ -> "nothing"
  | exception e -> Printexc.to_string e

type node = { name : string; next : node Lazy.t; all : node array }
type floats = { x : float; y : float }

let rec a = { name = "a"; next = lazy b; all }
and b = { name = "b"; next = lazy a; all }
and all = [| a; b |]

let recursive_values () =
  check "recursive array" (all.(0) == a && a.all.(1) == b);
  check "recursive lazy" (Lazy.force (Lazy.force a.next).next == a);
  let rec l = lazy { name = "l"; next = l; all = [||] } in
  check "lazy in itself" ((Lazy.force l).next == l);
  let rec p = { x = 1.5; y = 2.5 } and f () = p.x +. p.y in
  check "recursive float record" (f () = 4.);
  let rec ones = 1 :: ones in
  check "recursive list" (List.nth ones 1000 = 1);
  let rec e = [||] and g () = Array.length e in
  check "recursive empty array" (g () = 0);
  let generic v = let rec x = [| v |] and g () = Array.length x in g (), x in
  check "recursive generic array"
    (generic 1.5 = (1, [| 1.5 |]) && generic "a" = (1, [| "a" |]))

let lazies () =
  let rec l = lazy (Lazy.force l + 1) in
  print_endline (raised (fun () -> Lazy.force l));
  let n = ref 0 in
  let l = lazy (incr n; if !n < 3 then failwith "early" else !n) in
  print_endline (raised (fun () -> Lazy.force l));
  print_endline (raised (fun () -> Lazy.force l));
  check "lazy after exceptions" (!n = 1);
  let f = lazy (float_of_string "1.5") in
  check "lazy float" (Lazy.force f +. Lazy.force f = 3.);
  let l = Lazy.from_fun (fun () -> lazy 3) in
  check "lazy of lazy" (Lazy.force (Lazy.force l) = 3);
  check "lazy map" (Lazy.force (Lazy.map succ (lazy 1)) = 2)

type counter = { before : int; mutable value : int [@atomic]; after : int }

let atomics () =
  let a = Atomic.make 1 in
  check "exchange" (Atomic.exchange a 5 = 1 && Atomic.get a = 5);
  check "compare_and_set"
    (Atomic.compare_and_set a 5 6 && not (Atomic.compare_and_set a 5 7));
  check "fetch_and_add" (Atomic.fetch_and_add a (-10) = 6 && Atomic.get a = -4);
  Atomic.incr a; Atomic.set a (Atomic.get a * 2); Atomic.decr a;
  check "incr and decr" (Atomic.get a = -7);
  let c = Atomic.make_contended "x" in
  Atomic.set c "y";
  check "contended" (Atomic.get c = "y");
  let r = { before = 1; value = 2; after = 3 } in
  let old = Atomic.Loc.fetch_and_add [%atomic.loc r.value] 40 in
  check "field" ((old, r.value, r.before, r.after) = (2, 42, 1, 3));
  check "field compare_and_set"
    (Atomic.Loc.compare_and_set [%atomic.loc r.value] 42 0 && r.value = 0)

let domains () =
  let key = Domain.DLS.new_key (fun () -> ref 0) in
  let others = List.init 20 (fun i -> Domain.DLS.new_key (fun () -> i)) in
  incr (Domain.DLS.get key);
  check "local storage"
    (!(Domain.DLS.get key) = 1
     && List.mapi (fun i k -> Domain.DLS.get k = i) others
        |> List.for_all Fun.id);
  Domain.DLS.set (List.hd others) 7;
  check "local storage set" (Domain.DLS.get (List.hd others) = 7);
  check "main domain" (Domain.is_main_domain () && (Domain.self () :> int) = 0);
  let m = Mutex.create () in
  Mutex.lock m;
  check "try_lock" (not (Mutex.try_lock m));
  print_endline (raised (fun () -> Mutex.lock m));
  Mutex.unlock m;
  print_endline (raised (fun () -> Mutex.unlock m));
  check "protect" (Mutex.protect m (fun () -> 3) = 3 && Mutex.try_lock m);
  let m' = Mutex.create () in
  check "compare mutexes" (m = m && m <> m' && compare m m' = - (compare m' m));
  let c = Condition.create () in
  check "compare conditions" ((m, c) = (m, c) && c <> Condition.create ());
  Condition.signal c; Condition.broadcast c

let digests () =
  let text n = String.init n (fun i -> Char.chr (i * 7 land 255)) in
  List.iter
    (fun n ->
      let s = text n in
      Printf.printf "%d %s %s %s %s\n" n
        (Digest.to_hex (Digest.string s))
        (Digest.BLAKE128.to_hex (Digest.BLAKE128.string s))
        (Digest.BLAKE256.to_hex (Digest.BLAKE256.string s))
        (Digest.BLAKE512.to_hex (Digest.BLAKE512.bytes (Bytes.of_string s))))
    [ 0; 1; 3; 127; 128; 129; 255; 256; 257; 1000 ];
  print_endline
    (Digest.BLAKE256.to_hex (Digest.BLAKE256.substring (text 600) 100 300))

let random () =
  Random.init 42;
  let s = Random.get_state () in
  for _ = 1 to 5 do
    Printf.printf "%d %b %ld %Ld %.10f %s\n"
      (Random.int 1000) (Random.bool ()) (Random.int32 1000000l)
      (Random.int64 1000000000000L) (Random.float 1.)
      (Random.State.to_binary_string (Random.State.split s) |> String.escaped)
  done;
  let t = Random.State.copy s in
  check "copied state" (Random.State.bits64 s = Random.State.bits64 t);
  check "compare states" (s = t && compare s t = 0);
  Printf.printf "%d\n" (Hashtbl.hash s);
  ignore (Random.State.bits64 t);
  check "different states" (s <> t && compare s t = - (compare t s))

let int64s_length : (int64, _, _) Bigarray.Array1.t -> int =
  Bigarray.Array1.dim

let bigarrays () =
  let open Bigarray in
  let a = Array1.init Int64 C_layout 4 Int64.of_int in
  let b = Array1.create Int64 C_layout 4 in
  Array1.blit a b;
  check "bigarray" (a = b && Array1.dim a = 4 && a.{3} = 3L);
  check "bigarray length" (int64s_length a = 4);
  Array1.fill b 7L;
  check "bigarray fill" (b.{0} = 7L && b.{3} = 7L && compare a b < 0);
  check "bigarray kind"
    (Array1.kind a = Int64 && Array1.layout a = C_layout
     && Genarray.num_dims (genarray_of_array1 a) = 1
     && Genarray.dims (genarray_of_array1 a) = [| 4 |]);
  print_endline (raised (fun () -> a.{4}));
  print_endline (raised (fun () -> Array1.blit a (Array1.create Int64 C_layout 3)))

external make_vect : int -> 'a -> 'a array = "caml_make_vect"

let arrays () =
  check "old primitive name" (make_vect 2 'a' = [| 'a'; 'a' |]);
  let f = Float.Array.make 5 1.5 in
  Float.Array.fill f 1 2 3.;
  Float.Array.fill f 5 0 9.;
  let g = Float.Array.concat [ f; Float.Array.sub f 0 2; Float.Array.append f f ] in
  Float.Array.iter (Printf.printf "%g ") g;
  print_newline ();
  check "empty float array" (Float.Array.length (Float.Array.make 0 1.) = 0);
  print_endline (raised (fun () -> Float.Array.make (-1) 0.));
  print_endline (raised (fun () -> Array.make (-1) 0));
  let d = Dynarray.create () in
  for i = 1 to 100 do Dynarray.add_last d (float_of_int i) done;
  check "dynarray" (Dynarray.fold_left ( +. ) 0. d = 5050.);
  Printf.printf "%d %d\n" (String.hash "hello") (String.seeded_hash 7 "hello, world");
  check "getenv_opt" (Sys.getenv_opt "WASOCAML_NOT_SET" = None);
  let v, work = Gc.ramp_up (fun () -> 5) in
  Gc.ramp_down work;
  check "ramp_up" (v = 5);
  print_endline (raised (fun () -> Gc.ramp_up (fun () -> failwith "inside")));
  if Array.length Sys.argv > 100 then
    check "file" (Sys.is_regular_file "x")

let () =
  recursive_values (); lazies (); atomics (); domains (); digests ();
  random (); bigarrays (); arrays ()
