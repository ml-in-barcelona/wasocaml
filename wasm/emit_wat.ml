open Wstate
module Type = Wtype

[@@@ocaml.warning "-23"]
[@@@ocaml.warning "-37"]
[@@@ocaml.warning "-32"]

let print_list f sep ppf l =
  Format.pp_print_list
    ~pp_sep:(fun ppf () -> Format.fprintf ppf "%s@ " sep)
    f ppf l

let ref_eq = Type.Rvar Eq

open Wident
open Wmodule

module Conv = struct
  type top_env =
    { offsets : Wasm_closure_offsets.t
    ; recursive_functions : Variable.Set.t
    }

  let recursive_functions (program : Flambda.program) =
    let module Components = Strongly_connected_components.Make (Variable) in
    let functions =
      List.concat_map
        (fun (set : Flambda.set_of_closures) ->
            Variable.Map.bindings set.function_decls.funs )
        (Flambda_utils.all_sets_of_closures program)
    in
    let by_symbol =
      List.fold_left
        (fun map (name, _) ->
            let symbol = Compilenv.closure_symbol (Closure_id.wrap name) in
            Symbol.Map.add symbol name map )
        Symbol.Map.empty functions
    in
    let names = Variable.Set.of_list (List.map fst functions) in
    let references (declaration : Flambda.function_declaration) =
      let found = ref declaration.free_variables in
      let add name = found := Variable.Set.add name !found in
      let add_closure closure_id = add (Closure_id.unwrap closure_id) in
      Flambda_iterators.iter
        (fun (expr : Flambda.t) ->
            match expr with
            | Apply { kind = Direct closure_id; _ } -> add_closure closure_id
            | _ -> () )
        (fun (named : Flambda.named) ->
            match named with
            | Symbol symbol ->
              Option.iter add (Symbol.Map.find_opt symbol by_symbol)
            | Project_closure { closure_id; _ } -> add_closure closure_id
            | Move_within_set_of_closures { move_to; _ } -> add_closure move_to
            | _ -> () )
        declaration.body;
      Variable.Set.inter names !found
    in
    let graph = Variable.Map.map references (Variable.Map.of_list functions) in
    Array.fold_left
      (fun recursive (component : Components.component) ->
          match component with
          | No_loop _ -> recursive
          | Has_loop names ->
            Variable.Set.union recursive (Variable.Set.of_list names) )
      Variable.Set.empty
      (Components.connected_components_sorted_from_roots_to_leaf graph)

  let runtime_call name args : Expr.t =
    let arity = List.length args in
    State.add_runtime_import { name; arity };
    let func_type =
      Type.Var.
        { params = List.init arity (fun _ -> Type.Var.C_import_atom.Val)
        ; results = [ Val ]
        }
    in
    State.add_c_import_func_type func_type;
    Call
      { typ = Type.Var.C_import_func func_type
      ; func = Runtime name
      ; args
      ; tail = false
      }

  let exn_pending = Global.S "caml_exn_pending"

  let exn_value = Global.S "caml_exn_value"

  module type Exceptions = sig
    type handler
    val toplevel : handler
    val escape : (Expr.t -> Expr.no_return) -> handler
    val function_return : handler
    val raise : handler -> Expr.t -> Expr.no_return
    val try_with :
      local:Local.var -> body:(handler -> Expr.t) -> handler:Expr.t -> Expr.t
    val function_body_value : Expr.t -> Type.atom -> Expr.function_body
    val function_call_handling : handler -> tail:bool -> Expr.t -> Expr.t

    val func_result_type : Type.atom list -> Type.atom list
  end

  module Exceptions_native : Exceptions = struct
    type handler = unit
    let toplevel = ()
    let escape _ = ()
    let function_return = ()

    let func_result_type t = t

    let raise () (e : Expr.t) : Expr.no_return = Throw e
    let try_with ~local ~body ~handler : Expr.t =
      Try
        { body = body ()
        ; param = (local, ref_eq)
        ; handler
        ; result_typ = ref_eq
        }
    let function_body_value e t : Expr.function_body = Value [ (e, t) ]
    let function_call_handling () ~tail:_ e = e
  end

  module Exceptions_multi_return : Exceptions = struct
    type handler =
      | Toplevel
      | Function_return
      | Block of Block_id.t
      | Escape of (Expr.t -> Expr.no_return)

    let toplevel = Toplevel
    let escape raise = Escape raise
    let function_return = Function_return

    let func_result_type t : Type.atom list = I32 :: t

    let no_exception_i32 : Expr.t = I32 0l
    let exception_i32 : Expr.t = I32 1l

    let raise handler (e : Expr.t) : Expr.no_return =
      match handler with
      | Toplevel ->
        NR_seq
          ( [ NV_drop (runtime_call "caml_fatal_uncaught_exception" [ e ]) ]
          , Unreachable )
      | Function_return -> NR_return [ exception_i32; e ]
      | Block block_id -> NR_br { cont = block_id; args = [ e ] }
      | Escape raise -> raise e

    let try_with ~local ~body ~handler : Expr.t =
      let block_id = Block_id.fresh "exception_handler" in
      let body = body (Block block_id) in
      Let_cont
        { cont = block_id; params = [ (Some local, ref_eq) ]; handler; body }

    let function_body_value e t : Expr.function_body =
      Value [ (no_exception_i32, I32); (e, t) ]

    let function_call_handling handler ~tail call : Expr.t =
      if tail then call
      else
        let var1 = Local.fresh "call_result1" in
        let var2 = Local.fresh "call_result2" in

        let body : Expr.t =
          If_then_else
            { cond = Var (V var1)
            ; if_expr =
                NR (raise handler (Var (V var2)))
            ; else_expr = Var (V var2)
            }
        in
        Let2
          { var1
          ; var2
          ; typ1 = I32
          ; typ2 = ref_eq
          ; defining_expr = call
          ; body
          }
  end

  let exceptions_module =
    match exception_repr with
    | Native_exceptions -> (module Exceptions_native : Exceptions)
    | Multi_return -> (module Exceptions_multi_return : Exceptions)

  module Exceptions = (val exceptions_module)

  let check_pending_exception handler ~typ call (result : Expr.t -> Expr.t) :
    Expr.t =
    let var = Local.fresh "c_result" in
    Let
      { var
      ; typ
      ; defining_expr = call
      ; body =
          If_then_else
            { cond = Global_get exn_pending
            ; if_expr =
                Seq
                  ( [ Global_set (exn_pending, I32 0l) ]
                  , NR (Exceptions.raise handler (Global_get exn_value)) )
            ; else_expr = result (Var (V var))
            }
      }

  let inline_access ~(typ : Type.Var.t) ~check_bounds ~array ~index ~otherwise
      access : Expr.t =
    let otherwise_block = Block_id.fresh "otherwise" in
    let array_var = Local.fresh "array" in
    let index_var = Local.fresh "index" in
    let array' : Expr.t = Var (V array_var) in
    let index' : Expr.t = Var (V index_var) in
    let access = access array' index' in
    let access : Expr.t =
      if check_bounds then
        If_then_else
          { cond = I_relop (S32, Ge U, (index', Unop (Array_len typ, array')))
          ; if_expr = NR (NR_br { cont = otherwise_block; args = [ array ] })
          ; else_expr = access
          }
      else access
    in
    Let_cont
      { cont = otherwise_block
      ; params = [ (None, ref_eq) ]
      ; handler = otherwise
      ; body =
          Let
            { var = array_var
            ; typ = Rvar typ
            ; defining_expr =
                Br_on_cast_fail { typ; r = array; if_fail = otherwise_block }
            ; body =
                Let
                  { var = index_var
                  ; typ = I32
                  ; defining_expr = index
                  ; body = access
                  }
            }
      }

  type env =
    { bound_vars : Variable.Set.t
    ; params : Variable.Set.t
    ; closure_vars : Variable.Set.t
    ; closure_functions : Variable.Set.t
    ; mutables : Lambda.value_kind Mutable_variable.Map.t
    ; current_function : Closure_id.t option
    ; top_env : top_env
    ; catch : (Expr.t list -> Expr.no_return) Static_exception.Map.t
    ; constant_function : bool
    ; recursive_function : bool
    ; cannot_raise : bool
    ; current_exception_handler : Exceptions.handler
    }

  let empty_env ~top_env =
    { bound_vars = Variable.Set.empty
    ; params = Variable.Set.empty
    ; closure_vars = Variable.Set.empty
    ; closure_functions = Variable.Set.empty
    ; mutables = Mutable_variable.Map.empty
    ; current_function = None
    ; top_env
    ; catch = Static_exception.Map.empty
    ; constant_function = false
    ; recursive_function = false
    ; cannot_raise = false
    ; current_exception_handler = Exceptions.toplevel
    }

  let enter_function ~top_env ~closure_id ~params ~free_vars ~closure_functions
      ~constant_function ~recursive_function ~cannot_raise =
    let params =
      List.fold_left
        (fun params p -> Variable.Set.add (Parameter.var p) params)
        Variable.Set.empty params
    in
    let closure_vars =
      Variable.Set.diff (Variable.Set.diff free_vars params) closure_functions
    in
    { bound_vars = Variable.Set.empty
    ; params
    ; closure_vars
    ; closure_functions
    ; mutables = Mutable_variable.Map.empty
    ; current_function = Some closure_id
    ; top_env
    ; catch = Static_exception.Map.empty
    ; constant_function
    ; recursive_function
    ; cannot_raise
    ; current_exception_handler =
        (if cannot_raise then
            Exceptions.escape (fun _ ->
              Misc.fatal_errorf "%a raises but was expected not to"
                Closure_id.print closure_id )
          else Exceptions.function_return)
    }

  let bind_catch env catch_id : env * Block_id.t =
    let block_id = Block_id.fresh "catch" in
    let jump args : Expr.no_return = NR_br { cont = block_id; args } in
    ({ env with catch = Static_exception.Map.add catch_id jump env.catch }, block_id)

  module WSymbol = struct
    let record symbol =
      if not (Compilation_unit.is_current (Symbol.compilation_unit symbol)) then
        State.add_global_import symbol

    let get symbol =
      record symbol;
      Expr.Global_get (Global.Sym symbol)

    let const symbol =
      record symbol;
      Const.Global (Global.Sym symbol)

    let export_name symbol = Linkage_name.to_string @@ Symbol.label symbol
  end

  module Closure = struct
    let cast r : Expr.t = Ref_cast { typ = Env; r }

    let get_arity e : Expr.t = Unop (Struct_get { typ = Env; field = 0 }, e)

    let get_gen_func e : Expr.t = Unop (Struct_get { typ = Env; field = 1 }, e)

    let get_direct_func e ~arity : Expr.t =
      if arity = 1 then get_gen_func e
      else Unop (Struct_get { typ = Gen_closure { arity }; field = 2 }, e)

    let closure_info top_env closure_id =
      let unit = Closure_id.get_compilation_unit closure_id in
      if Compilation_unit.is_current unit then (
        try Closure_id.Map.find closure_id top_env.offsets.function_accessors
        with Not_found as e ->
          Format.printf "Missing closure_id %a in current compilation unit"
            Closure_id.print closure_id;
          raise e )
      else
        let export_info = Compilenv.approx_env () in
        try
          Closure_id.Map.find closure_id
            export_info.wasm_offsets.function_accessors
        with Not_found as e ->
          Format.printf "Missing closure_id %a in imported compilation units"
            Closure_id.print closure_id;
          raise e

    let var_within_closure_info top_env var_within_closure =
      let unit = Var_within_closure.get_compilation_unit var_within_closure in
      if Compilation_unit.is_current unit then (
        try
          Var_within_closure.Map.find var_within_closure
            top_env.offsets.free_variable_accessors
        with Not_found as e ->
          Format.printf
            "Missing var_within_closure %a in current compilation unit"
            Var_within_closure.print var_within_closure;
          raise e )
      else
        let export_info = Compilenv.approx_env () in
        try
          Var_within_closure.Map.find var_within_closure
            export_info.wasm_offsets.free_variable_accessors
        with Not_found as e ->
          Format.printf
            "Missing var_within_closure %a in imported compilation units"
            Var_within_closure.print var_within_closure;
          raise e

    let project_closure ?(cast : unit option) (top_env : top_env) closure_id
      set_of_closures : Expr.t =
      let accessor = closure_info top_env closure_id in
      if not accessor.recursive_set then set_of_closures
      else
        let typ : Type.Var.t = Set_of_closures accessor.set in
        let set_of_closures =
          match cast with
          | None -> set_of_closures
          | Some () -> Expr.Ref_cast { typ; r = set_of_closures }
        in
        Unop (Struct_get { typ; field = accessor.field }, set_of_closures)

    let project_var ?(cast : unit option) (top_env : top_env) closure_id var
      closure : Expr.t =
      let accessor = var_within_closure_info top_env var in
      let closure_info = closure_info top_env closure_id in
      if not accessor.recursive_set then begin
        let typ : Type.Var.t =
          State.add_closure_type ~arity:closure_info.arity ~fields:accessor.closure_size;
          Closure { arity = closure_info.arity; fields = accessor.closure_size }
        in
        let closure : Expr.t =
          match cast with
          | None -> closure
          | Some () -> Ref_cast { typ; r = closure }
        in
        State.add_closure_type ~arity:closure_info.arity
          ~fields:accessor.closure_size;
        Unop (Struct_get { typ; field = accessor.field }, closure)
      end
      else
        let closure_typ : Type.Var.t =
          State.add_closure_type ~arity:closure_info.arity ~fields:1;
          Closure { arity = closure_info.arity; fields = 1 }
        in
        let closure : Expr.t =
          match cast with
          | None -> closure
          | Some () -> Ref_cast { typ = closure_typ; r = closure }
        in
        State.add_closure_type ~arity:closure_info.arity ~fields:1;
        let set_typ : Type.Var.t = Set_of_closures closure_info.set in
        let set_of_closures : Expr.t =
          let field = if closure_info.arity = 1 then 2 else 3 in
          Ref_cast
            { typ = set_typ
            ; r = Unop (Struct_get { typ = closure_typ; field }, closure)
            }
        in
        Unop
          (Struct_get { typ = set_typ; field = accessor.field }, set_of_closures)

    let move_within_set_of_closures ?(cast : unit option) (top_env : top_env)
      ~start_from ~move_to closure : Expr.t =
      let start_from_info = closure_info top_env start_from in
      if Closure_id.equal start_from move_to then closure
      else if start_from_info.constant then
        WSymbol.get (Compilenv.closure_symbol move_to)
      else begin
        let move_to_info = closure_info top_env move_to in
        let closure_typ : Type.Var.t =
          State.add_closure_type ~arity:start_from_info.arity ~fields:1;
          Closure { arity = start_from_info.arity; fields = 1 }
        in
        let closure : Expr.t =
          match cast with
          | None -> closure
          | Some () -> Ref_cast { typ = closure_typ; r = closure }
        in
        State.add_closure_type ~arity:start_from_info.arity ~fields:1;
        let set_typ : Type.Var.t = Set_of_closures start_from_info.set in
        let set_of_closures : Expr.t =
          let field = if start_from_info.arity = 1 then 2 else 3 in
          Ref_cast
            { typ = set_typ
            ; r = Unop (Struct_get { typ = closure_typ; field }, closure)
            }
        in
        Unop
          ( Struct_get { typ = set_typ; field = move_to_info.field }
          , set_of_closures )
      end
  end

  module Block = Block_repr.Block

  module Float_block = Block_repr.Float_block

  let integer_comparision (c : Lambda.integer_comparison) : Expr.irelop =
    match c with
    | Ceq -> Eq
    | Cne -> Ne
    | Clt -> Lt S
    | Cgt -> Gt S
    | Cle -> Le S
    | Cge -> Ge S

  module WInt = struct
    let untag e : Expr.t = Unop (I31_get_s, Unop (Ref_cast_i31, e))

    let tag e : Expr.t = Unop (I31_new, e)

    let min_const = -0x4000_0000

    let max_const = 0x3FFF_FFFF

    let const n =
      if n >= min_const && n <= max_const then n
      else if n = max_int then max_const
      else if n = min_int then min_const
      else begin
        let shift = Sys.int_size - 31 in
        let truncated = (n lsl shift) asr shift in
        Format.eprintf
          "Warning: %s: the integer %i does not fit in 31 bits, the Wasm \
           program uses %i@."
          (Compilenv.current_unit_name ()) n truncated;
        truncated
      end
  end

  module WBint = struct
    let box_type (t : Primitive.boxed_integer) : Type.Var.t =
      match t with Pint32 -> Int32 | Pint64 -> Int64 | Pnativeint -> Nativeint

    let size (t : Primitive.boxed_integer) : Expr.nn =
      match t with Pint32 -> S32 | Pint64 -> S64 | Pnativeint -> S32

    let unboxed_const (t : Primitive.boxed_integer) n : Expr.t =
      match size t with
      | S32 -> I32 (Int32.of_int n)
      | S64 -> I64 (Int64.of_int n)

    let conv_size ~(from : Expr.nn) ~(to_ : Expr.nn) e : Expr.t =
      match (from, to_) with
      | S32, S32 | S64, S64 -> e
      | S32, S64 -> Unop (I64_extend_i32 S, e)
      | S64, S32 -> Unop (I32_wrap_i64, e)
    (* | sfrom, sto ->
     *   Unop (Reinterpret { from_type = I sfrom; to_type = I sto }, e) *)

    let conv ~from ~to_ e : Expr.t =
      conv_size ~from:(size from) ~to_:(size to_) e

    let unbox t e : Expr.t =
      let typ = box_type t in
      Unop (Struct_get { typ; field = 0 }, Ref_cast { typ; r = e })

    let box t e : Expr.t =
      let typ = box_type t in
      Struct_new (typ, [ e ])

    let binop (t : Primitive.boxed_integer) op (a1, a2) : Expr.t =
      let args = (unbox t a1, unbox t a2) in
      box t (Binop (I_binop (op, size t), args))

    let binop_with_int (t : Primitive.boxed_integer) op (a1, a2) : Expr.t =
      let args =
        (unbox t a1, conv_size ~from:S32 ~to_:(size t) (WInt.untag a2))
      in
      box t (Binop (I_binop (op, size t), args))

    let relop (t : Primitive.boxed_integer) op (a1, a2) : Expr.t =
      let args = (unbox t a1, unbox t a2) in
      WInt.tag (I_relop (size t, integer_comparision op, args))

    let div (t : Primitive.boxed_integer) (a1, a2) : Expr.t =
      let minus_one : Expr.t =
        I_relop (size t, Eq, (unbox t a2, unboxed_const t (-1)))
      in
      let neg : Expr.t =
        Binop (I_binop (Sub, size t), (unboxed_const t 0, unbox t a1))
      in
      If_then_else
        { cond = minus_one
        ; if_expr = box t neg
        ; else_expr = binop t (Div S) (a1, a2)
        }

    let compare (t : Primitive.boxed_integer) (a1, a2) : Expr.t =
      let args = (unbox t a1, unbox t a2) in
      WInt.tag
        (Binop
            ( Expr.i32_sub
            , (I_relop (size t, Gt S, args), I_relop (size t, Lt S, args)) ) )
  end

  type is_not =
    | Not
    | Id

  let float_comparision (c : Lambda.float_comparison) : Expr.frelop * is_not =
    match c with
    | CFeq -> (Eq, Id)
    | CFneq -> (Eq, Not)
    | CFlt -> (Lt, Id)
    | CFnlt -> (Lt, Not)
    | CFgt -> (Gt, Id)
    | CFngt -> (Gt, Not)
    | CFle -> (Le, Id)
    | CFnle -> (Le, Not)
    | CFge -> (Ge, Id)
    | CFnge -> (Ge, Not)

  let const_float f : Expr.t = Struct_new (Float, [ F64 f ])

  let const_int32 i : Expr.t = Struct_new (Int32, [ I32 i ])

  let const_int64 i : Expr.t = Struct_new (Int64, [ I64 i ])

  let const_nativeint i : Expr.t =
    let i32 =
      if Nativeint.equal i Nativeint.max_int then Int32.max_int
      else if Nativeint.equal i Nativeint.min_int then Int32.min_int
      else Nativeint.to_int32 i
    in
    if
      not
        ( Nativeint.equal i (Nativeint.of_int32 i32)
        || Nativeint.equal i Nativeint.max_int
        || Nativeint.equal i Nativeint.min_int )
    then
      Format.eprintf
        "Warning: %s: the integer %nin does not fit in 32 bits, the Wasm \
         program uses %ldn@."
        (Compilenv.current_unit_name ()) i i32;
    Struct_new (Nativeint, [ I32 i32 ])

  let const_string s : Expr.t =
    let fields =
      String.fold_right
        (fun c l -> Expr.I32 (Int32.of_int (Char.code c)) :: l)
        s []
    in
    Array_new_fixed { typ = String; fields }

  let const_float_array a : Expr.t =
    Float_block.make (List.map (fun f -> Expr.F64 f) a)

  let v8_max_array_new_fixed = 10_000

  let is_large fields =
    List.compare_length_with fields v8_max_array_new_fixed > 0

  let new_large_array typ fields : Expr.t =
    Array_new { typ; init = List.hd fields; len = List.length fields }

  let fill_large_array typ dst fields : Expr.no_value_expression list =
    let rec take n acc = function
      | x :: tl when n > 0 -> take (n - 1) (x :: acc) tl
      | rest -> (List.rev acc, rest)
    in
    let rec fill dst_offset fields : Expr.no_value_expression list =
      match take v8_max_array_new_fixed [] fields with
      | [], _ -> []
      | chunk, rest ->
        let len = List.length chunk in
        Array_copy
          { typ; dst; dst_offset; src = Array_new_fixed { typ; fields = chunk }
          ; len }
        :: fill (dst_offset + len) rest
    in
    fill 0 fields

  let split_large_array (e : Expr.t) : Expr.t =
    match e with
    | Array_new_fixed { typ; fields } when is_large fields ->
      let var = Expr.Local.fresh "large_array" in
      let array = Expr.Var (V var) in
      Let
        { var
        ; typ = Rvar typ
        ; defining_expr = new_large_array typ fields
        ; body = Seq (fill_large_array typ array fields, array)
        }
    | _ -> e

  let const_decl symbol (descr : Const.t) :
    Decl.t * Expr.no_value_expression list =
    let name = Global.of_symbol symbol in
    let decl descr = Decl.Const { name; export = Some symbol; descr } in
    let large typ fields =
      ( decl (Expr { typ = Rvar typ; e = new_large_array typ fields })
      , fill_large_array typ (Global_get name) fields )
    in
    let field (field : Const.field) : Expr.t =
      match field with
      | I31 i -> Unop (I31_new, I32 (Int32.of_int i))
      | Global g -> Global_get g
      | I8 _ | I16 _ | Ref_func _ -> assert false
    in
    match descr with
    | Array { typ; fields } when is_large fields ->
      large typ (List.map field fields)
    | Expr { e = Array_new_fixed { typ; fields }; typ = _ }
      when is_large fields -> large typ fields
    | _ -> (decl descr, [])

  let bind_var env var =
    { env with bound_vars = Variable.Set.add var env.bound_vars }

  let bind_mutable_var env var kind =
    { env with mutables = Mutable_variable.Map.add var kind env.mutables }

  let mutable_box (kind : Lambda.value_kind) : Type.Var.t option =
    match kind with
    | Pgenval | Pintval -> None
    | Pfloatval -> Some Float
    | Pboxedintval t -> Some (WBint.box_type t)

  let takes_unboxed (prim : Clambda_primitives.primitive) =
    match prim with
    | Pintoffloat | Pnegfloat | Pabsfloat | Paddfloat | Psubfloat | Pmulfloat
    | Pdivfloat | Pfloatcomp _ | Psetfloatfield _
    | Pmakearray (Pfloatarray, _)
    | Parraysetu Pfloatarray
    | Parraysets Pfloatarray
    | Pintofbint _ | Pcvtbint _ | Pnegbint _ | Paddbint _ | Psubbint _
    | Pmulbint _ | Pdivbint _ | Pmodbint _ | Pandbint _ | Porbint _
    | Pxorbint _ | Plslbint _ | Plsrbint _ | Pasrbint _ | Pbintcomp _
    | Pcompare_bints _ ->
      true
    | Pccall { prim_native_repr_args; _ } ->
      List.exists
        (fun (repr : Primitive.native_repr) ->
            match repr with
            | Unboxed_float | Unboxed_integer _ -> true
            | Same_as_ocaml_repr | Untagged_int -> false )
        prim_native_repr_args
    | _ -> false

  let read_unboxed var body =
    let reads = ref Variable.Set.empty in
    let unboxed = ref Variable.Set.empty in
    Flambda_iterators.iter_toplevel
      (fun (expr : Flambda.t) ->
          match expr with
          | Let { var = read; defining_expr = Read_mutable mut_var; _ }
            when Mutable_variable.equal mut_var var ->
            reads := Variable.Set.add read !reads
          | _ -> () )
      (fun (named : Flambda.named) ->
          match named with
          | Prim (prim, args, _) when takes_unboxed prim ->
            unboxed := Variable.Set.union (Variable.Set.of_list args) !unboxed
          | _ -> () )
      body;
    not (Variable.Set.disjoint !reads !unboxed)

  let mutable_local env var : Local.var * Type.atom =
    let local = Local.var_of_mut_var var in
    match mutable_box (Mutable_variable.Map.find var env.mutables) with
    | None -> (local, ref_eq)
    | Some boxed -> (Raw { var = local; boxed }, Type.unboxed boxed)

  let read_mutable env var : Expr.t =
    let value : Expr.t = Var (V (fst (mutable_local env var))) in
    match mutable_box (Mutable_variable.Map.find var env.mutables) with
    | None -> value
    | Some boxed -> Wunbox.box boxed value

  let mutable_value env var value =
    match mutable_box (Mutable_variable.Map.find var env.mutables) with
    | None -> value
    | Some boxed -> Wunbox.unbox boxed value

  let conv_var (env : env) (var : Variable.t) : Expr.t =
    begin
      if Variable.Set.mem var env.params then
        Var (Expr.Local.Param (Param.of_var var))
      else if Variable.Set.mem var env.bound_vars then
        Var (Expr.Local.of_var var)
      else
        match env.current_function with
        | None -> assert false
        | Some closure_id ->
          if Variable.Set.mem var env.closure_vars then
            Closure.project_var ~cast:() env.top_env closure_id
              (Var_within_closure.wrap var)
              (Var (Param Env))
          else if Variable.Set.mem var env.closure_functions then
            if env.constant_function then
              let closure_id = Closure_id.wrap var in
              WSymbol.get (Compilenv.closure_symbol closure_id)
            else
              let move_to = Closure_id.wrap var in
              Closure.move_within_set_of_closures ~cast:() env.top_env
                ~start_from:closure_id ~move_to (Var (Param Env))
          else Misc.fatal_errorf "Unbound variable %a" Variable.print var
    end

  let access_bits (size : Clambda_primitives.memory_access_size) =
    match size with Sixteen -> "16" | Thirty_two -> "32" | Sixty_four -> "64"

  let dummy_const = 123456789

  let dummy_value : Expr.t = Unop (I31_new, I32 (Int32.of_int dummy_const))

  let unit_value : Expr.t = Unop (I31_new, I32 0l)

  let true_value : Expr.t = Unop (I31_new, I32 1l)

  let false_value : Expr.t = Unop (I31_new, I32 0l)

  let bool_not e : Expr.t = I_relop (S32, Eq, (e, I32 0l))

  let is_true (e : Expr.t) : Expr.t =
    match e with
    | Unop (I31_new, e) -> e
    | e -> I_relop (S32, Eq, (Binop (Ref_eq, (e, false_value)), I32 0l))

  let rec expr_is_pure (e : Expr.t) =
    match e with
    | Var _ | I32 _ | I64 _ | F64 _ | Global_get _ -> true
    | Unop (I31_new, e) -> expr_is_pure e
    | Let2 { defining_expr; body; _ }
    | Let { defining_expr; body } ->
      expr_is_pure defining_expr && expr_is_pure body
    | _ -> false

  let drop (e : Expr.t) : Expr.no_value_expression =
    match e with Unit nv -> nv | e -> NV_drop e

  let seq l : Expr.t =
    match l with
    | [ e ] -> e
    | _ ->
      let rec split_last l =
        match l with
        | [] -> assert false
        | [ v ] -> ([], v)
        | h :: t ->
          let l, last = split_last t in
          (h :: l, last)
      in
      let l, last = split_last l in
      Seq (List.map drop l, last)

  let const_block ~symbols_being_bound tag fields :
    Const.t * (int * Symbol.t) list =
    let size = List.length fields in
    State.add_block_size size;
    let fields_to_update = ref [] in
    let field i (f : Flambda.constant_defining_value_block_field) : Const.field
      =
      match f with
      | Symbol s ->
        if Symbol.Set.mem s symbols_being_bound then begin
          fields_to_update := (i, s) :: !fields_to_update;
          I31 dummy_const
        end
        else WSymbol.const s
      | Const (Int i) -> I31 (WInt.const i)
      | Const (Char c) -> I31 (Char.code c)
    in
    let block =
      Block.make_const ~tag:(Tag.to_int tag) (List.mapi field fields)
    in
    (block, !fields_to_update)

  let box_float x : Expr.t = Struct_new (Type.Var.Float, [ x ])

  let unbox_float x : Expr.t =
    let typ = Type.Var.Float in
    Unop (Struct_get { typ; field = 0 }, Ref_cast { typ; r = x })

  let c_import_type_var (descr : Primitive.description) :
    Type.Var.c_import_func_type =
    let repr_type (t : Primitive.native_repr) : Type.Var.C_import_atom.t =
      if descr.prim_native_name = "" then
        assert (t = Primitive.Same_as_ocaml_repr);
      match t with
      | Same_as_ocaml_repr -> Val
      | Unboxed_float -> Float
      | Unboxed_integer Pnativeint -> I32
      | Unboxed_integer Pint32 -> I32
      | Unboxed_integer Pint64 -> I64
      | Untagged_int -> I32
    in
    let params = List.map repr_type descr.prim_native_repr_args in
    let results = [ repr_type descr.prim_native_repr_res ] in
    { params; results }

  let c_import_type (descr : Type.Var.c_import_func_type) =
    let repr_type (t : Type.Var.C_import_atom.t) : Type.atom =
      match t with
      | Val -> ref_eq
      | Float -> Type.F64
      | I32 -> Type.I32
      | I64 -> Type.I64
    in
    let params = List.map repr_type descr.params in
    let results = List.map repr_type descr.results in
    Decl.Type (C_import_func descr, Func { params; results })

  let apply_closure ~tail env closure args : Expr.t =
    let arity = List.length args in
    State.add_arity arity;
    let closure : Expr.t = Closure.cast closure in
    match args with
    | [] -> assert false
    | [ arg ] ->
      let func_typ = Type.Var.Func { arity = 1 } in
      let var : Expr.Local.var = Indirec_call_closure { arity = 1 } in
      let func : Expr.t = Closure.get_gen_func (Var (V var)) in
      let args : Expr.t list = [ arg; Var (V var) ] in
      Let
        { var
        ; typ = Rvar Env
        ; defining_expr = closure
        ; body =
            Exceptions.function_call_handling env.current_exception_handler
              ~tail
              (Call_ref { typ = func_typ; func; args; tail })
        }
    | _ :: _ :: _ ->
      State.add_caml_apply arity;
      let typ = Type.Var.Caml_apply_func { arity } in
      Exceptions.function_call_handling ~tail env.current_exception_handler
        (Call { typ; func = Caml_apply arity; args = closure :: args; tail })

  let conv_apply ~tail env (apply : Flambda.apply) : Expr.t =
    match apply.kind with
    | Indirect ->
      apply_closure ~tail env (conv_var env apply.func)
        (List.map (conv_var env) apply.args)
    | Direct closure_id ->
      let arity = List.length apply.args in
      State.add_arity arity;
      let func = Func_id.of_closure_id closure_id in
      let imported =
        not
          (Compilation_unit.is_current
              (Closure_id.get_compilation_unit closure_id))
      in
      let cannot_raise =
        let offsets =
          if imported then (Compilenv.approx_env ()).wasm_offsets
          else env.top_env.offsets
        in
        Wasm_closure_offsets.cannot_raise offsets closure_id
      in
      if imported then
        State.add_func_import { id = closure_id; arity; cannot_raise };
      let args =
        List.map (conv_var env) apply.args
        @ [ Closure.cast (conv_var env apply.func) ]
      in
      let typ = Type.Var.Func { arity } in
      if cannot_raise then
        let tail = tail && env.cannot_raise in
        Call { typ; func = Cannot_raise func; args; tail }
      else
        Exceptions.function_call_handling env.current_exception_handler ~tail
          (Call { typ; func; args; tail })

  let conv_allocated_const_expr (const : Allocated_const.t) : Type.atom * Expr.t
    =
    match const with
    | Float f -> (Rvar Float, const_float f)
    | Int32 i -> (Rvar Int32, const_int32 i)
    | Int64 i -> (Rvar Int64, const_int64 i)
    | Nativeint i -> (Rvar Nativeint, const_nativeint i)
    | Immutable_string s | String s -> (Rvar String, const_string s)
    | Immutable_float_array a | Float_array a ->
      (Rvar FloatArray, const_float_array a)

  let conv_allocated_const (const : Allocated_const.t) : Const.t =
    let typ, e = conv_allocated_const_expr const in
    Expr { typ; e }

  let closure_type_from_info (id : Set_of_closures_id.t)
    (set_info : Wasm_closure_offsets.set_of_closures_id_type) =
    let name : Type.Var.t = Set_of_closures id in
    let func_types =
      List.fold_left
        (fun acc ({ arity; fields } : Wasm_closure_offsets.func) ->
            State.add_closure_type ~arity ~fields;
            let typ : Type.atom = Rvar (Closure { arity; fields }) in
            typ :: acc )
        [] set_info.functions
    in
    let data_fields = List.init set_info.fields (fun _ -> ref_eq) in
    let fields = func_types @ data_fields in
    let descr : Type.descr = Struct { sub = None; fields } in
    Decl.Type (name, descr)

  let closure_types_from_info (info : Wasm_closure_offsets.t) =
    Set_of_closures_id.Map.fold
      (fun id info acc -> closure_type_from_info id info :: acc)
      info.set_of_closures_id_types []

  let unimplemented name : Expr.t =
    if !Clflags.verbose then
      Format.eprintf "Warning: %s: %s is not implemented in Wasm, the program \
                      stops if it reaches it@."
        (Compilenv.current_unit_name ()) name;
    runtime_call "unimplemented_1" [ const_string name ]

  let ccall env (descr : Primitive.description) args : Expr.t =
    let unbox_arg (t : Primitive.native_repr) arg =
      match t with
      | Same_as_ocaml_repr -> arg
      | Unboxed_float -> unbox_float arg
      | Unboxed_integer kind -> WBint.unbox kind arg
      | Untagged_int -> WInt.untag arg
    in
    let box_result (t : Primitive.native_repr) res =
      match t with
      | Same_as_ocaml_repr -> res
      | Unboxed_float -> box_float res
      | Unboxed_integer kind -> WBint.box kind res
      | Untagged_int -> WInt.tag res
    in
    let func_typ = c_import_type_var descr in
    State.add_c_import descr;
    State.add_c_import_func_type func_typ;
    let call : Expr.t =
      Call
        { typ = Type.Var.C_import_func func_typ
        ; tail = false
        ; args = List.map2 unbox_arg descr.prim_native_repr_args args
        ; func = Func_id.prim_name descr
        }
    in
    let box_result = box_result descr.prim_native_repr_res in
    if descr.prim_alloc then
      let typ : Type.atom =
        match descr.prim_native_repr_res with
        | Same_as_ocaml_repr -> ref_eq
        | Unboxed_float -> F64
        | Unboxed_integer Pint64 -> I64
        | Unboxed_integer (Pint32 | Pnativeint) | Untagged_int -> I32
      in
      check_pending_exception env.current_exception_handler ~typ call box_result
    else box_result call

  let c_prim env ~alloc name args =
    let arity = List.length args in
    ccall env (Primitive.simple ~name ~arity ~alloc) args

  type rec_shape =
    | Rec_block of { tag : int; size : int }
    | Rec_array of int
    | Rec_float_array of int
    | Rec_set of Flambda.set_of_closures
    | Rec_closure of Flambda.set_of_closures * Closure_id.t

  let rec rec_shape shapes (expr : Flambda.t) : rec_shape option =
    match expr with
    | Var var -> Variable.Map.find_opt var shapes
    | Let { var; defining_expr; body; _ } ->
      rec_shape (add_rec_shape shapes (var, defining_expr)) body
    | Let_mutable { body; _ } -> rec_shape shapes body
    | Let_rec (bindings, body) ->
      rec_shape (List.fold_left add_rec_shape shapes bindings) body
    | Apply _ | Send _ | Assign _ | If_then_else _ | Switch _ | String_switch _
    | Static_raise _ | Static_catch _ | Try_with _ | While _ | For _
    | Proved_unreachable ->
      None

  and add_rec_shape shapes (var, named) =
    match rec_shape_named shapes named with
    | None -> shapes
    | Some shape -> Variable.Map.add var shape shapes

  and rec_shape_named shapes (named : Flambda.named) : rec_shape option =
    let closure_of var closure_id =
      match Variable.Map.find_opt var shapes with
      | Some (Rec_set set | Rec_closure (set, _)) ->
        Some (Rec_closure (set, closure_id))
      | Some (Rec_block _ | Rec_array _ | Rec_float_array _) | None -> None
    in
    match named with
    | Expr expr -> rec_shape shapes expr
    | Set_of_closures set -> Some (Rec_set set)
    | Project_closure { set_of_closures; closure_id } ->
      closure_of set_of_closures closure_id
    | Move_within_set_of_closures { closure; move_to; _ } ->
      closure_of closure move_to
    | Prim (Pmakeblock (tag, _, _), args, _) ->
      Some (Rec_block { tag; size = List.length args })
    | Prim (Pmakearray ((Paddrarray | Pintarray), _), args, _) ->
      Some (Rec_array (List.length args))
    | Prim (Pmakearray (Pfloatarray, _), args, _) ->
      Some (Rec_float_array (List.length args))
    | Prim (Pduprecord (repr, size), _, _) -> (
        match repr with
        | Record_regular -> Some (Rec_block { tag = 0; size })
        | Record_inlined tag -> Some (Rec_block { tag; size })
        | Record_extension _ -> Some (Rec_block { tag = 0; size = size + 1 })
        | Record_float -> Some (Rec_float_array size)
        | Record_unboxed _ -> None )
    | Prim _ | Symbol _ | Const _ | Allocated_const _ | Read_mutable _
    | Read_symbol_field _ | Project_var _ ->
      None

  let loop_functions : Decl.t list ref = ref []

  let loop_chunk = 1000l

  let loop_done : Expr.t = I32 0l

  let loop_again : Expr.t = I32 1l

  let max_loop_values = 500

  let rec conv_body (env : top_env) (expr : Flambda.program_body) effects :
    Module.t =
    match expr with
    | Let_symbol (symbol, Set_of_closures set, body) ->
      let decl = closed_set_of_closures symbol set in
      let body = conv_body env body effects in
      decl @ body
    | Let_symbol (symbol, const, body) ->
      let decls, new_effects =
        conv_symbol ~symbols_being_bound:Symbol.Set.empty symbol const
      in
      let body = conv_body env body (new_effects @ effects) in
      decls @ body
    | Let_rec_symbol (decls, body) ->
      let symbols_being_bound =
        List.fold_left
          (fun set (symbol, _) -> Symbol.Set.add symbol set)
          Symbol.Set.empty decls
      in
      let closures, others =
        List.partition
          (fun (_, (const : Flambda.constant_defining_value)) ->
              match const with
              | Set_of_closures _ -> true
              | Allocated_const _ | Block _ | Project_closure _ -> false )
          decls
      in
      let decls, effects =
        List.fold_left
          (fun (decls, effects) (symbol, const) ->
              let decl, new_effecs =
                conv_symbol ~symbols_being_bound symbol const
              in
              (decl @ decls, new_effecs @ effects) )
          ([], effects) (others @ closures)
      in
      let body = conv_body env body effects in
      decls @ body
    | Initialize_symbol (symbol, tag, fields, body) ->
      let decl, effect = conv_initialize_symbol env symbol tag fields in
      decl :: conv_body env body (effect @ effects)
    | Effect (expr, body) ->
      let expr_env = empty_env ~top_env:env in
      let effect : Expr.t = conv_expr ~tail:false expr_env expr in
      conv_body env body (drop effect :: effects)
    | End _end_symbol ->
      (* TODO clean *)
      let not_really_start : Func_id.t = Runtime "not_really_start" in
      let func_type = Type.Var.{ params = []; results = [] } in
      let typ = Type.Var.C_import_func func_type in
      [ Decl.Func
          { name = not_really_start
          ; descr =
              Decl
                { params = []
                ; type_decl = None
                ; body = No_value (NV_seq (List.rev effects))
                }
          }
      ; Decl.Func
          { name = Start
          ; descr =
              Decl
                { params = []
                ; type_decl = None
                ; body =
                    No_value
                      (NV_call
                          { typ
                          ; func = not_really_start
                          ; args = []
                          ; tail = false
                          } )
                }
          }
      ]

  and conv_initialize_symbol env symbol tag fields :
    _ * Expr.no_value_expression list =
    let fields =
      List.mapi
        (fun i field ->
            (i, field, Initialize_symbol_to_let_symbol.constant_field field) )
        fields
    in
    let fields_to_update = ref [] in
    let predefined_fields =
      List.map
        (fun (i, expr, field) : Const.field ->
            match field with
            | None ->
              let expr_env = empty_env ~top_env:env in
              let expr = conv_expr ~tail:false expr_env expr in
              fields_to_update := (i, expr) :: !fields_to_update;
              I31 dummy_const
            | Some (field : Flambda.constant_defining_value_block_field) -> (
                match field with
                | Symbol s -> WSymbol.const s
                | Const (Int i) -> I31 (WInt.const i)
                | Const (Char c) -> I31 (Char.code c) ) )
        fields
    in
    let decl, fill =
      const_decl symbol
        (Block.make_const ~tag:(Tag.to_int tag) predefined_fields)
    in
    let size = List.length fields in
    State.add_block_size size;
    let effect (field, expr) : Expr.no_value_expression =
      Block.set_field ~cast:true ~field ~block:(WSymbol.get symbol) expr
    in
    let effect = List.map effect !fields_to_update in
    (decl, effect @ fill)

  and conv_symbol ~symbols_being_bound symbol
      (const : Flambda.constant_defining_value) :
    Decl.t list * Expr.no_value_expression list =
    match const with
    | Block (tag, fields) ->
      let descr, fields_to_update =
        const_block ~symbols_being_bound tag fields
      in
      let decl, fill = const_decl symbol descr in
      let new_effects =
        List.map
          (fun (field_to_update, field_contents) : Expr.no_value_expression ->
              Block.set_field ~cast:true ~field:field_to_update
                ~block:(WSymbol.get symbol)
                (WSymbol.get field_contents) )
          fields_to_update
      in
      ([ decl ], new_effects @ fill)
    | Project_closure (_sym, _closure_id) -> ([], [])
    | Set_of_closures set ->
      let decl = closed_set_of_closures symbol set in
      (decl, [])
    | Allocated_const const ->
      let decl, fill = const_decl symbol (conv_allocated_const const) in
      ([ decl ], fill)

  and closed_function_declaration (name : Variable.t)
    (declaration : Flambda.function_declaration) : Decl.const =
    let function_name = Func_id.of_var_closure_id name in
    let arity = List.length declaration.params in
    let closure =
      let fields : Const.field list =
        State.add_arity arity;
        State.add_closure_type ~arity ~fields:0;
        if arity = 1 then [ I8 1; Ref_func function_name ]
        else
          [ I8 arity
          ; Ref_func (Func_id.Caml_curry (arity, 0))
          ; Ref_func function_name
          ]
      in
      Const.Struct { typ = Type.Var.Closure { arity; fields = 0 }; fields }
    in
    let closure_symbol = Compilenv.closure_symbol (Closure_id.wrap name) in
    let closure_name = Global.of_symbol closure_symbol in
    { name = closure_name; export = Some closure_symbol; descr = closure }

  and closed_set_of_closures symbol (set_of_closures : Flambda.set_of_closures)
    : Decl.t list =
    let function_decls = set_of_closures.function_decls in
    let is_recursive = Variable.Map.cardinal function_decls.funs > 1 in
    if not is_recursive then begin
      let name, declaration = Variable.Map.choose function_decls.funs in
      let decl = closed_function_declaration name declaration in
      [ Decl.Const decl
      ; Decl.Const
          { name = Global.of_symbol symbol
          ; export = Some symbol (* This export is probably not required *)
          ; descr = Expr { typ = ref_eq; e = Expr.Global_get decl.name }
          }
      ]
    end
    else begin
      let decls =
        Variable.Map.fold
          (fun name (declaration : Flambda.function_declaration) declarations ->
              let decl = closed_function_declaration name declaration in
              decl :: declarations )
          set_of_closures.function_decls.funs []
      in
      let closure_decls = List.map (fun decl -> Decl.Const decl) decls in
      let set_of_closures =
        Const.Struct
          { typ = Set_of_closures function_decls.set_of_closures_id
          ; fields =
              List.rev_map
                (fun (decl : Decl.const) -> Const.Global decl.name)
                decls
          }
      in
      closure_decls
      @ [ Decl.Const
          { name = Global.of_symbol symbol
          ; export =
              Some symbol
          (* This export might not be required, there is no reason for
             a cross module reference to a set of closure *)
          ; descr = set_of_closures
          }
      ]
    end

  and conv_set_of_closures env (set_of_closures : Flambda.set_of_closures) :
    Expr.t =
    alloc_set_of_closures set_of_closures
      ~free_vars:
        (List.map
            (fun (_, (var : Flambda.specialised_to)) -> conv_var env var.var)
            (Variable.Map.bindings set_of_closures.free_vars) )

  and alloc_set_of_closures (set_of_closures : Flambda.set_of_closures)
    ~free_vars : Expr.t =
    let function_decls = set_of_closures.function_decls in
    let is_recursive = Variable.Map.cardinal function_decls.funs > 1 in
    if not is_recursive then begin
      let func_var, function_decl = Variable.Map.choose function_decls.funs in
      let arity = Flambda_utils.function_arity function_decl in
      let fields = Variable.Map.cardinal set_of_closures.free_vars in
      State.add_closure_type ~arity ~fields;
      let typ : Type.Var.t = Closure { arity; fields } in
      let func_id = Func_id.of_var_closure_id func_var in
      let head_fields =
        if arity = 1 then Expr.[ I32 1l; Ref_func func_id ]
        else
          Expr.
            [ I32 (Int32.of_int arity)
            ; Ref_func (Func_id.Caml_curry (arity, 0))
            ; Ref_func func_id
            ]
      in
      Expr.Struct_new (typ, head_fields @ free_vars)
    end
    else begin
      let add_closure func_var (function_decl : Flambda.function_declaration)
        body : Expr.t =
        let arity = Flambda_utils.function_arity function_decl in
        let typ : Type.Var.t = Closure { arity; fields = 1 } in
        State.add_closure_type ~arity ~fields:1;
        let defining_expr : Expr.t =
          let func_id = Func_id.of_var_closure_id func_var in
          let fields =
            if arity = 1 then Expr.[ I32 1l; Ref_func func_id; dummy_value ]
            else
              Expr.
                [ I32 (Int32.of_int arity)
                ; Ref_func (Func_id.Caml_curry (arity, 0))
                ; Ref_func func_id
                ; dummy_value
                ]
          in
          Expr.Struct_new (typ, fields)
        in
        Let { var = Variable func_var; typ = Rvar typ; defining_expr; body }
      in
      let set_var : Expr.Local.var =
        Set_of_closures function_decls.set_of_closures_id
      in
      let update_fields func_var (function_decl : Flambda.function_declaration)
        updates : Expr.no_value_expression list =
        let arity = Flambda_utils.function_arity function_decl in
        let typ : Type.Var.t = Closure { arity; fields = 1 } in
        let field = if arity = 1 then 2 else 3 in
        NV_binop
          ( Struct_set { typ; field }
          , (Var (V (Variable func_var)), Var (V set_var)) )
        :: updates
      in
      let update_fields =
        Variable.Map.fold update_fields function_decls.funs []
      in
      let build_set body : Expr.t =
        let typ : Type.Var.t =
          Set_of_closures function_decls.set_of_closures_id
        in
        let func_fields =
          List.map
            (fun (func_var, _) : Expr.t -> Var (V (Variable func_var)))
            (Variable.Map.bindings function_decls.funs)
        in
        let defining_expr = Expr.Struct_new (typ, func_fields @ free_vars) in
        Let { var = set_var; typ = Rvar typ; defining_expr; body }
      in
      let expr = Expr.Seq (update_fields, Expr.Var (V set_var)) in
      let expr = build_set expr in
      Variable.Map.fold add_closure function_decls.funs expr
    end

  and conv_function_declaration ~top_env ~closure_functions ~constant_function
      function_name (declaration : Flambda.function_declaration) : Decl.t list =
    let arity = List.length declaration.params in
    let closure_id = Closure_id.wrap function_name in
    State.add_arity arity;
    let params =
      List.map
        (fun p -> (Param.of_var (Parameter.var p), ref_eq))
        declaration.params
    in
    let cannot_raise =
      Wasm_closure_offsets.cannot_raise top_env.offsets closure_id
    in
    let env =
      enter_function ~closure_id ~params:declaration.params
        ~free_vars:declaration.free_variables ~closure_functions ~top_env
        ~constant_function
        ~recursive_function:
          (Variable.Set.mem function_name top_env.recursive_functions)
        ~cannot_raise
    in
    let body = conv_expr ~tail:true env declaration.body in
    let params = params @ [ (Param.Env, Type.Rvar Type.Var.Env) ] in
    let name = Func_id.of_var_closure_id function_name in
    let typ = Type.Var.Func { arity } in
    let with_flag body =
      Decl.Func
        { name
        ; descr =
            Decl
              { params
              ; body = Exceptions.function_body_value body ref_eq
              ; type_decl = Some typ
              }
        }
    in
    if not cannot_raise then [ with_flag body ]
    else
      let direct : Func_id.t = Cannot_raise name in
      let args = List.map (fun (p, _) : Expr.t -> Var (Param p)) params in
      [ Decl.Func
          { name = direct
          ; descr =
              Decl { params; body = Value [ (body, ref_eq) ]; type_decl = None }
          }
      ; with_flag (Call { typ; func = direct; args; tail = false })
      ]

  and conv_expr ~tail (env : env) (expr : Flambda.t) : Expr.t =
    match expr with
    | Let { var; defining_expr; body = Var v; _ } when Variable.equal var v ->
      conv_named ~tail env defining_expr
    | Let { var; defining_expr; body; _ } ->
      let local = Expr.Local.var_of_var var in
      let defining_expr = conv_named ~tail:false env defining_expr in
      let body = conv_expr ~tail (bind_var env var) body in
      Let { var = local; typ = ref_eq; defining_expr; body }
    | Var var -> conv_var env var
    | Apply apply -> conv_apply ~tail env apply
    | Let_mutable { var = mut_var; initial_value; contents_kind; body } ->
      let initial_value = conv_var env initial_value in
      let kind : Lambda.value_kind =
        match mutable_box contents_kind with
        | Some _ when read_unboxed mut_var body -> contents_kind
        | _ -> Pgenval
      in
      let env = bind_mutable_var env mut_var kind in
      let var, typ = mutable_local env mut_var in
      let defining_expr = mutable_value env mut_var initial_value in
      Let { var; typ; defining_expr; body = conv_expr ~tail env body }
    | Assign { being_assigned = mut_var; new_value } ->
      let being_assigned, _ = mutable_local env mut_var in
      let new_value = mutable_value env mut_var (conv_var env new_value) in
      Unit (Assign { being_assigned; new_value })
    | If_then_else (var, if_expr, else_expr) ->
      let cond = is_true (conv_var env var) in
      let if_expr = conv_expr ~tail env if_expr in
      let else_expr = conv_expr ~tail env else_expr in
      If_then_else { cond; if_expr; else_expr }
    | Static_catch (id, params, body, handler) ->
      let body_env, cont = bind_catch env id in
      let handler_env = List.fold_left bind_var env params in
      let params =
        List.map (fun v -> (Some (Expr.Local.var_of_var v), ref_eq)) params
      in
      let handler = conv_expr ~tail handler_env handler in
      let body = conv_expr ~tail body_env body in
      Let_cont { cont; params; handler; body }
    | Static_raise (id, args) ->
      let jump =
        try Static_exception.Map.find id env.catch
        with Not_found ->
          Misc.fatal_errorf "Unbound static exception %a" Static_exception.print
            id
      in
      NR (jump (List.map (conv_var env) args))
    | While (cond, body) ->
      let loop env ~before_next : Expr.no_value_expression =
        let continue = Block_id.fresh "continue" in
        let cond = is_true (conv_expr ~tail:false env cond) in
        let body : Expr.no_value_expression =
          NV_seq
            [ drop (conv_expr ~tail:false env body)
            ; before_next
            ; NV_br_if { cond; if_true = continue }
            ]
        in
        NV_if_then_else
          { cond; if_expr = Loop { cont = continue; body }; else_expr = NV }
      in
      let chunk env ~leave : Expr.no_return =
        let fuel = Local.fresh "fuel" in
        let fuel' : Expr.t = Var (V fuel) in
        let use_fuel : Expr.no_value_expression =
          NV_seq
            [ Assign
                { being_assigned = fuel
                ; new_value = Binop (Expr.i32_sub, (fuel', I32 1l))
                }
            ; NV_if_then_else
                { cond = fuel'
                ; if_expr = NV
                ; else_expr = NV_drop (NR (leave loop_again))
                }
            ]
        in
        NR_seq
          ( [ NV_drop
                (Let
                    { var = fuel
                    ; typ = I32
                    ; defining_expr = I32 loop_chunk
                    ; body = Unit (loop env ~before_next:use_fuel)
                    } )
            ]
          , leave loop_done )
      in
      Unit
        (conv_loop env expr ~counter:None ~constants:[] ~chunk
            ~in_place:(fun () -> loop env ~before_next:NV) )
    | For { bound_var; from_value; to_value; direction; body } ->
      let int31 name : Local.var =
        Raw { var = Local.fresh name; boxed = I31 }
      in
      let counter = int31 "for_counter" in
      let last = int31 "for_end" in
      let counter' : Expr.t = Var (V counter) in
      let last' : Expr.t = Var (V last) in
      let step : Expr.binop =
        match direction with Upto -> Expr.i32_add | Downto -> Expr.i32_sub
      in
      let more last : Expr.t =
        let relop : Expr.irelop =
          match direction with Upto -> Le S | Downto -> Ge S
        in
        I_relop (S32, relop, (counter', last))
      in
      let loop env ~last : Expr.no_value_expression =
        let continue = Block_id.fresh "continue" in
        Loop
          { cont = continue
          ; body =
              NV_seq
                [ drop
                    (Let
                        { var = Local.var_of_var bound_var
                        ; typ = ref_eq
                        ; defining_expr = WInt.tag counter'
                        ; body =
                            conv_expr ~tail:false (bind_var env bound_var) body
                        } )
                ; Assign
                    { being_assigned = counter
                    ; new_value = Binop (step, (counter', I32 1l))
                    }
                ; NV_br_if { cond = more last; if_true = continue }
                ]
          }
      in
      let chunk env ~leave : Expr.no_return =
        let stop = Local.fresh "for_stop" in
        let chunk_steps : Expr.t = I32 (Int32.pred loop_chunk) in
        let remaining =
          match direction with
          | Upto -> (last', counter')
          | Downto -> (counter', last')
        in
        let set_stop : Expr.no_value_expression =
          NV_if_then_else
            { cond =
                I_relop
                  (S32, Gt S, (Binop (Expr.i32_sub, remaining), chunk_steps))
            ; if_expr =
                Assign
                  { being_assigned = stop
                  ; new_value = Binop (step, (counter', chunk_steps))
                  }
            ; else_expr = NV
            }
        in
        let loop = loop env ~last:(Expr.Var (V stop)) in
        NR_seq
          ( [ NV_drop
                (Let
                    { var = stop
                    ; typ = I32
                    ; defining_expr = last'
                    ; body = Unit (NV_seq [ set_stop; loop ])
                    } )
            ]
          , leave (more last') )
      in
      let loop =
        conv_loop env expr ~counter:(Some counter) ~constants:[ last ] ~chunk
          ~in_place:(fun () -> loop env ~last:last')
      in
      Let
        { var = last
        ; typ = I32
        ; defining_expr = WInt.untag (conv_var env to_value)
        ; body =
            Let
              { var = counter
              ; typ = I32
              ; defining_expr = WInt.untag (conv_var env from_value)
              ; body =
                  Unit
                    (NV_if_then_else
                        { cond = more last'; if_expr = loop; else_expr = NV } )
              }
        }
    | Switch (cond, switch) ->
      let cond = conv_var env cond in
      conv_switch ~tail env cond switch
    | String_switch (cond, branches, default) ->
      let local = Local.fresh "str" in
      let cond = conv_var env cond in
      let body : Expr.t =
        match default with
        | None -> NR Unreachable
        | Some default -> conv_expr ~tail env default
      in
      let body =
        List.fold_left
          (fun body (str, branch) : Expr.t ->
              let cond =
                WInt.untag
                  (runtime_call "string_eq"
                      [ Expr.Var (V local); const_string str ] )
              in
              If_then_else
                { cond; if_expr = conv_expr ~tail env branch; else_expr = body }
          )
          body branches
      in
      Let
        { var = local
        ; typ = Rvar String
        ; defining_expr = Ref_cast { typ = String; r = cond }
        ; body
        }
    | Try_with (body, var, handler) ->
      let local = Expr.Local.var_of_var var in
      let handler = conv_expr ~tail (bind_var env var) handler in
      let body current_exception_handler =
        let env = { env with current_exception_handler } in
        (* This is tail in the meaning of wasm: the return value of
           that expression is the return value of the current function.
           It will use stack space, but it is ok to use the call_return *)
        (* Is that true ? This is not the case in V8 *)
        conv_expr ~tail:false env body
      in
      Exceptions.try_with ~local ~body ~handler
    | Proved_unreachable -> NR Unreachable
    | Let_rec (bindings, body) -> conv_let_rec ~tail env bindings body
    | Send { kind; meth; obj; args; dbg = _ } ->
      let meth = conv_var env meth in
      let obj = conv_var env obj in
      let closure : Expr.t =
        match kind with
        | Self ->
          let methods = Block.get_field ~cast:true ~field:0 obj in
          Binop
            ( Array_get Array
            , (Ref_cast { typ = Array; r = methods }, WInt.untag meth) )
        | Public | Cached ->
          c_prim env ~alloc:false "caml_get_public_method" [ obj; meth ]
      in
      let args =
        match (kind, args) with
        | Cached, _cache :: _pos :: args -> args
        | Cached, _ -> Misc.fatal_error "Cached method call without a cache"
        | (Self | Public), args -> args
      in
      apply_closure ~tail env closure (obj :: List.map (conv_var env) args)

  and conv_loop env (loop : Flambda.t) ~counter ~constants
    ~(chunk : env -> leave:(Expr.t -> Expr.no_return) -> Expr.no_return)
    ~in_place : Expr.no_value_expression =
    let read = ref Mutable_variable.Set.empty in
    let assigned = ref Mutable_variable.Set.empty in
    let payload_size = ref 1 in
    Flambda_iterators.iter_toplevel
      (fun (expr : Flambda.t) ->
          match expr with
          | Assign { being_assigned; _ } ->
            assigned := Mutable_variable.Set.add being_assigned !assigned
          | Static_raise (id, args) when Static_exception.Map.mem id env.catch ->
            payload_size := max !payload_size (List.length args)
          | _ -> () )
      (fun (named : Flambda.named) ->
          match named with
          | Read_mutable var -> read := Mutable_variable.Set.add var !read
          | _ -> () )
      loop;
    let outer_mutables vars =
      Mutable_variable.Set.elements vars
      |> List.filter (fun var -> Mutable_variable.Map.mem var env.mutables)
      |> List.map (mutable_local env)
    in
    let free_vars = Flambda.free_variables loop in
    let free_params = Variable.Set.inter free_vars env.params in
    let free_locals = Variable.Set.inter free_vars env.bound_vars in
    let i32 var = (var, Type.I32) in
    let value var = (var, ref_eq) in
    let state =
      List.map i32 (Option.to_list counter)
      @ outer_mutables !assigned
    in
    let constants =
      List.map i32 constants
      @ outer_mutables (Mutable_variable.Set.diff !read !assigned)
      @ List.map
          (fun var -> value (Local.var_of_var var))
          (Variable.Set.elements free_locals)
    in
    let outer_params =
      List.map
        (fun var -> (Param.of_var var, ref_eq))
        (Variable.Set.elements free_params)
      @
      if env.current_function = None then []
      else [ (Param.Env, Type.Rvar Type.Var.Env) ]
    in
    let params =
      outer_params
      @ List.map
          (fun (var, typ) -> (Param.Local (Local.var_name var), typ))
          (state @ constants)
    in
    let results =
      (Type.I32 :: List.init !payload_size (fun _ -> ref_eq))
      @ List.map snd state
    in
    if
      env.recursive_function
      || List.compare_length_with params max_loop_values > 0
      || List.compare_length_with results max_loop_values > 0
    then in_place ()
    else
      let exits = ref [] in
      let leave status args : Expr.no_return =
        let padding =
          List.init (!payload_size - List.length args) (fun _ -> unit_value)
        in
        NR_return
          ( (status :: args)
          @ padding
          @ List.map (fun (var, _) : Expr.t -> Var (V var)) state )
      in
      let exit jump =
        let status = ref None in
        fun args ->
          let n =
            match !status with
            | Some n -> n
            | None ->
              let n = Int32.of_int (List.length !exits + 2) in
              status := Some n;
              exits := (n, List.length args, jump) :: !exits;
              n
          in
          leave (I32 n) args
      in
      let body =
        let raise_exit =
          exit (function
            | [ exn ] -> Exceptions.raise env.current_exception_handler exn
            | _ -> assert false )
        in
        chunk
          { env with
            catch = Static_exception.Map.map exit env.catch
          ; current_exception_handler =
              Exceptions.escape (fun exn -> raise_exit [ exn ])
          }
          ~leave:(fun status -> leave status [])
      in
      let func = Func_id.Loop (List.length !loop_functions) in
      let payload = List.init !payload_size (fun _ -> Local.fresh "loop_exit") in
      loop_functions :=
        Decl.Func
          { name = func
          ; descr = Decl { params; body = Return (body, results); type_decl = None }
          }
        :: !loop_functions;
      let args =
        List.map
          (fun ((param : Param.t), _) : Expr.t -> Var (Param param))
          outer_params
        @ List.map (fun (var, _) : Expr.t -> Var (V var)) (state @ constants)
      in
      let status = Local.fresh "loop_status" in
      let status_is n : Expr.t = I_relop (S32, Eq, (Var (V status), I32 n)) in
      let again = Block_id.fresh "loop_again" in
      let leave_loop (n, args, jump) : Expr.no_value_expression =
        let args =
          List.filteri (fun i _ -> i < args) payload
          |> List.map (fun var : Expr.t -> Var (V var))
        in
        NV_if_then_else
          { cond = status_is n; if_expr = NV_drop (NR (jump args)); else_expr = NV }
      in
      Loop
        { cont = again
        ; body =
            NV_seq
              ( Call_multi
                  { func
                  ; args
                  ; bind = i32 status :: List.map value payload
                  ; assign = List.map fst state
                  }
                :: NV_br_if { cond = status_is 1l; if_true = again }
                :: List.rev_map leave_loop !exits )
        }

  and conv_let_rec ~tail env bindings body : Expr.t =
    let env = List.fold_left (fun env (var, _) -> bind_var env var) env bindings in
    let static, dynamic =
      List.partition_map
        (fun (var, named) ->
            match rec_shape_named Variable.Map.empty named with
            | Some shape -> Either.Left (var, shape, named)
            | None -> Either.Right (var, named) )
        bindings
    in
    let local var = Expr.Local.var_of_var var in
    let fill =
      List.map
        (fun (var, shape, named) ->
            rec_fill env shape
              ~dst:(Expr.Var (V (local var)))
              ~src:(conv_named ~tail:false env named) )
        static
    in
    let body : Expr.t = Seq (fill, conv_expr ~tail env body) in
    let body =
      List.fold_right
        (fun (var, named) body : Expr.t ->
            let defining_expr = conv_named ~tail:false env named in
            Let { var = local var; typ = ref_eq; defining_expr; body } )
        dynamic body
    in
    List.fold_right
      (fun (var, shape, _) body : Expr.t ->
          Let
            { var = local var
            ; typ = ref_eq
            ; defining_expr = rec_alloc env shape
            ; body
            } )
      static body

  and rec_alloc env (shape : rec_shape) : Expr.t =
    let dummies n = List.init n (fun _ -> dummy_value) in
    match shape with
    | Rec_block { tag; size } -> Block.make ~tag (dummies size)
    | Rec_array size -> Array_new_fixed { typ = Array; fields = dummies size }
    | Rec_float_array size ->
      Float_block.make (List.init size (fun _ -> Expr.F64 0.))
    | Rec_set set ->
      let size = Variable.Map.cardinal set.free_vars in
      alloc_set_of_closures set ~free_vars:(dummies size)
    | Rec_closure (set, closure_id) ->
      Closure.project_closure ~cast:() env.top_env closure_id
        (rec_alloc env (Rec_set set))

  and rec_fill env (shape : rec_shape) ~dst ~src : Expr.no_value_expression =
    let copy (typ : Type.Var.t) len : Expr.no_value_expression =
      Array_copy
        { typ
        ; dst = Ref_cast { typ; r = dst }
        ; dst_offset = 0
        ; src = Ref_cast { typ; r = src }
        ; len
        }
    in
    match shape with
    | Rec_block { tag = 0; size = 0 } -> drop src
    | Rec_block { tag = _; size } -> copy Gen_block (size + 1)
    | Rec_array size -> copy Array size
    | Rec_float_array size -> copy FloatArray size
    | Rec_set set | Rec_closure (set, _) ->
      let funs = set.function_decls.funs in
      let size = Variable.Map.cardinal set.free_vars in
      let typ, first_field, of_value =
        if Variable.Map.cardinal funs = 1 then
          let _, decl = Variable.Map.choose funs in
          let arity = Flambda_utils.function_arity decl in
          let typ : Type.Var.t = Closure { arity; fields = size } in
          (typ, (if arity = 1 then 2 else 3), fun r -> Expr.Ref_cast { typ; r })
        else
          let typ : Type.Var.t =
            Set_of_closures set.function_decls.set_of_closures_id
          in
          let of_value r : Expr.t =
            match shape with
            | Rec_closure (_, closure_id) ->
              let arity =
                (Closure.closure_info env.top_env closure_id).arity
              in
              State.add_closure_type ~arity ~fields:1;
              let closure_typ : Type.Var.t = Closure { arity; fields = 1 } in
              let field = if arity = 1 then 2 else 3 in
              Ref_cast
                { typ
                ; r =
                    Unop
                      ( Struct_get { typ = closure_typ; field }
                      , Ref_cast { typ = closure_typ; r } )
                }
            | _ -> Ref_cast { typ; r }
          in
          (typ, Variable.Map.cardinal funs, of_value)
      in
      let dst_var = Expr.Local.fresh "rec_dst" in
      let src_var = Expr.Local.fresh "rec_src" in
      let copy_field i : Expr.no_value_expression =
        let field = first_field + i in
        NV_binop
          ( Struct_set { typ; field }
          , ( Var (V dst_var)
            , Unop (Struct_get { typ; field }, Var (V src_var)) ) )
      in
      NV_drop
        (Let
            { var = src_var
            ; typ = Rvar typ
            ; defining_expr = of_value src
            ; body =
                Let
                  { var = dst_var
                  ; typ = Rvar typ
                  ; defining_expr = of_value dst
                  ; body = Unit (NV_seq (List.init size copy_field))
                  }
            } )

  and conv_switch ~tail (env : env) (cond : Expr.t) (switch : Flambda.switch) :
    Expr.t =
    let default_id = Block_id.fresh "switch_default" in
    let branches _set cases =
      let cases, defs =
        List.fold_left
          (fun (map, defs) (i, branch) ->
              let id = Block_id.fresh (Printf.sprintf "switch_%i" i) in
              (Numbers.Int.Map.add i id map, (id, branch) :: defs) )
          (Numbers.Int.Map.empty, [])
          cases
      in
      let max_branch, default_branch =
        if Numbers.Int.Map.is_empty cases then (-1, default_id)
        else
          let max, max_branch = Numbers.Int.Map.max_binding cases in
          ( max
          , match switch.failaction with
          | None -> max_branch
          | Some _ -> default_id )
      in
      let cases =
        (* TODO max_branch should be sufficient sometimes: the default
           can replace the last case *)
        List.init (max_branch + 1) (fun i ->
          match Numbers.Int.Map.find_opt i cases with
          | None -> default_branch
          | Some branch -> branch )
      in
      (cases, defs)
    in
    let default_defs =
      match switch.failaction with
      | None -> []
      | Some default -> [ (default_id, default) ]
    in
    let br_table get_int cases defs : Expr.no_return =
      let default_branch : Block_id.t =
        match switch.failaction with
        | None -> fst (List.hd defs)
        | Some _ -> default_id
      in
      let cond : Expr.t = get_int cond in
      NR_br_table { cond; cases; default = default_branch }
    in
    let make_let_conts body defs : Expr.t =
      let fallthrough = Block_id.fresh "switch_result" in
      let add_def (body : Expr.no_return) (cont, branch) : Expr.no_return =
        NR_let_cont
          { cont
          ; params = []
          ; body
          ; handler =
              NR_br
                { cont = fallthrough; args = [ conv_expr ~tail env branch ] }
          }
      in
      let body = List.fold_left add_def body defs in
      let param = Expr.Local.fresh "switch_result" in
      Let_cont
        { cont = fallthrough
        ; params = [ (Some param, ref_eq) ]
        ; body = NR body
        ; handler = Var (V param)
        }
    in
    let block_br_table cases defs : Expr.no_return =
      let table = br_table (Block.get_tag ~cast:true) cases defs in
      if Numbers.Int.Set.mem Obj.lazy_tag switch.numblocks then
        let default : Expr.no_return = NR_br { cont = default_id; args = [] } in
        NR_if_then_else
          { cond = Unop (Ref_test Gen_block, cond)
          ; if_expr =
              NR_if_then_else
                { cond = Unop (Ref_test Array, cond)
                ; if_expr = default
                ; else_expr = table
                }
          ; else_expr = default
          }
      else table
    in
    if Numbers.Int.Set.is_empty switch.numconsts then
      let block_cases, block_defs = branches switch.numblocks switch.blocks in
      let defs = block_defs @ default_defs in
      make_let_conts (block_br_table block_cases block_defs) defs
    else if Numbers.Int.Set.is_empty switch.numblocks then
      let const_cases, const_defs = branches switch.numconsts switch.consts in
      let defs = const_defs @ default_defs in
      make_let_conts (br_table WInt.untag const_cases const_defs) defs
    else
      let const_cases, const_defs = branches switch.numconsts switch.consts in
      let block_cases, block_defs = branches switch.numblocks switch.blocks in
      let defs = const_defs @ block_defs @ default_defs in
      let body : Expr.no_return =
        let if_expr = br_table WInt.untag const_cases const_defs in
        let else_expr = block_br_table block_cases block_defs in
        NR_if_then_else
          { cond =
              (* TODO refactor to change this into a br_on_cast to avoid casting on i31 later *)
              Unop (Ref_test I31, cond)
          ; if_expr
          ; else_expr
          }
      in
      make_let_conts body defs

  and conv_named ~tail (env : env) (named : Flambda.named) : Expr.t =
    match named with
    | Prim (prim, args, _dbg) -> conv_prim env ~prim ~args
    | Symbol s -> WSymbol.get s
    | Expr (Var var) -> conv_var env var
    | Const c ->
      let c = match c with Int i -> WInt.const i | Char c -> Char.code c in
      Unop (I31_new, I32 (Int32.of_int c))
    | Expr e -> conv_expr ~tail env e
    | Read_symbol_field (symbol, field) ->
      Block.get_field ~field ~cast:true (WSymbol.get symbol)
    | Read_mutable mut_var -> read_mutable env mut_var
    | Project_var project_var ->
      let closure = conv_var env project_var.closure in
      Closure.project_var ~cast:() env.top_env project_var.closure_id
        project_var.var closure
    | Project_closure project_closure ->
      let set_of_closures = conv_var env project_closure.set_of_closures in
      Closure.project_closure ~cast:() env.top_env project_closure.closure_id
        set_of_closures
    | Move_within_set_of_closures move ->
      let closure = conv_var env move.closure in
      Closure.move_within_set_of_closures ~cast:() env.top_env
        ~start_from:move.start_from ~move_to:move.move_to closure
    | Set_of_closures set -> conv_set_of_closures env set
    | Allocated_const const ->
      let _typ, e = conv_allocated_const_expr const in
      split_large_array e

  and conv_prim env ~(prim : Clambda_primitives.primitive) ~args : Expr.t
    =
    let args = List.map (conv_var env) args in
    let arg1 args =
      match args with
      | [ a ] -> a
      | _ -> Misc.fatal_errorf "Wrong number of primitive arguments"
    in
    let args2 args =
      match args with
      | [ a; b ] -> (a, b)
      | _ -> Misc.fatal_errorf "Wrong number of primitive arguments"
    in
    let args3 args =
      match args with
      | [ a; b; c ] -> (a, b, c)
      | _ -> Misc.fatal_errorf "Wrong number of primitive arguments"
    in
    let runtime_prim name = runtime_call name args in
    let raising_prim name =
      check_pending_exception env.current_exception_handler ~typ:ref_eq
        (runtime_prim name) (fun res -> res )
    in
    let i32 v = WInt.untag v in
    let i31 v = WInt.tag v in
    let array_type (kind : Lambda.array_kind) : Type.Var.t =
      match kind with
      | Pfloatarray -> FloatArray
      | Pgenarray | Paddrarray | Pintarray -> Array
    in
    let array_length kind : Expr.t =
      let array = arg1 args in
      let typ = array_type kind in
      If_then_else
        { cond = Unop (Ref_test typ, array)
        ; if_expr = i31 (Unop (Array_len typ, Ref_cast { typ; r = array }))
        ; else_expr = runtime_prim "array_length"
        }
    in
    let array_get (kind : Lambda.array_kind) ~check_bounds otherwise =
      let array, index = args2 args in
      let typ = array_type kind in
      let otherwise =
        match kind with
        | Pfloatarray -> box_float (unbox_float otherwise)
        | Pgenarray | Paddrarray | Pintarray -> otherwise
      in
      inline_access ~typ ~check_bounds ~array ~index:(i32 index) ~otherwise
        (fun array index ->
          let element : Expr.t = Binop (Array_get typ, (array, index)) in
          match kind with
          | Pfloatarray -> box_float element
          | Pgenarray | Paddrarray | Pintarray -> element )
    in
    let array_set (kind : Lambda.array_kind) ~check_bounds otherwise =
      let array, index, value = args3 args in
      let typ = array_type kind in
      let value =
        match kind with
        | Pfloatarray -> unbox_float value
        | Pgenarray | Paddrarray | Pintarray -> value
      in
      inline_access ~typ ~check_bounds ~array ~index:(i32 index) ~otherwise
        (fun array index ->
          Unit (Array_set { typ; array; field = index; value }) )
    in
    match prim with
    | Paddint -> i31 (Expr.Binop (Expr.i32_add, args2 (List.map i32 args)))
    | Psubint -> i31 (Expr.Binop (Expr.i32_sub, args2 (List.map i32 args)))
    | Pmulint -> i31 (Expr.Binop (Expr.i32_mul, args2 (List.map i32 args)))
    | Pdivint (Safe | Unsafe) ->
      i31 (Expr.Binop (I_binop (Div S, S32), args2 (List.map i32 args)))
    | Pmodint (Safe | Unsafe) ->
      i31 (Expr.Binop (I_binop (Rem S, S32), args2 (List.map i32 args)))
    | Pnegint -> i31 (Binop (Expr.i32_sub, (I32 0l, i32 (arg1 args))))
    | Pandint -> i31 (Binop (Expr.i32_and, args2 (List.map i32 args)))
    | Porint -> i31 (Binop (Expr.i32_or, args2 (List.map i32 args)))
    | Pxorint -> i31 (Binop (Expr.i32_xor, args2 (List.map i32 args)))
    | Plslint -> i31 (Binop (Expr.i32_shl, args2 (List.map i32 args)))
    | Plsrint ->
      let value, shift = args2 (List.map i32 args) in
      let value : Expr.t = Binop (Expr.i32_and, (value, I32 0x7FFF_FFFFl)) in
      i31 (Binop (Expr.i32_shr_u, (value, shift)))
    | Pasrint -> i31 (Binop (Expr.i32_shr_s, args2 (List.map i32 args)))
    | Poffsetint n ->
      let n = Int32.of_int (WInt.const n) in
      i31 (Expr.Binop (Expr.i32_add, (i32 (arg1 args), I32 n)))
    | Poffsetref n ->
      let n = Int32.of_int (WInt.const n) in
      let ref_val = Block.get_field ~cast:true (arg1 args) ~field:0 in
      let value =
        i31 (Expr.Binop (Expr.i32_add, (i32 ref_val, I32 n)))
      in
      Unit (Block.set_field ~cast:true ~block:(arg1 args) ~field:0 value)
    | Pisout -> i31 (I_relop (S32, Lt U, args2 (List.map i32 args)))
    | Pabsfloat -> box_float (Unop (Abs_float, unbox_float (arg1 args)))
    | Pnegfloat -> box_float (Unop (Neg_float, unbox_float (arg1 args)))
    | Paddfloat ->
      box_float (Expr.Binop (Expr.f64_add, args2 (List.map unbox_float args)))
    | Psubfloat ->
      box_float (Expr.Binop (Expr.f64_sub, args2 (List.map unbox_float args)))
    | Pmulfloat ->
      box_float (Expr.Binop (Expr.f64_mul, args2 (List.map unbox_float args)))
    | Pdivfloat ->
      box_float (Expr.Binop (Expr.f64_div, args2 (List.map unbox_float args)))
    | Pfloatcomp cmp -> begin
        let relop, is_not = float_comparision cmp in
        let cmp_op : Expr.t =
          F_relop (S64, relop, args2 (List.map unbox_float args))
        in
        let op = match is_not with Id -> cmp_op | Not -> bool_not cmp_op in
        i31 op
      end
    | Pintoffloat ->
      i31
        (Unop
            ( I32_wrap_i64
            , Unop
                ( Trunc_sat { from_type = S64; to_type = S64; sign = S }
                , unbox_float (arg1 args) ) ) )
    | Pfloatofint ->
      box_float
        (Unop
            ( Convert { from_type = S32; to_type = S64; sign = S }
            , i32 (arg1 args) ) )
    | Pccall { prim_name = "caml_sys_const_word_size"; _ } -> i31 (I32 32l)
    | Pccall { prim_name = "caml_sys_const_int_size"; _ } -> i31 (I32 31l)
    | Pccall { prim_name = "caml_sys_const_max_wosize"; _ } ->
      i31 (I32 0x3F_FFFFl)
    | Pccall descr -> ccall env descr args
    | Pmakeblock (tag, _mut, _shape) -> Block.make ~tag args
    | Pfield field ->
      let arg = arg1 args in
      Block.get_field ~field ~cast:true arg
    | Psetfield (field, _kind, _init) ->
      let block, value = args2 args in
      Seq ([ Block.set_field ~cast:true ~field ~block value ], unit_value)
    | Pfield_computed ->
      let block, field = args2 args in
      Block.get_computed_field block ~field:(i32 field)
    | Psetfield_computed (_kind, _init) ->
      let block, field, value = args3 args in
      Unit (Block.set_computed_field ~block ~field:(i32 field) value)
    | Pduprecord (_, _) -> c_prim env ~alloc:false "caml_obj_dup" args
    | Pmakearray (_, _) when args = [] ->
      Array_new_fixed { typ = Array; fields = [] }
    | Pmakearray (Pfloatarray, _) ->
      split_large_array (Float_block.make (List.map unbox_float args))
    | Pmakearray ((Pintarray | Paddrarray), _) ->
      split_large_array (Array_new_fixed { typ = Array; fields = args })
    | Pmakearray (Pgenarray, _) ->
      If_then_else
        { cond = Unop (Ref_test Float, List.hd args)
        ; if_expr =
            split_large_array (Float_block.make (List.map unbox_float args))
        ; else_expr =
            split_large_array (Array_new_fixed { typ = Array; fields = args })
        }
    | Pduparray (_, _) -> runtime_prim "duparray"
    | Pfloatfield field ->
      let arg = arg1 args in
      box_float (Float_block.get_field ~field arg)
    | Psetfloatfield (field, _init) ->
      let block, value = args2 args in
      Seq
        ([ Float_block.set_field ~field ~block (unbox_float value) ], unit_value)
    | Popaque -> arg1 args
    | Pisint -> WInt.tag (Unop (Ref_test I31, arg1 args))
    | Pintcomp Ceq -> i31 (Expr.Binop (Ref_eq, args2 args))
    | Pintcomp cop -> begin
        let op : Expr.t =
          match cop with
          | Ceq -> Binop (Ref_eq, args2 args)
          | Cne -> bool_not (Binop (Ref_eq, args2 args))
          | Clt | Cgt | Cle | Cge ->
            let cmp = integer_comparision cop in
            I_relop (S32, cmp, args2 (List.map i32 args))
        in
        i31 op
      end
    | Pcompare_ints -> runtime_prim "compare_ints"
    | Pcompare_floats -> runtime_prim "compare_floats"
    | Pcompare_bints t -> WBint.compare t (args2 args)
    | Pbintofint t ->
      WBint.box t (WBint.conv ~from:Pint32 ~to_:t (i32 (arg1 args)))
    | Pintofbint t ->
      i31 (WBint.conv ~from:t ~to_:Pint32 (WBint.unbox t (arg1 args)))
    | Pcvtbint (from, to_) ->
      WBint.box to_ (WBint.conv ~from ~to_ (WBint.unbox from (arg1 args)))
    | Pnegbint t ->
      let args = (WBint.unboxed_const t 0, WBint.unbox t (arg1 args)) in
      WBint.box t (Binop (I_binop (Sub, WBint.size t), args))
    | Paddbint t -> WBint.binop t Add (args2 args)
    | Psubbint t -> WBint.binop t Sub (args2 args)
    | Pmulbint t -> WBint.binop t Mul (args2 args)
    | Pandbint t -> WBint.binop t And (args2 args)
    | Porbint t -> WBint.binop t Or (args2 args)
    | Pxorbint t -> WBint.binop t Xor (args2 args)
    | Pdivbint { size = t; is_safe = Safe | Unsafe } ->
      WBint.div t (args2 args)
    | Pmodbint { size = t; is_safe = Safe | Unsafe } ->
      WBint.binop t (Rem S) (args2 args)
    | Plslbint t -> WBint.binop_with_int t Shl (args2 args)
    | Plsrbint t -> WBint.binop_with_int t (Shr U) (args2 args)
    | Pasrbint t -> WBint.binop_with_int t (Shr S) (args2 args)
    | Pbintcomp (t, cop) -> WBint.relop t cop (args2 args)
    | Praise _raise_kind ->
      NR (Exceptions.raise env.current_exception_handler (arg1 args))
    | Pbyteslength | Pstringlength ->
      let typ : Type.Var.t = String in
      i31 (Unop (Array_len typ, Ref_cast { typ; r = arg1 args }))
    | Parraylength (Paddrarray | Pintarray) ->
      let typ : Type.Var.t = Array in
      i31 (Unop (Array_len typ, Ref_cast { typ; r = arg1 args }))
    | Parraylength ((Pfloatarray | Pgenarray) as kind) -> array_length kind
    | Parrayrefu (Paddrarray | Pintarray) ->
      let typ : Type.Var.t = Array in
      let array, field = args2 args in
      Binop (Array_get typ, (Ref_cast { typ; r = array }, i32 field))
    | Parrayrefu Pfloatarray ->
      let typ : Type.Var.t = FloatArray in
      let array, field = args2 args in
      box_float (Binop (Array_get typ, (Ref_cast { typ; r = array }, i32 field)))
    | Parrayrefu Pgenarray ->
      array_get Pgenarray ~check_bounds:false (runtime_prim "array_get_unsafe")
    | Parrayrefs kind ->
      array_get kind ~check_bounds:true (raising_prim "array_get_safe")
    | Parraysetu (Paddrarray | Pintarray) ->
      let typ : Type.Var.t = Array in
      let array, field, value = args3 args in
      Unit
        (Array_set
            { typ
            ; array = Ref_cast { typ; r = array }
            ; field = i32 field
            ; value
            } )
    | Parraysetu Pfloatarray ->
      let typ : Type.Var.t = FloatArray in
      let array, field, value = args3 args in
      Unit
        (Array_set
            { typ
            ; array = Ref_cast { typ; r = array }
            ; field = i32 field
            ; value = unbox_float value
            } )
    | Parraysetu Pgenarray ->
      array_set Pgenarray ~check_bounds:false (runtime_prim "array_set_unsafe")
    | Parraysets kind ->
      array_set kind ~check_bounds:true (raising_prim "array_set_safe")
    | Pnot -> i31 (bool_not (i32 (arg1 args)))
    | Pbytesrefs | Pstringrefs ->
      let array, index = args2 args in
      inline_access ~typ:String ~check_bounds:true ~array
        ~index:(i32 index) ~otherwise:(raising_prim "string_get")
        (fun array index ->
          i31
            (Binop
                ( Array_get_packed { typ = String; extend = U }
                , (array, index) ) ) )
    | Pbytesrefu | Pstringrefu ->
      let arr, idx = args2 args in
      i31
        (Binop
            ( Array_get_packed { typ = String; extend = U }
            , (Ref_cast { typ = String; r = arr }, i32 idx) ) )
    | Pbytessets ->
      let array, index, value = args3 args in
      inline_access ~typ:String ~check_bounds:true ~array
        ~index:(i32 index) ~otherwise:(raising_prim "bytes_set")
        (fun array index ->
          Unit
            (Array_set { typ = String; array; field = index; value = i32 value }) )
    | Pbytessetu ->
      let array, field, value = args3 args in
      Unit
        (Array_set
            { typ = String
            ; array = Ref_cast { typ = String; r = array }
            ; field = i32 field
            ; value = i32 value
            } )
    | Pstring_load (size, _) ->
      c_prim env ~alloc:true ("caml_string_get" ^ access_bits size) args
    | Pbytes_load (size, _) ->
      c_prim env ~alloc:true ("caml_bytes_get" ^ access_bits size) args
    | Pbytes_set (size, _) ->
      c_prim env ~alloc:true ("caml_bytes_set" ^ access_bits size) args
    | Pbswap16 -> c_prim env ~alloc:false "caml_bswap16" args
    | Pbbswap Pint32 -> c_prim env ~alloc:false "caml_int32_bswap" args
    | Pbbswap Pint64 -> c_prim env ~alloc:false "caml_int64_bswap" args
    | Pbbswap Pnativeint -> c_prim env ~alloc:false "caml_nativeint_bswap" args
    | Pbigarrayref _ | Pbigarrayset _ | Pbigarraydim _ | Pbigstring_load _
    | Pbigstring_set _ | Pint_as_pointer ->
      unimplemented
        (Format.asprintf "%a" Printclambda_primitives.primitive prim)
    | Pread_symbol _ | Psequand | Psequor ->
      Misc.fatal_errorf "Unexpected primitive in Flambda code: %a"
        Printclambda_primitives.primitive prim

  let conv_functions ~top_env (flambda : Flambda.program) =
    let constant_sets =
      Flambda_utils.all_lifted_constant_sets_of_closures flambda
    in
    List.fold_left
      (fun decls (set_of_closures : Flambda.set_of_closures) ->
          let function_decls = set_of_closures.function_decls in
          let constant_function =
            Set_of_closures_id.Set.mem function_decls.set_of_closures_id
              constant_sets
          in
          let closure_functions = Variable.Map.keys function_decls.funs in
          Variable.Map.fold
            (fun var function_declaration decls ->
                conv_function_declaration ~top_env ~closure_functions var
                  ~constant_function function_declaration
                @ decls )
            function_decls.funs decls )
      []
      (Flambda_utils.all_sets_of_closures flambda)

  let gen_closure_type ~arity : Type.descr =
    let head : Type.atom list =
      if arity = 1 then
        [ I8 (* arity *); Rvar (Func { arity = 1 }) (* generic func *) ]
      else
        [ I8 (* arity *)
        ; Rvar (Func { arity = 1 }) (* generic func *)
        ; Rvar (Func { arity }) (* direct call func *)
        ]
    in
    Struct { sub = Some Env; fields = head }

  let closure_type ~arity ~fields : Type.descr =
    let head : Type.atom list =
      if arity = 1 then
        [ I8 (* arity *); Rvar (Func { arity = 1 }) (* generic func *) ]
      else
        [ I8 (* arity *)
        ; Rvar (Func { arity = 1 }) (* generic func *)
        ; Rvar (Func { arity }) (* direct call func *)
        ]
    in
    let fields = List.init fields (fun _ -> ref_eq) in
    Struct { sub = Some (Gen_closure { arity }); fields = head @ fields }

  let partial_closure_type ~arity ~applied : Type.descr =
    let args = List.init applied (fun _ -> ref_eq) in
    let fields : Type.atom list =
      [ Type.I8 (* arity *)
      ; Type.Rvar (Func { arity = 1 }) (* generic func *)
      ; Type.Rvar (Gen_closure { arity })
      ]
      @ args
    in
    Struct { sub = Some Env; fields }

  let func_type size : Type.descr =
    let params = List.init size (fun _ -> ref_eq) in
    Func
      { params = params @ [ Type.Rvar Env ]
      ; results = Exceptions.func_result_type [ ref_eq ]
      }

  let caml_apply_type size : Type.descr =
    let params = List.init size (fun _ -> ref_eq) in
    Func
      { params = [ Type.Rvar Env ] @ params
      ; results = Exceptions.func_result_type [ ref_eq ]
      }

  let caml_curry_apply ~param_arg ~env_arg n =
    assert (n > 1);
    let partial_closure_arg_typ = Type.Var.Partial_closure (n, n - 1) in
    let partial_closure_var : Expr.Local.var = Partial_closure in
    let closure_arg_typ = Type.Var.Gen_closure { arity = n } in
    let closure_var : Expr.Local.var = Closure in
    let closure_args =
      let first_arg_field = 3 in
      List.init (n - 1) (fun i : Expr.t ->
        let field = first_arg_field + i in
        Unop
          ( Struct_get { typ = partial_closure_arg_typ; field }
          , Expr.Var (Expr.Local.V partial_closure_var) ) )
    in
    let args =
      closure_args @ [ Expr.Var param_arg; Expr.Var (V closure_var) ]
    in
    let func : Expr.t =
      Closure.get_direct_func (Expr.Var (Expr.Local.V closure_var)) ~arity:n
    in
    Expr.let_ partial_closure_var (Type.Rvar partial_closure_arg_typ)
      (Ref_cast { typ = partial_closure_arg_typ; r = Var env_arg })
      (Expr.let_ closure_var (Type.Rvar closure_arg_typ)
          (Unop
              ( Struct_get { typ = partial_closure_arg_typ; field = 2 }
              , Expr.Var (Expr.Local.V partial_closure_var) ) )
          (Call_ref
              { tail = true; typ = Type.Var.Func { arity = n }; args; func } ) )

  let caml_curry_alloc ~param_arg ~env_arg n m : Expr.t =
    (* arity, func, env, arg1..., argn-1, argn *)
    let closure_arg_typ = Type.Var.Partial_closure (n, m) in
    let closure_var : Expr.Local.var = Closure in
    let closure_local = Expr.Local.V closure_var in
    let closure_args =
      let first_arg_field = 3 in
      List.init m (fun i : Expr.t ->
        let field = first_arg_field + i in
        Unop
          (Struct_get { typ = closure_arg_typ; field }, Expr.Var closure_local) )
    in
    let closure_field =
      if m = 0 then
        Expr.Ref_cast
          { typ = Type.Var.Gen_closure { arity = n }; r = Var env_arg }
      else
        Expr.Unop
          ( Struct_get { typ = closure_arg_typ; field = 2 }
          , Expr.Var closure_local )
    in
    let fields =
      [ Expr.I32 1l; Expr.Ref_func (Caml_curry (n, m + 1)); closure_field ]
      @ closure_args @ [ Expr.Var param_arg ]
    in
    let body : Expr.t =
      Struct_new (Type.Var.Partial_closure (n, m + 1), fields)
    in
    if m = 0 then body
    else
      Expr.let_ closure_var (Type.Rvar closure_arg_typ)
        (Ref_cast { typ = closure_arg_typ; r = Var env_arg })
        body

  let caml_curry n m =
    let param_arg = Param.P ("arg", 0) in
    let env_arg = Param.Env in
    let body =
      if n = 0 then Expr.NR Unreachable
      else if m = n - 1 then
        caml_curry_apply ~param_arg:(Expr.Local.Param param_arg)
          ~env_arg:(Expr.Local.Param env_arg) n
      else
        caml_curry_alloc ~param_arg:(Expr.Local.Param param_arg)
          ~env_arg:(Expr.Local.Param env_arg) n m
    in
    Func.Decl
      { params = [ (param_arg, ref_eq); (env_arg, Type.Rvar Type.Var.Env) ]
      ; body = Exceptions.function_body_value body ref_eq
      ; type_decl = Some (Func { arity = 1 })
      }

  let caml_apply n =
    let closure_param = Param.P ("closure", 0) in
    let param_i i = Param.P ("param", i) in
    let params = List.init n (fun i -> (param_i i, ref_eq)) in
    let rec build closure_var n params : Expr.t =
      let mk_call ~tail param =
        Exceptions.function_call_handling ~tail Exceptions.function_return
          (Expr.Call_ref
              { typ = Func { arity = 1 }
              ; args = [ Var (Param param); Var closure_var ]
              ; func = Closure.get_gen_func (Var closure_var)
              ; tail
              } )
      in
      match params with
      | [] -> assert false
      | [ (param, _typ) ] -> mk_call ~tail:true param
      | (param, _typ) :: params ->
        let var : Expr.Local.var = Fresh ("partial_closure", n) in
        let call : Expr.t = Closure.cast (mk_call ~tail:false param) in
        let body = build (Expr.Local.V var) (n + 1) params in
        Let { var; typ = Rvar Env; defining_expr = call; body }
    in
    let one_by_one = build (Param closure_param) 0 params in
    let body : Expr.t =
      let other_arity = Block_id.fresh "other_arity" in
      let typ = Type.Var.Gen_closure { arity = n } in
      let closure : Expr.t = Var (V Closure) in
      let args =
        List.map (fun (param, _) : Expr.t -> Var (Param param)) params
        @ [ closure ]
      in
      Let_cont
        { cont = other_arity
        ; params = [ (None, ref_eq) ]
        ; handler = one_by_one
        ; body =
            Let
              { var = Closure
              ; typ = Rvar typ
              ; defining_expr =
                  Br_on_cast_fail
                    { typ
                    ; r = Var (Param closure_param)
                    ; if_fail = other_arity
                    }
              ; body =
                  Call_ref
                    { typ = Func { arity = n }
                    ; args
                    ; func = Closure.get_direct_func closure ~arity:n
                    ; tail = true
                    }
              }
        }
    in
    Func.Decl
      { params = (closure_param, Type.Rvar Env) :: params
      ; body = Exceptions.function_body_value body ref_eq
      ; type_decl = None
      }

  let c_import (descr : Primitive.description) =
    let repr_type (t : Primitive.native_repr) : Type.atom =
      if descr.prim_native_name = "" then
        assert (t = Primitive.Same_as_ocaml_repr);
      match t with
      | Same_as_ocaml_repr -> ref_eq
      | Unboxed_float -> Type.F64
      | Unboxed_integer Pnativeint -> Type.I32
      | Unboxed_integer Pint32 -> Type.I32
      | Unboxed_integer Pint64 -> Type.I64
      | Untagged_int -> Type.I32
    in
    let params = List.map repr_type descr.prim_native_repr_args in
    let result = [ repr_type descr.prim_native_repr_res ] in
    Func.Import
      { params
      ; result
      ; typ = None
      ; module_ = imports_module
      ; name = Func_id.prim_func_name descr
      }

  let runtime_import (descr : Runtime_import.t) =
    let params = List.init descr.arity (fun _ -> ref_eq) in
    let result = [ ref_eq ] in
    Func.Import
      { params
      ; result
      ; typ = None
      ; module_ = runtime_module
      ; name = descr.name
      }

  let global_import (sym : Global_import.t) =
    let module_ =
      if Compilenv.is_predefined_exception sym then runtime_module
      else
        Linkage_name.to_string
        @@ Compilation_unit.get_linkage_name (Symbol.compilation_unit sym)
    in
    Const.Import
      { typ = ref_eq; mut = false; module_; name = WSymbol.export_name sym }

  let func_import_name ({ id; cannot_raise; _ } : Func_import.t) : Func_id.t =
    let name = Func_id.of_closure_id id in
    if cannot_raise then Cannot_raise name else name

  let func_import ({ id; arity; cannot_raise } as import : Func_import.t) =
    let module_ =
      Linkage_name.to_string
      @@ Compilation_unit.get_linkage_name (Closure_id.get_compilation_unit id)
    in
    let params = List.init arity (fun _ -> ref_eq) @ [ Type.Rvar Env ] in
    Func.Import
      { params
      ; result =
          (if cannot_raise then [ ref_eq ]
            else Exceptions.func_result_type [ ref_eq ])
      ; typ = (if cannot_raise then None else Some (Func { arity }))
      ; module_
      ; name = Func_id.name (func_import_name import)
      }

  let func_1_and_env =
    let env =
      let fields : Type.atom list =
        [ I8 (* arity *); Rvar (Func { arity = 1 }) (* generic func *) ]
      in
      (Type.Var.Env, Type.Struct { sub = None; fields })
    in
    let func_1 =
      let name = Type.Var.Func { arity = 1 } in
      let descr = func_type 1 in
      (name, descr)
    in
    Decl.Type_rec [ func_1; env ]

  let float_type =
    Decl.Type (Type.Var.Float, Type.Struct { sub = None; fields = [ F64 ] })

  let int32_type =
    Decl.Type (Type.Var.Int32, Type.Struct { sub = None; fields = [ I32 ] })

  let int64_type =
    Decl.Type (Type.Var.Int64, Type.Struct { sub = None; fields = [ I64 ] })

  let nativeint_type =
    Decl.Type (Type.Var.Nativeint, Type.Struct { sub = None; fields = [ I32 ] })

  let string_type =
    Decl.Type (Type.Var.String, Type.Array { sub = None; fields = I8 })

  let gen_block_type = Decl.Type (Type.Var.Gen_block, Block.gen_block)

  let array_type =
    Decl.Type
      (Type.Var.Array, Type.Array { sub = Some Gen_block; fields = ref_eq })

  let exn_imports =
    let import name typ ~mut =
      let descr =
        Const.Import { typ; mut; module_ = runtime_module; name = Global.name name }
      in
      Decl.Const { name; export = None; descr }
    in
    [ import exn_pending I32 ~mut:true; import exn_value ref_eq ~mut:true ]

  let floatarray_type =
    Decl.Type (Type.Var.FloatArray, Type.Array { sub = None; fields = F64 })

  let define_types_smaller ~max_size ~name ~decl ~decls =
    let sizes = List.init (max_size + 1) (fun i -> i) in
    List.fold_left
      (fun decls size ->
          let name = name size in
          let decl = decl name size in
          decl @ decls )
      decls (List.rev sizes)

  let make_common () =
    let decls = [] in
    let decls =
      Arity.Set.fold
        (fun arity decls ->
            let ms = List.init (max arity 1) (fun i -> i) in
            List.fold_left
              (fun decls applied_args ->
                  let decl =
                    Decl.Func
                      { name = Func_id.Caml_curry (arity, applied_args)
                      ; descr = caml_curry arity applied_args
                      }
                  in
                  decl :: decls )
              decls ms )
        (Arity.Set.remove 1 !State.arities)
        decls
    in
    let decls =
      Arity.Set.fold
        (fun arity decls ->
            let decl =
              Decl.Func
                { name = Func_id.Caml_apply arity; descr = caml_apply arity }
            in
            decl :: decls )
        !State.caml_applies decls
    in
    let decls =
      C_import.Set.fold
        (fun (descr : Primitive.description) decls ->
            let name = Func_id.prim_name descr in
            let descr = c_import descr in
            Decl.Func { name; descr } :: decls )
        !State.c_imports decls
    in
    let decls =
      Runtime_import.Set.fold
        (fun (descr : Runtime_import.t) decls ->
            let name = Func_id.Runtime descr.name in
            let descr = runtime_import descr in
            Decl.Func { name; descr } :: decls )
        !State.runtime_imports decls
    in
    let decls =
      Global_import.Set.fold
        (fun (sym : Global_import.t) decls ->
            let name = Global.Sym sym in
            let descr = global_import sym in
            Decl.Const { name; export = None; descr } :: decls )
        !State.global_imports decls
    in
    let decls =
      Func_import.Set.fold
        (fun (import : Func_import.t) decls ->
            let name = func_import_name import in
            let descr = func_import import in
            Decl.Func { name; descr } :: decls )
        !State.func_imports decls
    in
    let decls =
      define_types_smaller
        ~max_size:(Arity.Set.max_elt !State.block_sizes)
        ~name:(fun size -> Type.Var.Block { size })
        ~decl:Block.type_decl ~decls
    in
    let decls =
      Arity.Set.fold
        (fun arity decls ->
            let ms = List.init arity (fun i -> i) in
            List.fold_left
              (fun decls applied_args ->
                  let decl =
                    Decl.Type
                      ( Type.Var.Partial_closure (arity, applied_args)
                      , partial_closure_type ~arity ~applied:applied_args )
                  in
                  decl :: decls )
              decls ms )
        (Arity.Set.remove 1 !State.arities)
        decls
    in
    let decls =
      Closure_type.Set.fold
        (fun { arity; fields } decls ->
            let name = Type.Var.Closure { arity; fields } in
            let descr = closure_type ~arity ~fields in
            Decl.Type (name, descr) :: decls )
        !State.closure_types decls
    in
    let decls =
      Arity.Set.fold
        (fun arity decls ->
            let name = Type.Var.Gen_closure { arity } in
            let descr = gen_closure_type ~arity in
            Decl.Type (name, descr) :: decls )
        !State.arities decls
    in
    let decls =
      C_import_func_type.Set.fold
        (fun (descr : Type.Var.c_import_func_type) decls ->
            c_import_type descr :: decls )
        !State.c_import_func_types decls
    in
    let decls =
      Arity.Set.fold
        (fun arity decls ->
            let name = Type.Var.Func { arity } in
            let descr = func_type arity in
            Decl.Type (name, descr) :: decls )
        (Arity.Set.remove 1 !State.arities)
        decls
    in
    let decls =
      Arity.Set.fold
        (fun arity decls ->
            let name = Type.Var.Caml_apply_func { arity } in
            let descr = caml_apply_type arity in
            Decl.Type (name, descr) :: decls )
        (Arity.Set.remove 1 !State.caml_applies)
        decls
    in
    let decls =
      float_type :: int32_type :: int64_type :: nativeint_type :: string_type
      :: gen_block_type :: array_type :: floatarray_type :: func_1_and_env
      :: (exn_imports @ decls)
    in
    decls
end

module ToWasm = struct
  module Cst = Wat.Cst
  module C = Wat.C

  let option_to_list = function None -> [] | Some v -> [ v ]

  let tvar v = Type.Var.name v

  let gvar v = Global.name v

  let unit = Cst.node "ref.i31" [ C.i32 0l ]

  let nn_name (nn : Expr.nn) = match nn with S32 -> "32" | S64 -> "64"

  let sx_name (sx : Expr.sx) = match sx with S -> "s" | U -> "u"

  let ibinop_name (op : Expr.ibinop) =
    match op with
    | Add -> "add"
    | Sub -> "sub"
    | Mul -> "mul"
    | Div s -> Printf.sprintf "div_%s" (sx_name s)
    | Rem s -> Printf.sprintf "rem_%s" (sx_name s)
    | And -> "and"
    | Or -> "or"
    | Xor -> "xor"
    | Shl -> "shl"
    | Shr s -> Printf.sprintf "shr_%s" (sx_name s)
    | Rotl -> "rotl"
    | Rotr -> "rotr"

  let fbinop_name (op : Expr.fbinop) =
    match op with
    | Add -> "add"
    | Sub -> "sub"
    | Mul -> "mul"
    | Div -> "div"
    | Min -> "min"
    | Max -> "max"
    | Copysign -> "copysign"

  let conv_binop (op : Expr.binop) args =
    match op with
    | I_binop (op, size) ->
      let name = Printf.sprintf "i%s.%s" (nn_name size) (ibinop_name op) in
      Cst.node name args
    | F_binop (op, size) ->
      let name = Printf.sprintf "f%s.%s" (nn_name size) (fbinop_name op) in
      Cst.node name args
    | Ref_eq -> Cst.node "ref.eq" args
    | Array_get typ -> C.array_get typ args
    | Array_get_packed { typ; extend } -> C.array_get_packed typ extend args

  let conv_nv_binop (op : Expr.nv_binop) block value =
    match op with
    | Struct_set { typ; field } -> [ C.struct_set typ field block value ]

  let num_type_name (n : Expr.num_type) =
    match n with
    | I S32 -> "i32"
    | I S64 -> "i64"
    | F S32 -> "f32"
    | F S64 -> "f64"

  let size_name (nn : Expr.nn) = match nn with S64 -> "64" | S32 -> "32"

  let sign_name (sx : Expr.sx) = match sx with S -> "s" | U -> "u"

  let conv_unop (op : Expr.unop) arg =
    match op with
    | I31_get_s -> Cst.node "i31.get_s" [ arg ]
    | I31_new -> Cst.node "ref.i31" [ arg ]
    | Struct_get { typ; field } -> C.struct_get typ field arg
    | Struct_get_packed { typ; field; extend } ->
      C.struct_get_packed extend typ field arg
    | Ref_cast_i31 -> Cst.node "ref.cast" [ Cst.node "ref" [Cst.atom "i31"]; arg ]
    | Ref_test typ -> Cst.node "ref.test" [ C.reft typ; arg ]
    | Array_len t -> C.array_len t arg
    | Reinterpret { from_type; to_type } ->
      let name =
        Printf.sprintf "%s.reinterpret_%s" (num_type_name to_type)
          (num_type_name from_type)
      in
      Cst.node name [ arg ]
    | I32_wrap_i64 -> Cst.node "i32.wrap_i64" [ arg ]
    | I64_extend_i32 sign ->
      Cst.node (Printf.sprintf "i64.extend_i32_%s" (sign_name sign)) [ arg ]
    | Convert { from_type; to_type; sign } ->
      let name =
        Printf.sprintf "f%s.convert_i%s_%s" (size_name to_type)
          (size_name from_type) (sign_name sign)
      in
      Cst.node name [ arg ]
    | Trunc_sat { from_type; to_type; sign } ->
      let name =
        Printf.sprintf "i%s.trunc_sat_f%s_%s" (size_name to_type)
          (size_name from_type) (sign_name sign)
      in
      Cst.node name [ arg ]
    | Abs_float -> Cst.node "f64.abs" [ arg ]
    | Neg_float -> Cst.node "f64.neg" [ arg ]

  let irelop_name nn (op : Expr.irelop) =
    match op with
    | Eq -> Format.asprintf "i%s.eq" (nn_name nn)
    | Ne -> Format.asprintf "i%s.ne" (nn_name nn)
    | Lt sx -> Format.asprintf "i%s.lt_%s" (nn_name nn) (sx_name sx)
    | Gt sx -> Format.asprintf "i%s.gt_%s" (nn_name nn) (sx_name sx)
    | Le sx -> Format.asprintf "i%s.le_%s" (nn_name nn) (sx_name sx)
    | Ge sx -> Format.asprintf "i%s.ge_%s" (nn_name nn) (sx_name sx)

  let conv_irelop nn op a1 a2 = Cst.node (irelop_name nn op) [ a1; a2 ]

  let frelop_name nn (op : Expr.frelop) =
    match op with
    | Eq -> Format.asprintf "f%s.eq" (nn_name nn)
    | Ne -> Format.asprintf "f%s.ne" (nn_name nn)
    | Lt -> Format.asprintf "f%s.lt" (nn_name nn)
    | Gt -> Format.asprintf "f%s.gt" (nn_name nn)
    | Le -> Format.asprintf "f%s.le" (nn_name nn)
    | Ge -> Format.asprintf "f%s.ge" (nn_name nn)

  let conv_frelop nn op a1 a2 = Cst.node (frelop_name nn op) [ a1; a2 ]

  let group ~typ e = match e with [ v ] -> v | _ -> C.group_block [ typ ] e

  let int_type (size : Expr.nn) : Type.atom =
    match size with S32 -> I32 | S64 -> I64

  let num_type (n : Expr.num_type) : Type.atom =
    match n with I size -> int_type size | F _ -> F64

  let element_type (typ : Type.Var.t) : Type.atom =
    match typ with FloatArray -> F64 | String -> I32 | _ -> ref_eq

  let operand_type (op : Expr.unop) : Type.atom =
    match op with
    | I31_new | I64_extend_i32 _ -> I32
    | I32_wrap_i64 -> I64
    | Convert { from_type; _ } -> int_type from_type
    | Reinterpret { from_type; _ } -> num_type from_type
    | Trunc_sat _ | Abs_float | Neg_float -> F64
    | I31_get_s | Struct_get _ | Struct_get_packed _ | Ref_cast_i31
    | Ref_test _ | Array_len _ ->
      ref_eq

  let argument_types (typ : Type.Var.t) args : Type.atom list =
    match typ with
    | C_import_func { params; _ } ->
      List.map
        (fun (param : Type.Var.C_import_atom.t) : Type.atom ->
            match param with
            | I32 -> I32
            | I64 -> I64
            | Float -> F64
            | Val -> ref_eq )
        params
    | _ -> List.map (fun _ -> ref_eq) args

  let local_type (var : Expr.Local.var) : Type.atom =
    match var with Raw { boxed; _ } -> Type.unboxed boxed | _ -> ref_eq

  let block_types : (Block_id.t, Type.atom list) Hashtbl.t = Hashtbl.create 64

  let rec ends_with_if (expr : Expr.t) =
    match expr with
    | If_then_else _ -> true
    | Let { body; _ } | Let2 { body; _ } | Seq (_, body) -> ends_with_if body
    | _ -> false

  let rec conv_expr ?(typ = ref_eq) ?if_chain (expr : Expr.t) : Cst.t list =
    match expr with
    | Var v -> [ C.local_get v ]
    | Binop (op, (arg1, arg2)) ->
      let typ1, typ2 =
        match op with
        | I_binop (_, size) -> (int_type size, int_type size)
        | F_binop _ -> (Type.F64, Type.F64)
        | Ref_eq -> (ref_eq, ref_eq)
        | Array_get _ | Array_get_packed _ -> (ref_eq, Type.I32)
      in
      [ conv_binop op
          [ conv_expr_group ~typ:typ1 arg1; conv_expr_group ~typ:typ2 arg2 ]
      ]
    | I_relop (nn, op, (arg1, arg2)) ->
      let typ = int_type nn in
      [ conv_irelop nn op (conv_expr_group ~typ arg1)
          (conv_expr_group ~typ arg2)
      ]
    | F_relop (nn, op, (arg1, arg2)) ->
      let typ = Type.F64 in
      [ conv_frelop nn op (conv_expr_group ~typ arg1)
          (conv_expr_group ~typ arg2)
      ]
    | Unop (op, arg) ->
      [ conv_unop op (conv_expr_group ~typ:(operand_type op) arg) ]
    | Let { var; typ = var_typ; defining_expr; body } ->
      C.local_set (Expr.Local.V var) (conv_expr_group ~typ:var_typ defining_expr)
      :: conv_expr ~typ ?if_chain body
    | Let2 { var1; typ1 = _; var2; typ2 = _; defining_expr; body } ->
      C.local_set (Expr.Local.V var1)
        (C.local_set (Expr.Local.V var2)
            (conv_expr_group defining_expr))
      :: conv_expr ~typ ?if_chain body
    | I32 i -> [ C.i32 i ]
    | I64 i -> [ C.i64 i ]
    | F64 f -> [ C.f64 f ]
    | Struct_new (typ, fields) ->
      let field_typ =
        match typ with
        | Float | Int32 | Int64 | Nativeint -> Type.unboxed typ
        | _ -> ref_eq
      in
      let fields = List.map (conv_expr_group ~typ:field_typ) fields in
      [ C.struct_new_canon typ fields ]
    | Array_new_fixed { typ; fields } ->
      let size = List.length fields in
      let fields =
        List.map (conv_expr_group ~typ:(element_type typ)) fields
      in
      [ C.array_new_canon_fixed typ size fields ]
    | Array_new { typ; init; len } ->
      [ C.array_new typ ~init:(conv_expr_group ~typ:(element_type typ) init) ~len ]
    | Ref_func fid -> [ C.ref_func fid ]
    | Call_ref { typ; args; func; tail } ->
      let args =
        List.map (fun arg -> conv_expr_group arg) (args @ [ func ])
      in
      if tail then [ C.return_call_ref typ args ] else [ C.call_ref typ args ]
    | Call { typ; args; func; tail } ->
      let args =
        List.map2
          (fun typ arg -> conv_expr_group ~typ arg)
          (argument_types typ args) args
      in
      if tail then
        (* TODO do something about C calls that does not return exceptions ? *)
        [ C.return_call func args ]
      else [ C.call func args ]
    | Ref_cast { typ; r } -> [ C.ref_cast typ [ conv_expr_group r ] ]
    | Global_get g -> [ C.global_get g ]
    | Seq (effects, last) ->
      let effects = List.map conv_no_value effects in
      let last = conv_expr ~typ ?if_chain last in
      List.flatten effects @ last
    | If_then_else { cond; if_expr; else_expr } -> begin
        match if_chain with
        | Some cont ->
          C.if_then_else [] (conv_cond cond)
            [ C.br cont [ conv_expr_group ~typ if_expr ] ]
            []
          :: conv_expr ~typ ~if_chain:cont else_expr
        | None when ends_with_if else_expr ->
          let cont = Block_id.fresh "if_chain" in
          [ C.block cont [ typ ] (conv_expr ~typ ~if_chain:cont expr) ]
        | None ->
          [ C.if_then_else [ typ ] (conv_cond cond) (conv_expr ~typ if_expr)
              (conv_expr ~typ else_expr)
          ]
      end
    | Let_cont { cont; params; handler; body } -> begin
        let result_types = List.map snd params in
        Hashtbl.replace block_types cont result_types;
        let fallthrough = Block_id.not_id cont in
        let body =
          C.block cont result_types [ C.br fallthrough [ conv_expr_group ~typ body ] ]
        in
        let handler_expr = conv_expr ~typ handler in
        let handler =
          List.map
            (fun (var, _typ) ->
                match var with
                | Some var -> C.local_set' (Expr.Local.V var)
                | None -> C.drop' )
            (List.rev params)
          @ handler_expr
        in
        [ C.block fallthrough [ typ ] (body :: handler) ]
      end
    | Br_if { cond; if_true; if_else } ->
      [ C.br_if if_true (conv_cond cond) ] @ conv_expr ~typ if_else
    | Br_on_cast_fail { typ; r; if_fail } ->
      [ C.br_on_cast_fail if_fail typ (conv_expr_group r) ]
    | Br_table { cond; cases; default } ->
      [ C.br_table (conv_cond cond) (cases @ [ default ]) ]
    | Try { body; handler; result_typ; param = local, typ } ->
      let body = conv_expr body in
      let handler = C.local_set (V local) (C.pop typ) :: conv_expr handler in
      [ C.try_ ~result_typ ~body ~handler ~typ ]
    | Unit e -> conv_no_value e @ [ unit ]
    | NR nr -> conv_no_return nr

  and conv_expr_group ?(typ = ref_eq) e = group ~typ (conv_expr ~typ e)

  and conv_cond e = conv_expr_group ~typ:Type.I32 e

  and conv_no_value (nv : Expr.no_value_expression) =
    match nv with
    | NV_seq effects ->
      let effects = List.map conv_no_value effects in
      List.flatten effects
    | NV_drop e -> [ C.drop (conv_expr_group e) ]
    | Assign { being_assigned; new_value } ->
      [ C.local_set (Expr.Local.V being_assigned)
          (conv_expr_group ~typ:(local_type being_assigned) new_value)
      ]
    | Array_set { typ; array; field; value } ->
      [ C.array_set typ
          [ conv_expr_group array
          ; conv_cond field
          ; conv_expr_group ~typ:(element_type typ) value
          ]
      ]
    | Array_copy { typ; dst; dst_offset; src; len } ->
      [ C.array_copy typ ~dst:(conv_expr_group dst) ~dst_offset
          ~src:(conv_expr_group src) ~len
      ]
    | Global_set (g, e) -> [ C.global_set g (conv_expr_group e) ]
    | NV_binop (op, (arg1, arg2)) ->
      conv_nv_binop op (conv_expr_group arg1) (conv_expr_group arg2)
    | Loop { cont; body } -> [ C.loop cont [] (conv_no_value body) ]
    | NV_if_then_else { cond; if_expr; else_expr } ->
      [ C.if_then_else [] (conv_cond cond) (conv_no_value if_expr)
          (conv_no_value else_expr)
      ]
    | NV_br_if { cond; if_true } -> [ C.br_if if_true (conv_cond cond) ]
    | NV -> []
    | Call_multi { func; args; bind; assign } ->
      C.call func (List.map (fun arg -> conv_expr_group arg) args)
      :: List.rev_map
           (fun var -> C.local_set' (Expr.Local.V var))
           (List.map fst bind @ assign)
    | NV_call { typ; args; func; tail } ->
      let args = List.map (fun arg -> conv_expr_group arg) args in
      if tail then
        (* This should be
           {[ [ C.return_call func args ] ]}
           But return call is not handled by the gc branch so we play a trick
           with return_call_ref
        *)
        let _ = typ in
        [ C.return_call func args ]
        (* [ C.return_call_ref typ (args @ [ C.ref_func func ]) ] *)
      else [ C.call func args ]

  and conv_no_return (nr : Expr.no_return) =
    match nr with
    | NR_seq (effects, last) ->
      List.concat_map conv_no_value effects @ conv_no_return last
    | NR_br_table { cond; cases; default } ->
      [ C.br_table (conv_cond cond) (cases @ [ default ]) ]
    | NR_let_cont { cont; params; handler; body } ->
      let result_types = List.map snd params in
      let body = conv_no_return body in
      let handler =
        List.map
          (fun (var, _typ) ->
              match var with
              | Some var -> C.local_set' (Expr.Local.V var)
              | None -> C.drop' )
          params
        @ conv_no_return handler
      in
      C.block cont result_types body :: handler
    | NR_if_then_else { cond; if_expr; else_expr } ->
      [ C.if_then_else [] (conv_cond cond) (conv_no_return if_expr)
          (conv_no_return else_expr)
      ]
    | NR_br { cont; args } ->
      let types =
        match Hashtbl.find_opt block_types cont with
        | Some types -> types
        | None -> List.map (fun _ -> ref_eq) args
      in
      let args =
        List.map2 (fun typ arg -> conv_expr_group ~typ arg) types args
      in
      [ C.br cont [ C.br cont args ] ]
    | NR_return args -> [ C.return (List.map (fun arg -> conv_expr_group arg) args) ]
    | Throw e -> [ C.throw (conv_expr_group e) ]
    | Unreachable -> [ C.unreachable ]

  let conv_const name export (const : Const.t) =
    let export_name = Option.map Conv.WSymbol.export_name export in
    match const with
    | Struct { typ; fields } ->
      let field (field : Const.field) : Cst.t =
        match field with
        | I8 i | I16 i -> C.i32_ i
        | I31 i -> C.i31_new (C.i32_ i)
        | Ref_func f -> C.ref_func f
        | Global g -> C.global_get g
      in
      C.global (Global.name name) export_name (C.reft typ)
        [ C.struct_new_canon typ (List.map field fields) ]
    | Array { typ; fields } ->
      let field (field : Const.field) : Cst.t =
        match field with
        | I8 i | I16 i -> C.i32_ i
        | I31 i -> C.i31_new (C.i32_ i)
        | Ref_func f -> C.ref_func f
        | Global g -> C.global_get g
      in
      let size = List.length fields in
      C.global (Global.name name) export_name (C.reft typ)
        [ C.array_new_canon_fixed typ size (List.map field fields) ]
    | Expr { typ; e } ->
      C.global (Global.name name) export_name (C.type_atom typ) (conv_expr e)
    | Import { typ; mut; module_; name = import_name } ->
      C.global_import (Global.name name) ~mut (C.type_atom typ) module_
        import_name

  let conv_func name (func : Func.t) =
    match func with
    | Import { module_; name = prim_name; typ; params; result } ->
      let typ = C.func_type ~name ?typ params result in
      [ (* The declare shouldn't be required: the should not be any reference to an
           imported function, but calls are compiled as ref_call for the tail rec
           hack so we need that for now *)
        C.declare_func name
      ; C.import module_ prim_name typ
      ]
    | Decl { params; body; type_decl } ->
      let func =
        let locals = Expr.required_locals body in
        let params = List.map (fun (p, t) -> C.param p t) params in
        let locals =
          Expr.Local.Map.fold (fun v t l -> C.local v t :: l) locals []
        in
        let body, result =
          match body with
          | Value body ->
            let exprs =
              List.map
                (fun (expr, typ) -> C.group_block [ typ ] (conv_expr expr))
                body
            in
            (exprs, List.map (fun (_, typ) -> C.result typ) body)
          | No_value body -> (conv_no_value body, [])
          | Return (body, result) ->
            (conv_no_return body, List.map C.result result)
        in
        C.func ~name ~type_decl ~params ~locals ~result ~body
      in
      [ C.declare_func name; func ]

  let conv_type (name : Type.Var.t) (descr : Type.descr) =
    let final =
      match name with
      | Env | Gen_closure _ | Gen_block | Block _ -> false
      | _ -> true
    in
    match descr with
    | Struct { sub; fields } ->
      let descr = C.struct_type ~final ~sub fields in
      C.type_ name descr
    | Array { sub; fields } ->
      let descr = C.array_type fields in
      let descr =
        C.sub ~final sub descr
      in
      C.type_ name descr
    | Func { params; results } -> C.type_ name (C.func_type params results)

  let conv_type_rec types =
    C.rec_ (List.map (fun (name, descr) -> conv_type name descr) types)

  let rec conv_decl = function
    | [] -> [ C.start Start ]
    | Decl.Const { name; export; descr } :: tl ->
      conv_const name export descr :: conv_decl tl
    | Decl.Func { name; descr } :: tl ->
      let func = conv_func name descr in
      func @ conv_decl tl
    | Decl.Type (name, descr) :: tl ->
      let type_ = conv_type name descr in
      type_ :: conv_decl tl
    | Decl.Type_rec types :: tl ->
      let type_ = conv_type_rec types in
      type_ :: conv_decl tl

  let conv_module module_ = C.module_ (conv_decl module_)
end

let output_wat ppf wat = Format.pp_print_string ppf wat

let output_file ~output_prefix ~module_ =
  let watfile = output_prefix ^ ".wat" in
  let oc = open_out_bin watfile in
  let ppf = Format.formatter_of_out_channel oc in
  Misc.try_finally
    ~always:(fun () ->
      Format.fprintf ppf "@.";
      close_out oc )
    (* ~exceptionally:(fun () -> Misc.remove_file watfile) *)
    (fun () ->
        output_wat ppf module_;
        Format.fprintf ppf "@\n")

let run ~offsets (flambda : Flambda.program) =
  State.reset ();
  Conv.loop_functions := [];
  let top_env =
    Conv.{ offsets; recursive_functions = recursive_functions flambda }
  in
  let m = Conv.conv_body top_env flambda.program_body [] in
  let closure_types =
    let local_closure_types = Conv.closure_types_from_info offsets in
    let imported_closure_types =
      let export_info = Compilenv.approx_env () in
      Conv.closure_types_from_info export_info.wasm_offsets
    in
    (* TODO filter imported closure types *)
    imported_closure_types @ local_closure_types
  in
  let functions = Conv.conv_functions ~top_env flambda in
  let m = Wunbox.module_ (closure_types @ m @ functions @ !Conv.loop_functions) in
  let common = Conv.make_common () in
  let wasm =
    Profile.record_call "ToWasm" (fun () -> ToWasm.conv_module (common @ m))
  in
  (* Format.printf "@.%a@." ToWasm.Cst.emit wasm; *)
  let emit = if Wstate.pp_wat then ToWasm.Cst.pp else ToWasm.Cst.emit in
  let wasm = Format.asprintf "%a" emit wasm in
  Wat.{ module_ = wasm }

let emit ~to_file ~output_prefix ~offsets (flambda : Flambda.program) =
  let r = run ~offsets flambda in
  if to_file then
    Profile.record_call "output_wasm" (fun () ->
      output_file ~output_prefix ~module_:r.module_  );
  r
