open! Flambda.Import
module K = Flambda_kind
module P = Flambda_primitive

let unsupported fmt = Misc.fatal_errorf ("Wasoxcaml: unsupported " ^^ fmt)

type repr =
  | Ref
  | Int
  | F64
  | F32
  | I32
  | I64
  | V128

let wasm_type = function
  | Ref -> "eqref"
  | Int | I64 -> "i64"
  | F64 -> "f64"
  | F32 -> "f32"
  | I32 -> "i32"
  | V128 -> "v128"

let repr_of_naked (n : K.Naked_number_kind.t) =
  match n with
  | Naked_immediate -> Int
  | Naked_float -> F64
  | Naked_float32 -> F32
  | Naked_int8 | Naked_int16 | Naked_int32 -> I32
  | Naked_int64 | Naked_nativeint -> I64
  | Naked_vec128 -> V128
  | Naked_vec256 | Naked_vec512 | Naked_mask ->
    unsupported "vectors wider than 128 bits"

let repr_of_kind (k : K.t) =
  match k with
  | Value -> Some Ref
  | Naked_number n -> Some (repr_of_naked n)
  | Region | Rec_info -> None

let repr_of_kind_ws (k : K.With_subkind.t) =
  match K.With_subkind.kind k with
  | Value -> (
    match K.With_subkind.nullable k with
    | Nullable -> Some Ref
    | Non_nullable -> (
      match K.With_subkind.non_null_value_subkind k with
      | Tagged_immediate -> Some Int
      | _ -> Some Ref))
  | kind -> repr_of_kind kind

let repr_opts_of_arity arity = List.map repr_of_kind_ws (Flambda_arity.unarize arity)

let reprs_of_arity arity = List.filter_map Fun.id (repr_opts_of_arity arity)

let repr_of_standard_int (k : K.Standard_int.t) =
  match k with
  | Tagged_immediate | Naked_immediate -> Int
  | Naked_int8 | Naked_int16 | Naked_int32 -> I32
  | Naked_int64 | Naked_nativeint -> I64

let repr_of_standard_int_or_float (k : K.Standard_int_or_float.t) =
  match k with
  | Tagged_immediate | Naked_immediate -> Int
  | Naked_int8 | Naked_int16 | Naked_int32 -> I32
  | Naked_int64 | Naked_nativeint -> I64
  | Naked_float -> F64
  | Naked_float32 -> F32

let repr_of_flat (e : K.flat_suffix_element) =
  match e with
  | Naked_float -> F64
  | Naked_float32 -> F32
  | Naked_int8 | Naked_int16 | Naked_int32 -> I32
  | Naked_int64 | Naked_nativeint -> I64
  | Naked_immediate -> Int
  | Naked_vec128 -> V128
  | Naked_vec256 | Naked_vec512 | Naked_mask ->
    unsupported "vectors wider than 128 bits"

type func_sig =
  { fname : string;
    params : repr list;
    results : repr list
  }

let buf_types = Buffer.create 1024

let buf_imports = Buffer.create 1024

let buf_globals = Buffer.create 1024

let buf_funcs = Buffer.create 65536

let mixed_types : (string, unit) Hashtbl.t = Hashtbl.create 16

let imports : (string, unit) Hashtbl.t = Hashtbl.create 16

let globals : (string, unit) Hashtbl.t = Hashtbl.create 16

let code_sigs : func_sig Code_id.Map.t ref = ref Code_id.Map.empty

let reset () =
  List.iter Buffer.clear [buf_types; buf_imports; buf_globals; buf_funcs];
  Hashtbl.reset mixed_types;
  Hashtbl.reset imports;
  Hashtbl.reset globals;
  code_sigs := Code_id.Map.empty

let sanitize s =
  String.map
    (fun c ->
      match c with
      | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' | '.' -> c
      | _ -> '_')
    s

let symbol_global s =
  let name = "$" ^ sanitize (Linkage_name.to_string (Symbol.linkage_name s)) in
  if not (Hashtbl.mem globals name)
  then (
    Hashtbl.add globals name ();
    Printf.bprintf buf_globals "  (global %s (mut eqref) (ref.null eq))\n" name);
  name

let code_name code_id =
  "$" ^ sanitize (Linkage_name.to_string (Code_id.linkage_name code_id))

let mixed_type (shape : K.Mixed_block_shape.t) =
  let kinds = K.Mixed_block_shape.field_kinds shape in
  let letter (k : K.t) =
    match repr_of_kind k with
    | Some Ref -> "v"
    | Some Int -> "n"
    | Some F64 -> "f"
    | Some F32 -> "s"
    | Some I32 -> "w"
    | Some I64 -> "l"
    | Some V128 -> "x"
    | None -> unsupported "mixed block field"
  in
  let name = "$mixed_" ^ String.concat "" (Array.to_list (Array.map letter kinds)) in
  if not (Hashtbl.mem mixed_types name)
  then (
    Hashtbl.add mixed_types name ();
    let fields =
      Array.to_list kinds
      |> List.map (fun k ->
             let r = Option.get (repr_of_kind k) in
             Printf.sprintf " (field (mut %s))" (wasm_type r))
      |> String.concat ""
    in
    Printf.bprintf buf_types
      "  (type %s (sub final $mixed (struct (field i32)%s)))\n" name fields);
  name

type cont_target =
  | Label of
      { label : string;
        params : (string * repr) option list
      }
  | Return_cont
  | Exn_cont

type fenv =
  { vars : (string * repr) Variable.Map.t;
    conts : cont_target Continuation.Map.t;
    my_closure : Variable.t option;
    results : repr list;
    result_opts : repr option list
  }

type fstate =
  { b : Buffer.t;
    mutable locals : (string * repr) list;
    mutable counter : int
  }

let fresh_counter = ref 0

let fresh_local st prefix repr =
  incr fresh_counter;
  let name = Printf.sprintf "$%s%d" prefix !fresh_counter in
  st.locals <- (name, repr) :: st.locals;
  name

let fresh_label prefix =
  incr fresh_counter;
  Printf.sprintf "$%s%d" prefix !fresh_counter

let ins st fmt = Printf.kbprintf (fun b -> Buffer.add_char b '\n') st.b fmt

let bind_var st env v repr =
  let name = fresh_local st (sanitize (Variable.name v)) repr in
  name, { env with vars = Variable.Map.add v (name, repr) env.vars }

let coerce st ~from ~to_ =
  match from, to_ with
  | a, b when a = b -> ()
  | Ref, Int -> ins st "call $unbox_int"
  | Int, Ref -> ins st "call $box_int"
  | I64, Int -> ins st "call $norm63"
  | Int, I64 -> ()
  | _ -> Misc.fatal_error "Wasoxcaml: impossible coercion"

let const_repr (c : Reg_width_const.t) =
  match Reg_width_const.descr c with
  | Tagged_immediate _ | Naked_immediate _ -> Int
  | Naked_float _ -> F64
  | Naked_float32 _ -> F32
  | Naked_int8 _ | Naked_int16 _ | Naked_int32 _ -> I32
  | Naked_int64 _ | Naked_nativeint _ -> I64
  | Null -> Ref
  | Naked_vec128 _ -> V128
  | Poison _ | Naked_vec256 _ | Naked_vec512 _ | Naked_mask _ ->
    unsupported "constant %a" Reg_width_const.print c

let push_const st (c : Reg_width_const.t) =
  match Reg_width_const.descr c with
  | Tagged_immediate i | Naked_immediate i ->
    ins st "i64.const %Ld" (Target_ocaml_int.to_int64 i)
  | Naked_float f ->
    ins st "i64.const %Ld" (Numeric_types.Float_by_bit_pattern.to_bits f);
    ins st "f64.reinterpret_i64"
  | Naked_float32 f ->
    ins st "i32.const %ld" (Numeric_types.Float32_by_bit_pattern.to_bits f);
    ins st "f32.reinterpret_i32"
  | Naked_int8 i -> ins st "i32.const %d" (Numeric_types.Int8.to_int i)
  | Naked_int16 i -> ins st "i32.const %d" (Numeric_types.Int16.to_int i)
  | Naked_int32 i -> ins st "i32.const %ld" i
  | Naked_int64 i -> ins st "i64.const %Ld" i
  | Naked_nativeint i -> ins st "i64.const %Ld" (Targetint_32_64.to_int64 i)
  | Null -> ins st "ref.null eq"
  | _ -> unsupported "constant %a" Reg_width_const.print c

let simple_repr env s =
  Simple.pattern_match' s
    ~var:(fun v ~coercion:_ ->
      match Variable.Map.find_opt v env.vars with
      | Some (_, r) -> r
      | None -> Misc.fatal_errorf "Wasoxcaml: unbound %a" Variable.print v)
    ~symbol:(fun _ ~coercion:_ -> Ref)
    ~const:const_repr

let push_simple_raw st env s =
  Simple.pattern_match' s
    ~var:(fun v ~coercion:_ ->
      match Variable.Map.find_opt v env.vars with
      | Some (name, r) ->
        ins st "local.get %s" name;
        r
      | None -> (
        match env.my_closure with
        | Some c when Variable.equal c v ->
          ins st "local.get $closure";
          Ref
        | _ -> Misc.fatal_errorf "Wasoxcaml: unbound %a" Variable.print v))
    ~symbol:(fun sym ~coercion:_ ->
      ins st "global.get %s" (symbol_global sym);
      Ref)
    ~const:(fun c ->
      push_const st c;
      const_repr c)

let push_simple st env s repr =
  let from = push_simple_raw st env s in
  coerce st ~from ~to_:repr

let norm63 st = ins st "call $norm63"

let unit_value st = ins st "(ref.i31 (i32.const 0))"

let bool_of_i32 st = ins st "i64.extend_i32_u"

let array_type (k : P.Array_kind.t) =
  match k with
  | Immediates | Gc_ignorable_values | Values -> "$block", Ref, 1
  | Naked_floats -> "$float_array", F64, 0
  | Naked_float32s -> "$float32_array", F32, 0
  | Naked_ints -> "$int_array", Int, 0
  | Naked_int64s | Naked_nativeints -> "$int64_array", I64, 0
  | Naked_int32s | Naked_int8s | Naked_int16s -> "$int32_array", I32, 0
  | Naked_vec128s -> "$vec128_array", V128, 0
  | Naked_vec256s | Naked_vec512s | Naked_masks | Unboxed_product _ ->
    unsupported "array kind %a" P.Array_kind.print k

let load_repr (k : P.Array_load_kind.t) =
  match k with
  | Immediates -> Int
  | Gc_ignorable_values | Values -> Ref
  | Naked_floats -> F64
  | Naked_float32s -> F32
  | Naked_ints -> Int
  | Naked_int64s | Naked_nativeints -> I64
  | Naked_int8s | Naked_int16s | Naked_int32s -> I32
  | Naked_vec128s -> V128
  | Naked_vec256s | Naked_vec512s | Naked_masks ->
    unsupported "array load kind %a" P.Array_load_kind.print k

let set_repr (k : P.Array_set_kind.t) =
  match k with
  | Immediates -> Int
  | Gc_ignorable_values | Values _ -> Ref
  | Naked_floats -> F64
  | Naked_float32s -> F32
  | Naked_ints -> Int
  | Naked_int64s | Naked_nativeints -> I64
  | Naked_int8s | Naked_int16s | Naked_int32s -> I32
  | Naked_vec128s -> V128
  | Naked_vec256s | Naked_vec512s | Naked_masks ->
    unsupported "array set kind %a" P.Array_set_kind.print k

let push_index st env idx offset =
  push_simple st env idx Int;
  ins st "i32.wrap_i64";
  if offset <> 0 then (ins st "i32.const %d" offset; ins st "i32.add")

let field_access (kind : P.Block_access_kind.t) field =
  let field = Target_ocaml_int.to_int field in
  match kind with
  | Values { field_kind; _ } ->
    let r : repr =
      match field_kind with Immediate -> Int | Any_value -> Ref
    in
    `Array ("$block", field + 1, r)
  | Naked_floats _ -> `Array ("$float_array", field, F64)
  | Mixed { shape; field_kind; _ } ->
    let r : repr =
      match field_kind with
      | Value_prefix Immediate -> Int
      | Value_prefix Any_value -> Ref
      | Flat_suffix e -> repr_of_flat e
    in
    let slot = match field_kind with Value_prefix _ -> Ref | Flat_suffix _ -> r in
    `Struct (mixed_type shape, field + 1, r, slot)

let int_binop st (k : K.Standard_int.t) (op : P.binary_int_arith_op) =
  let r = repr_of_standard_int k in
  let t = match r with I32 -> "i32" | _ -> "i64" in
  let name =
    match op with
    | Add -> "add"
    | Sub -> "sub"
    | Mul -> "mul"
    | Div Signed -> "div_s"
    | Div Unsigned -> "div_u"
    | Mod Signed -> "rem_s"
    | Mod Unsigned -> "rem_u"
    | And -> "and"
    | Or -> "or"
    | Xor -> "xor"
  in
  ins st "%s.%s" t name;
  (match k, op with
  | (Tagged_immediate | Naked_immediate), (Add | Sub | Mul | Div _ | Mod _) ->
    norm63 st
  | Naked_int8, _ -> ins st "i32.extend8_s"
  | Naked_int16, _ -> ins st "i32.extend16_s"
  | _ -> ());
  r

let int_shift st env (k : K.Standard_int.t) (op : P.int_shift_op) a b =
  let r = repr_of_standard_int k in
  match r with
  | I32 ->
    push_simple st env a I32;
    push_simple st env b Int;
    ins st "i32.wrap_i64";
    ins st "i32.%s"
      (match op with Lsl -> "shl" | Lsr -> "shr_u" | Asr -> "shr_s");
    (match k with
    | Naked_int8 -> ins st "i32.extend8_s"
    | Naked_int16 -> ins st "i32.extend16_s"
    | _ -> ());
    I32
  | _ ->
    push_simple st env a r;
    (match r, op with
    | Int, Lsr ->
      ins st "i64.const 0x7fffffffffffffff";
      ins st "i64.and"
    | _ -> ());
    push_simple st env b Int;
    ins st "i64.%s"
      (match op with Lsl -> "shl" | Lsr -> "shr_u" | Asr -> "shr_s");
    if r = Int then norm63 st;
    r

let comparison_suffix (c : P.signed_or_unsigned P.comparison) =
  match c with
  | Eq -> "eq"
  | Neq -> "ne"
  | Lt Signed -> "lt_s"
  | Lt Unsigned -> "lt_u"
  | Gt Signed -> "gt_s"
  | Gt Unsigned -> "gt_u"
  | Le Signed -> "le_s"
  | Le Unsigned -> "le_u"
  | Ge Signed -> "ge_s"
  | Ge Unsigned -> "ge_u"

let int_comp st env (k : K.Standard_int.t)
    (behaviour : P.signed_or_unsigned P.comparison_behaviour) a b =
  let r = repr_of_standard_int k in
  let t = match r with I32 -> "i32" | _ -> "i64" in
  let push x =
    push_simple st env x r;
    if r = Int then (ins st "i64.const 1"; ins st "i64.shl")
  in
  match behaviour with
  | Yielding_bool c ->
    push a;
    push b;
    ins st "%s.%s" t (comparison_suffix c);
    bool_of_i32 st;
    Int
  | Yielding_int_like_compare_functions s ->
    let gt, lt =
      match s with Signed -> "gt_s", "lt_s" | Unsigned -> "gt_u", "lt_u"
    in
    push a;
    push b;
    ins st "%s.%s" t gt;
    push a;
    push b;
    ins st "%s.%s" t lt;
    ins st "i32.sub";
    ins st "i64.extend_i32_s";
    Int

let float_comp st env (w : P.float_bitwidth)
    (behaviour : unit P.comparison_behaviour) a b =
  let r, t = match w with Float64 -> F64, "f64" | Float32 -> F32, "f32" in
  let push x = push_simple st env x r in
  match behaviour with
  | Yielding_bool c ->
    push a;
    push b;
    ins st "%s.%s" t
      (match c with
      | Eq -> "eq"
      | Neq -> "ne"
      | Lt () -> "lt"
      | Gt () -> "gt"
      | Le () -> "le"
      | Ge () -> "ge");
    bool_of_i32 st;
    Int
  | Yielding_int_like_compare_functions () ->
    let op o = push a; push b; ins st "%s.%s" t o in
    let self x = push x; push x; ins st "%s.eq" t in
    op "gt";
    op "lt";
    ins st "i32.sub";
    self a;
    ins st "i32.add";
    self b;
    ins st "i32.sub";
    ins st "i64.extend_i32_s";
    Int

let num_conv st (src : K.Standard_int_or_float.t)
    (dst : K.Standard_int_or_float.t) =
  let rs = repr_of_standard_int_or_float src in
  let rd = repr_of_standard_int_or_float dst in
  (match rs, rd with
  | (Int | I64), (Int | I64) -> if rd = Int && rs = I64 then norm63 st
  | (Int | I64), I32 -> ins st "i32.wrap_i64"
  | I32, (Int | I64) -> ins st "i64.extend_i32_s"
  | I32, I32 -> ()
  | (Int | I64), F64 -> ins st "f64.convert_i64_s"
  | (Int | I64), F32 -> ins st "f32.convert_i64_s"
  | I32, F64 -> ins st "f64.convert_i32_s"
  | I32, F32 -> ins st "f32.convert_i32_s"
  | F64, (Int | I64) ->
    ins st "i64.trunc_sat_f64_s";
    if rd = Int then norm63 st
  | F32, (Int | I64) ->
    ins st "i64.trunc_sat_f32_s";
    if rd = Int then norm63 st
  | F64, I32 -> ins st "i32.trunc_sat_f64_s"
  | F32, I32 -> ins st "i32.trunc_sat_f32_s"
  | F64, F32 -> ins st "f32.demote_f64"
  | F32, F64 -> ins st "f64.promote_f32"
  | F64, F64 | F32, F32 -> ()
  | (Ref | V128), _ | _, (Ref | V128) ->
    Misc.fatal_error "Wasoxcaml: bad conversion");
  (match dst with
  | Naked_int8 -> ins st "i32.extend8_s"
  | Naked_int16 -> ins st "i32.extend16_s"
  | _ -> ());
  rd

let box_type (b : K.Boxable_number.t) =
  match b with
  | Naked_float -> "$float", F64
  | Naked_float32 -> "$float32", F32
  | Naked_int32 -> "$int32", I32
  | Naked_int64 -> "$int64", I64
  | Naked_nativeint -> "$nativeint", I64
  | Naked_vec128 -> "$vec128", V128
  | Naked_vec256 | Naked_vec512 | Naked_mask ->
    unsupported "boxed vectors wider than 128 bits"

let primitive st env (p : P.t) : repr option =
  match p with
  | Nullary (Invalid _) ->
    ins st "unreachable";
    Some Ref
  | Nullary (Poll | Cpu_relax | Enter_inlined_apply _) -> None
  | Nullary _ -> unsupported "primitive %a" P.print p
  | Unary (Untag_immediate, x) | Unary (Tag_immediate, x) ->
    push_simple st env x Int;
    Some Int
  | Unary (Opaque_identity _, x) -> Some (push_simple_raw st env x)
  | Unary (Unbox_number b, x) ->
    let ty, r = box_type b in
    push_simple st env x Ref;
    ins st "ref.cast (ref %s)" ty;
    ins st "struct.get %s 0" ty;
    Some r
  | Unary (Box_number (b, _), x) ->
    let ty, r = box_type b in
    push_simple st env x r;
    ins st "struct.new %s" ty;
    Some Ref
  | Unary (Block_load { kind; field; _ }, x) -> (
    push_simple st env x Ref;
    match field_access kind field with
    | `Array (ty, i, r) ->
      ins st "ref.cast (ref %s)" ty;
      ins st "i32.const %d" i;
      ins st "array.get %s" ty;
      if r = Int && ty = "$block" then (ins st "call $unbox_int");
      Some r
    | `Struct (ty, i, r, slot) ->
      ins st "ref.cast (ref %s)" ty;
      ins st "struct.get %s %d" ty i;
      coerce st ~from:slot ~to_:r;
      Some r)
  | Unary (Is_int _, x) -> (
    match simple_repr env x with
    | Int ->
      ins st "i64.const 1";
      Some Int
    | _ ->
      push_simple st env x Ref;
      ins st "call $is_int";
      bool_of_i32 st;
      Some Int)
  | Unary (Get_tag, x) ->
    push_simple st env x Ref;
    ins st "call $get_tag";
    ins st "i64.extend_i32_u";
    Some Int
  | Unary (Array_length (Array_kind k), x) ->
    let ty, _, off = array_type k in
    push_simple st env x Ref;
    ins st "ref.cast (ref %s)" ty;
    ins st "array.len";
    if off <> 0 then (ins st "i32.const %d" off; ins st "i32.sub");
    ins st "i64.extend_i32_u";
    Some Int
  | Unary (Array_length Float_array_opt_dynamic, x) ->
    push_simple st env x Ref;
    ins st "call $array_length";
    Some Int
  | Unary (Int_arith (k, Not), x) ->
    let r = repr_of_standard_int k in
    push_simple st env x r;
    (match r with
    | I32 -> ins st "i32.const -1"; ins st "i32.xor"
    | _ -> ins st "i64.const -1"; ins st "i64.xor");
    Some r
  | Unary (Int_arith (_, Swap_byte_endianness), _) ->
    unsupported "primitive %a" P.print p
  | Unary (Float_arith (w, op), x) ->
    let r, t = match w with Float64 -> F64, "f64" | Float32 -> F32, "f32" in
    push_simple st env x r;
    ins st "%s.%s" t (match op with Abs -> "abs" | Neg -> "neg");
    Some r
  | Unary (Num_conv { src; dst }, x) ->
    push_simple st env x (repr_of_standard_int_or_float src);
    Some (num_conv st src dst)
  | Unary (Boolean_not _, x) ->
    push_simple st env x Int;
    ins st "i64.const 1";
    ins st "i64.xor";
    Some Int
  | Unary ((End_region _ | End_try_region _), _) -> None
  | Unary (Reinterpret_64_bit_word w, x) -> (
    match w with
    | Unboxed_int64_as_unboxed_float64 ->
      push_simple st env x I64;
      ins st "f64.reinterpret_i64";
      Some F64
    | Unboxed_float64_as_unboxed_int64 ->
      push_simple st env x F64;
      ins st "i64.reinterpret_f64";
      Some I64
    | Tagged_int63_as_unboxed_int64 | Unboxed_int64_as_tagged_int63 ->
      unsupported "primitive %a" P.print p)
  | Unary _ -> unsupported "primitive %a" P.print p
  | Binary (Block_set { kind; field; _ }, x, v) -> (
    push_simple st env x Ref;
    match field_access kind field with
    | `Array (ty, i, r) ->
      ins st "ref.cast (ref %s)" ty;
      ins st "i32.const %d" i;
      push_simple st env v (if ty = "$block" then Ref else r);
      ins st "array.set %s" ty;
      unit_value st;
      Some Ref
    | `Struct (ty, i, _, slot) ->
      ins st "ref.cast (ref %s)" ty;
      push_simple st env v slot;
      ins st "struct.set %s %d" ty i;
      unit_value st;
      Some Ref)
  | Binary (Array_load (ak, lk, _), a, i) ->
    let ty, elt, off = array_type ak in
    let r = load_repr lk in
    push_simple st env a Ref;
    ins st "ref.cast (ref %s)" ty;
    push_index st env i off;
    ins st "array.get %s" ty;
    coerce st ~from:elt ~to_:r;
    Some r
  | Binary (Phys_equal c, a, b) ->
    (match simple_repr env a, simple_repr env b with
    | Int, Int ->
      push_simple st env a Int;
      push_simple st env b Int;
      ins st "i64.eq"
    | _ ->
      push_simple st env a Ref;
      push_simple st env b Ref;
      ins st "call $phys_equal");
    (match c with Eq -> () | Neq -> ins st "i32.eqz");
    bool_of_i32 st;
    Some Int
  | Binary (Int_arith (k, op), a, b) ->
    let r = repr_of_standard_int k in
    push_simple st env a r;
    push_simple st env b r;
    Some (int_binop st k op)
  | Binary (Int_shift (k, op), a, b) -> Some (int_shift st env k op a b)
  | Binary (Int_comp (k, behaviour), a, b) ->
    Some (int_comp st env k behaviour a b)
  | Binary (Float_arith (w, op), a, b) ->
    let r, t = match w with Float64 -> F64, "f64" | Float32 -> F32, "f32" in
    push_simple st env a r;
    push_simple st env b r;
    ins st "%s.%s" t
      (match op with Add -> "add" | Sub -> "sub" | Mul -> "mul" | Div -> "div");
    Some r
  | Binary (Float_comp (w, behaviour), a, b) ->
    Some (float_comp st env w behaviour a b)
  | Binary _ -> unsupported "primitive %a" P.print p
  | Ternary (Array_set (ak, sk), a, i, v) ->
    let ty, elt, off = array_type ak in
    push_simple st env a Ref;
    ins st "ref.cast (ref %s)" ty;
    push_index st env i off;
    let r = set_repr sk in
    push_simple st env v r;
    coerce st ~from:r ~to_:elt;
    ins st "array.set %s" ty;
    unit_value st;
    Some Ref
  | Ternary _ | Quaternary _ -> unsupported "primitive %a" P.print p
  | Variadic ((Begin_region _ | Begin_try_region _), _) -> None
  | Variadic (Make_block (Values (tag, _), _, _), fields) ->
    ins st "(ref.i31 (i32.const %d))" (Tag.to_int (Tag.Scannable.to_tag tag));
    List.iter (fun f -> push_simple st env f Ref) fields;
    ins st "array.new_fixed $block %d" (List.length fields + 1);
    Some Ref
  | Variadic (Make_block (Naked_floats, _, _), fields) ->
    List.iter (fun f -> push_simple st env f F64) fields;
    ins st "array.new_fixed $float_array %d" (List.length fields);
    Some Ref
  | Variadic (Make_block (Mixed (tag, shape), _, _), fields) ->
    let ty = mixed_type shape in
    let kinds = K.Mixed_block_shape.field_kinds shape in
    ins st "i32.const %d" (Tag.to_int (Tag.Scannable.to_tag tag));
    List.iteri
      (fun i f -> push_simple st env f (Option.get (repr_of_kind kinds.(i))))
      fields;
    ins st "struct.new %s" ty;
    Some Ref
  | Variadic (Make_array (ak, _, _), elts) ->
    let ty, elt, off = array_type ak in
    if off = 1 then ins st "(ref.i31 (i32.const 0))";
    List.iter (fun e -> push_simple st env e elt) elts;
    ins st "array.new_fixed %s %d" ty (List.length elts + off);
    Some Ref

let set_params st env args params =
  let pairs =
    List.filter_map
      (fun (arg, param) ->
        match param with None -> None | Some p -> Some (arg, p))
      (List.combine args params)
  in
  List.iter (fun (arg, (_, r)) -> push_simple st env arg r) pairs;
  List.iter (fun (_, (name, _)) -> ins st "local.set %s" name) (List.rev pairs)

let push_args st env args reprs =
  List.iter2
    (fun x r -> Option.iter (fun r -> push_simple st env x r) r)
    args reprs

let apply_cont st env ac =
  let k = Apply_cont.continuation ac in
  let args = Apply_cont.args ac in
  match Continuation.Map.find_opt k env.conts with
  | Some (Label { label; params }) ->
    if List.length args <> List.length params
    then Misc.fatal_errorf "Wasoxcaml: arity mismatch on %a" Continuation.print k;
    set_params st env args params;
    ins st "br %s" label
  | Some Return_cont ->
    push_args st env args env.result_opts;
    ins st "return"
  | Some Exn_cont -> ins st "call $raise_unsupported"; ins st "unreachable"
  | None -> Misc.fatal_errorf "Wasoxcaml: unknown continuation %a" Continuation.print k

let bind_params st env params =
  List.fold_left
    (fun (acc, env) bp ->
      match repr_of_kind_ws (Bound_parameter.kind bp) with
      | None -> None :: acc, env
      | Some r ->
        let name, env = bind_var st env (Bound_parameter.var bp) r in
        Some (name, r) :: acc, env)
    ([], env)
    (Bound_parameters.to_list params)
  |> fun (acc, env) -> List.rev acc, env

let rec expr st env e =
  match Expr.descr e with
  | Let l -> let_expr st env l
  | Let_cont lc -> let_cont st env lc
  | Apply a -> apply st env a
  | Apply_cont ac -> apply_cont st env ac
  | Switch s -> switch st env s
  | Invalid _ -> ins st "unreachable"

and let_expr st env l =
  Let.pattern_match' l ~f:(fun bound ~num_occurrences_of_bound_vars:_ ~body ->
      match Bound_pattern.name_mode bound with
      | Phantom | In_types -> expr st env body
      | Normal ->
        let env =
          match bound, Let.defining_expr l with
          | Singleton v, Simple s ->
            let r = push_simple_raw st env s in
            let name, env = bind_var st env (Bound_var.var v) r in
            ins st "local.set %s" name;
            env
          | Singleton v, Prim (p, _) -> (
            match primitive st env p with
            | None -> env
            | Some r ->
              let name, env = bind_var st env (Bound_var.var v) r in
              ins st "local.set %s" name;
              env)
          | Singleton _, Rec_info _ -> env
          | Set_of_closures vars, Set_of_closures (soc, _) ->
            if not (Value_slot.Map.is_empty (Set_of_closures.value_slots soc))
            then unsupported "closures with free variables";
            List.fold_left
              (fun env v ->
                ins st "struct.new $closure";
                let name, env = bind_var st env (Bound_var.var v) Ref in
                ins st "local.set %s" name;
                env)
              env vars
          | Static bound_static, Static_consts consts ->
            static_consts st env bound_static consts
          | _ -> Misc.fatal_errorf "Wasoxcaml: bad let %a" Let.print l
        in
        expr st env body)

and static_consts st env bound_static consts =
  Static_const_group.match_against_bound_static consts bound_static ~init:()
    ~code:(fun () code_id code -> register_code code_id code)
    ~deleted_code:(fun () _ -> ())
    ~set_of_closures:(fun () ~closure_symbols:_ _ -> ())
    ~block_like:(fun () _ _ -> ());
  Static_const_group.match_against_bound_static consts bound_static ~init:()
    ~code:(fun () code_id code -> emit_code code_id code)
    ~deleted_code:(fun () _ -> ())
    ~set_of_closures:(fun () ~closure_symbols soc ->
      if not (Value_slot.Map.is_empty (Set_of_closures.value_slots soc))
      then unsupported "static closures with free variables";
      Function_slot.Lmap.iter
        (fun _ sym ->
          ins st "struct.new $closure";
          ins st "global.set %s" (symbol_global sym))
        closure_symbols)
    ~block_like:(fun () sym const -> static_block st env sym const);
  env

and static_block st env sym (const : Static_const.t) =
  let set () = ins st "global.set %s" (symbol_global sym) in
  let or_var : 'a. 'a Or_variable.t -> repr -> ('a -> unit) -> unit =
   fun x r push ->
    match x with
    | Const c -> push c
    | Var (v, _) -> push_simple st env (Simple.var v) r
  in
  match const with
  | Block (tag, _, _, fields) ->
    ins st "(ref.i31 (i32.const %d))" (Tag.to_int (Tag.Scannable.to_tag tag));
    List.iter
      (fun f -> push_simple st env (Simple.With_debuginfo.simple f) Ref)
      fields;
    ins st "array.new_fixed $block %d" (List.length fields + 1);
    set ()
  | Boxed_float x ->
    or_var x F64 (fun f ->
        ins st "i64.const %Ld" (Numeric_types.Float_by_bit_pattern.to_bits f);
        ins st "f64.reinterpret_i64");
    ins st "struct.new $float";
    set ()
  | Boxed_int64 x ->
    or_var x I64 (fun i -> ins st "i64.const %Ld" i);
    ins st "struct.new $int64";
    set ()
  | Boxed_int32 x ->
    or_var x I32 (fun i -> ins st "i32.const %ld" i);
    ins st "struct.new $int32";
    set ()
  | Immutable_string s ->
    String.iter (fun c -> ins st "i32.const %d" (Char.code c)) s;
    ins st "array.new_fixed $bytes %d" (String.length s);
    set ()
  | Immutable_float_block fs | Immutable_float_array fs ->
    List.iter
      (fun x ->
        or_var x F64 (fun f ->
            ins st "i64.const %Ld" (Numeric_types.Float_by_bit_pattern.to_bits f);
            ins st "f64.reinterpret_i64"))
      fs;
    ins st "array.new_fixed $float_array %d" (List.length fs);
    set ()
  | Immutable_value_array fields ->
    ins st "(ref.i31 (i32.const 0))";
    List.iter
      (fun f -> push_simple st env (Simple.With_debuginfo.simple f) Ref)
      fields;
    ins st "array.new_fixed $block %d" (List.length fields + 1);
    set ()
  | Empty_array _ ->
    ins st "(ref.i31 (i32.const 0))";
    ins st "array.new_fixed $block 1";
    set ()
  | _ -> unsupported "static constant %a" Static_const.print const

and register_code code_id code =
  Function_params_and_body.pattern_match (Code0.params_and_body code)
    ~f:(fun
        ~return_continuation:_
        ~exn_continuation:_
        params
        ~body:_
        ~my_closure:_
        ~is_my_closure_used:_
        ~my_alloc_mode:_
        ~my_depth:_
        ~free_names_of_body:_
      ->
      let params =
        List.filter_map
          (fun bp -> repr_of_kind_ws (Bound_parameter.kind bp))
          (Bound_parameters.to_list params)
      in
      let results =
        reprs_of_arity (Code_metadata.result_arity (Code0.code_metadata code))
      in
      code_sigs :=
        Code_id.Map.add code_id
          { fname = code_name code_id; params; results }
          !code_sigs)

and emit_code code_id code =
  let sg = Code_id.Map.find code_id !code_sigs in
  Function_params_and_body.pattern_match (Code0.params_and_body code)
    ~f:(fun
        ~return_continuation
        ~exn_continuation
        params
        ~body
        ~my_closure
        ~is_my_closure_used:_
        ~my_alloc_mode:_
        ~my_depth:_
        ~free_names_of_body:_
      ->
      let st = { b = Buffer.create 4096; locals = []; counter = 0 } in
      let env =
        { vars = Variable.Map.empty;
          conts =
            Continuation.Map.empty
            |> Continuation.Map.add return_continuation Return_cont
            |> Continuation.Map.add
                 exn_continuation
                 Exn_cont;
          my_closure = Some my_closure;
          results = sg.results;
          result_opts =
            repr_opts_of_arity (Code_metadata.result_arity (Code0.code_metadata code))
        }
      in
      let param_names = ref [] in
      let env =
        List.fold_left
          (fun env bp ->
            match repr_of_kind_ws (Bound_parameter.kind bp) with
            | None -> env
            | Some r ->
              incr fresh_counter;
              let name = Printf.sprintf "$p%d" !fresh_counter in
              param_names := (name, r) :: !param_names;
              { env with
                vars = Variable.Map.add (Bound_parameter.var bp) (name, r) env.vars
              })
          env
          (Bound_parameters.to_list params)
      in
      expr st env body;
      let b = buf_funcs in
      Printf.bprintf b "  (func %s" sg.fname;
      List.iter
        (fun (n, r) -> Printf.bprintf b " (param %s %s)" n (wasm_type r))
        (List.rev !param_names);
      Printf.bprintf b " (param $closure eqref)";
      List.iter (fun r -> Printf.bprintf b " (result %s)" (wasm_type r)) sg.results;
      Buffer.add_char b '\n';
      List.iter
        (fun (n, r) -> Printf.bprintf b "    (local %s %s)\n" n (wasm_type r))
        (List.rev st.locals);
      Buffer.add_buffer b st.b;
      Buffer.add_string b "  )\n")

and let_cont st env (lc : Flambda.Let_cont_expr.t) =
  match lc with
  | Non_recursive { handler; _ } ->
    Non_recursive_let_cont_handler.pattern_match handler ~f:(fun k ~body ->
        let h = Non_recursive_let_cont_handler.handler handler in
        Continuation_handler.pattern_match h ~f:(fun params ~handler:hbody ->
            let ps, henv = bind_params st env params in
            if Continuation_handler.is_exn_handler h
            then (
              let env' = { env with conts = Continuation.Map.add k Exn_cont env.conts } in
              expr st env' body)
            else (
              let label = fresh_label "k" in
              let env' =
                { env with
                  conts = Continuation.Map.add k (Label { label; params = ps }) env.conts
                }
              in
              ins st "block %s" label;
              expr st env' body;
              ins st "end";
              expr st henv hbody)))
  | Recursive handlers ->
    Recursive_let_cont_handlers.pattern_match handlers
      ~f:(fun ~invariant_params ~body conts ->
        match Continuation.Lmap.bindings (Continuation_handlers.to_map conts) with
        | [ (k, h) ] ->
          Continuation_handler.pattern_match h ~f:(fun params ~handler:hbody ->
              let all = Bound_parameters.append invariant_params params in
              let ps, henv = bind_params st env all in
              let entry = fresh_label "entry" in
              let loop = fresh_label "loop" in
              let env_body =
                { env with
                  conts = Continuation.Map.add k (Label { label = entry; params = ps }) env.conts
                }
              in
              let henv =
                { henv with
                  conts = Continuation.Map.add k (Label { label = loop; params = ps }) henv.conts
                }
              in
              ins st "block %s" entry;
              expr st env_body body;
              ins st "end";
              ins st "loop %s" loop;
              expr st henv hbody;
              ins st "end";
              ins st "unreachable")
        | _ -> unsupported "mutually recursive continuations")

and apply st env a =
  let args = Apply_expr.args a in
  let results = reprs_of_arity (Apply_expr.return_arity a) in
  let callee = Apply_expr.callee a in
  let call_name, param_reprs, result_reprs =
    match Apply_expr.call_kind a with
    | Function { function_call = Direct code_id } ->
      let sg =
        match Code_id.Map.find_opt code_id !code_sigs with
        | Some sg -> sg
        | None -> unsupported "calls to other compilation units"
      in
      push_args st env args (repr_opts_of_arity (Apply_expr.args_arity a));
      (match callee with
      | Some c -> push_simple st env c Ref
      | None -> ins st "ref.null eq");
      sg.fname, sg.params, sg.results
    | C_call _ ->
      let name =
        match callee with
        | Some c -> (
          match Simple.must_be_symbol c with
          | Some (s, _) -> Linkage_name.to_string (Symbol.linkage_name s)
          | None -> Misc.fatal_error "Wasoxcaml: C call to a non-symbol")
        | None -> Misc.fatal_error "Wasoxcaml: C call without callee"
      in
      let params = reprs_of_arity (Apply_expr.args_arity a) in
      push_args st env args (repr_opts_of_arity (Apply_expr.args_arity a));
      let fname = "$" ^ sanitize name in
      if not (List.mem name Wasox_runtime.provided || Hashtbl.mem imports name)
      then (
        Hashtbl.add imports name ();
        Printf.bprintf buf_imports "  (import \"env\" \"%s\" (func %s%s%s))\n" name
          fname
          (String.concat ""
             (List.map (fun r -> " (param " ^ wasm_type r ^ ")") params))
          (String.concat ""
             (List.map (fun r -> " (result " ^ wasm_type r ^ ")") results)));
      fname, params, results
    | _ -> unsupported "indirect, method and effect calls"
  in
  ignore param_reprs;
  match Apply_expr.continuation a with
  | Never_returns ->
    ins st "call %s" call_name;
    ins st "unreachable"
  | Return k -> (
    match Continuation.Map.find_opt k env.conts with
    | Some Return_cont when result_reprs = env.results ->
      ins st "return_call %s" call_name
    | target ->
      ins st "call %s" call_name;
      let temps =
        List.map (fun r -> fresh_local st "r" r, r) result_reprs |> List.rev
      in
      List.iter (fun (n, _) -> ins st "local.set %s" n) temps;
      let temps = List.rev temps in
      let push_temp (n, r) to_ =
        ins st "local.get %s" n;
        coerce st ~from:r ~to_
      in
      (match target with
      | Some Return_cont ->
        List.iter2 push_temp temps env.results;
        ins st "return"
      | Some (Label { label; params }) ->
        let params = List.filter_map Fun.id params in
        List.iter2 (fun t (_, r) -> push_temp t r) temps params;
        List.iter (fun (n, _) -> ins st "local.set %s" n) (List.rev params);
        ins st "br %s" label
      | Some Exn_cont | None -> Misc.fatal_error "Wasoxcaml: bad call continuation"))

and switch st env s =
  let scrutinee = Switch_expr.scrutinee s in
  let arms = Target_ocaml_int.Map.bindings (Switch_expr.arms s) in
  let arms = List.map (fun (i, a) -> Target_ocaml_int.to_int i, Switch_arm.action a) arms in
  match arms with
  | [ (_, a) ] -> apply_cont st env a
  | [ (0, a0); (1, a1) ] ->
    push_simple st env scrutinee Int;
    ins st "i32.wrap_i64";
    ins st "if";
    apply_cont st env a1;
    ins st "else";
    apply_cont st env a0;
    ins st "end";
    ins st "unreachable"
  | _ ->
    let max = List.fold_left (fun m (i, _) -> max m i) 0 arms in
    let labels = List.map (fun (i, a) -> i, fresh_label "arm", a) arms in
    let invalid = fresh_label "invalid" in
    let target i =
      match List.find_opt (fun (j, _, _) -> i = j) labels with
      | Some (_, l, _) -> l
      | None -> invalid
    in
    ins st "block %s" invalid;
    List.iter (fun (_, l, _) -> ins st "block %s" l) (List.rev labels);
    push_simple st env scrutinee Int;
    ins st "i32.wrap_i64";
    ins st "br_table %s %s"
      (String.concat " " (List.init (max + 1) target))
      invalid;
    List.iter
      (fun (_, _, a) ->
        ins st "end";
        apply_cont st env a)
      labels;
    ins st "end";
    ins st "unreachable"

let unit ~output flambda_unit =
  reset ();
  let st = { b = Buffer.create 4096; locals = []; counter = 0 } in
  let env =
    { vars = Variable.Map.empty;
      conts =
        Continuation.Map.empty
        |> Continuation.Map.add (Flambda_unit.return_continuation flambda_unit) Return_cont
        |> Continuation.Map.add (Flambda_unit.exn_continuation flambda_unit) Exn_cont;
      my_closure = None;
      results = [Ref];
      result_opts = [Some Ref]
    }
  in
  expr st env (Flambda_unit.body flambda_unit);
  let oc = open_out_bin output in
  output_string oc "(module\n";
  output_string oc Wasox_runtime.types;
  output_string oc (Buffer.contents buf_types);
  output_string oc (Buffer.contents buf_imports);
  output_string oc Wasox_runtime.imports;
  output_string oc (Buffer.contents buf_globals);
  output_string oc Wasox_runtime.funcs;
  output_string oc (Buffer.contents buf_funcs);
  output_string oc "  (func $init (result eqref)\n";
  List.iter
    (fun (n, r) -> Printf.fprintf oc "    (local %s %s)\n" n (wasm_type r))
    (List.rev st.locals);
  output_string oc (Buffer.contents st.b);
  output_string oc "  )\n";
  output_string oc "  (func (export \"main\") (drop (call $init)))\n";
  output_string oc ")\n";
  close_out oc
