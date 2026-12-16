open Wident
module Type = Wtype
module Expr = Wexpr

type shape =
  | No_value
  | Boxed of Type.Var.t
  | Unknown

let join a b =
  match (a, b) with
  | No_value, shape | shape, No_value -> shape
  | Boxed a, Boxed b when a = b -> Boxed a
  | _ -> Unknown

let ref_eq = Type.Rvar Eq

type constants = (string, Type.Var.t * Expr.t) Hashtbl.t

type t =
  { constants : constants
  ; shapes : (Local.var, shape) Hashtbl.t
  ; params : (Block_id.t, Local.var option list) Hashtbl.t
  ; used_boxed : (Local.var, unit) Hashtbl.t
  ; used_raw : (Local.var, unit) Hashtbl.t
  ; mutable changed : bool
  }

let var_shape t var =
  Option.value ~default:Unknown (Hashtbl.find_opt t.shapes var)

let define t var shape =
  match Hashtbl.find_opt t.shapes var with
  | None ->
    Hashtbl.replace t.shapes var shape;
    t.changed <- true
  | Some previous ->
    let shape = join previous shape in
    if shape <> previous then begin
      Hashtbl.replace t.shapes var shape;
      t.changed <- true
    end

let cont_params t cont =
  Option.value ~default:[] (Hashtbl.find_opt t.params cont)

let define_params t cont shape =
  List.iter (Option.iter (fun var -> define t var shape)) (cont_params t cont)

let add_cont t cont params =
  Hashtbl.replace t.params cont
    (List.map (fun (var, typ) -> if typ = ref_eq then var else None) params)

let rec visit t (e : Expr.t) : shape =
  match e with
  | Var (V var) -> var_shape t var
  | Var (Param _) | I32 _ | I64 _ | F64 _ | Ref_func _ -> Unknown
  | Global_get g -> (
      match Hashtbl.find_opt t.constants (Global.name g) with
      | Some (typ, _) -> Boxed typ
      | None -> Unknown )
  | Let { var; typ; defining_expr; body } ->
    let shape = visit t defining_expr in
    if typ = ref_eq then define t var shape;
    visit t body
  | Let2 { defining_expr; body; _ } ->
    ignore (visit t defining_expr);
    visit t body
  | If_then_else { cond; if_expr; else_expr } ->
    ignore (visit t cond);
    let shape = visit t if_expr in
    join shape (visit t else_expr)
  | I_relop (_, _, (a, b)) | F_relop (_, _, (a, b)) | Binop (_, (a, b)) ->
    ignore (visit t a);
    ignore (visit t b);
    Unknown
  | Unop (op, arg) ->
    ignore (visit t arg);
    (match op with I31_new -> Boxed I31 | _ -> Unknown)
  | Struct_new (((Float | Int32 | Int64 | Nativeint) as typ), [ arg ]) ->
    ignore (visit t arg);
    Boxed typ
  | Struct_new (_, args)
  | Array_new_fixed { fields = args; _ }
  | Call { args; _ } ->
    visit_all t args
  | Call_ref { args; func; _ } -> visit_all t (args @ [ func ])
  | Array_new { init = arg; _ } | Ref_cast { r = arg; _ } -> visit_all t [ arg ]
  | Seq (effects, last) ->
    List.iter (visit_no_value t) effects;
    visit t last
  | Let_cont { cont; params; handler; body } ->
    add_cont t cont params;
    let shape = visit t body in
    define_params t cont No_value;
    join shape (visit t handler)
  | Br_if { cond; if_true; if_else } ->
    define_params t if_true Unknown;
    ignore (visit t cond);
    visit t if_else
  | Br_on_cast_fail { r; if_fail; _ } ->
    define_params t if_fail Unknown;
    visit_all t [ r ]
  | Br_table { cond; _ } ->
    ignore (visit t cond);
    No_value
  | Try { body; param = var, _; handler; _ } ->
    define t var Unknown;
    visit_all t [ body; handler ]
  | NR nr ->
    visit_no_return t nr;
    No_value
  | Unit nv ->
    visit_no_value t nv;
    Boxed I31

and visit_all t l =
  List.iter (fun e -> ignore (visit t e)) l;
  Unknown

and visit_no_value t (nv : Expr.no_value_expression) =
  match nv with
  | NV -> ()
  | NV_seq effects -> List.iter (visit_no_value t) effects
  | NV_drop e | Global_set (_, e) | NV_br_if { cond = e; _ } ->
    ignore (visit t e)
  | NV_binop (_, (a, b)) | Array_copy { dst = a; src = b; _ } ->
    ignore (visit_all t [ a; b ])
  | Assign { being_assigned; new_value } ->
    let shape = visit t new_value in
    let bound_here = Hashtbl.mem t.shapes being_assigned in
    define t being_assigned
      (match shape with Boxed I31 when bound_here -> shape | _ -> Unknown)
  | Array_set { array; field; value; _ } ->
    ignore (visit_all t [ array; field; value ])
  | Loop { body; _ } -> visit_no_value t body
  | NV_if_then_else { cond; if_expr; else_expr } ->
    ignore (visit t cond);
    visit_no_value t if_expr;
    visit_no_value t else_expr
  | NV_call { args; _ } -> ignore (visit_all t args)
  | Call_multi { args; assign; _ } ->
    List.iter (fun var -> define t var Unknown) assign;
    ignore (visit_all t args)

and visit_no_return t (nr : Expr.no_return) =
  match nr with
  | NR_seq (effects, last) ->
    List.iter (visit_no_value t) effects;
    visit_no_return t last
  | NR_let_cont { params; handler; body; _ } ->
    List.iter
      (fun (var, _) -> Option.iter (fun var -> define t var Unknown) var)
      params;
    visit_no_return t body;
    visit_no_return t handler
  | NR_if_then_else { cond; if_expr; else_expr } ->
    ignore (visit t cond);
    visit_no_return t if_expr;
    visit_no_return t else_expr
  | NR_br_table { cond; _ } -> ignore (visit t cond)
  | NR_br { cont; args } -> (
      match cont_params t cont with
      | [] -> ignore (visit_all t args)
      | params ->
        List.iter2
          (fun param arg ->
              let shape = visit t arg in
              Option.iter (fun var -> define t var shape) param )
          params args )
  | NR_return args -> ignore (visit_all t args)
  | Throw e -> ignore (visit t e)
  | Unreachable -> ()

let min_int31 = -0x4000_0000l

let max_int31 = 0x3FFF_FFFFl

let rec fits_int31 (e : Expr.t) =
  match e with
  | I32 n -> min_int31 <= n && n <= max_int31
  | I_relop _ | F_relop _
  | Binop ((Ref_eq | Array_get_packed _), _)
  | Unop ((Ref_test _ | Array_len _ | I31_get_s | Struct_get_packed _), _)
  | Var (V (Raw { boxed = I31; _ })) ->
    true
  | Binop (I_binop (And, S32), (a, b)) ->
    (fits_int31 a && fits_int31 b) || is_mask a || is_mask b
  | Binop (I_binop ((Or | Xor), S32), (a, b)) -> fits_int31 a && fits_int31 b
  | Binop (I_binop (Rem S, S32), (a, _)) -> fits_int31 a
  | Binop
      (I_binop (Shr S, S32), (Binop (I_binop (Shl, S32), (_, I32 1l)), I32 1l))
    ->
    true
  | Binop (I_binop (Shr S, S32), (a, _)) -> fits_int31 a
  | Let { body; _ } | Let2 { body; _ } | Seq (_, body) -> fits_int31 body
  | If_then_else { if_expr; else_expr; _ } ->
    fits_int31 if_expr && fits_int31 else_expr
  | _ -> false

and is_mask (e : Expr.t) =
  match e with I32 n -> 0l <= n && n <= max_int31 | _ -> false

let rec drop_wraps (e : Expr.t) : Expr.t =
  match e with
  | Binop
      (I_binop (Shr S, S32), (Binop (I_binop (Shl, S32), (e, I32 1l)), I32 1l))
    ->
    drop_wraps e
  | Binop
      ((I_binop ((Add | Sub | Mul | And | Or | Xor), S32) as op), (a, b)) ->
    Binop (op, (drop_wraps a, drop_wraps b))
  | Binop ((I_binop (Shl, S32) as op), (a, b)) -> Binop (op, (drop_wraps a, b))
  | _ -> e

let wrap_int31 (e : Expr.t) : Expr.t =
  if fits_int31 e then e
  else
    Binop
      (Expr.i32_shr_s, (Binop (Expr.i32_shl, (drop_wraps e, I32 1l)), I32 1l))

let box (typ : Type.Var.t) e : Expr.t =
  match typ with
  | I31 -> Unop (I31_new, drop_wraps e)
  | _ -> Struct_new (typ, [ e ])

let unbox (typ : Type.Var.t) e : Expr.t =
  match typ with
  | I31 -> Unop (I31_get_s, Unop (Ref_cast_i31, e))
  | _ -> Unop (Struct_get { typ; field = 0 }, Ref_cast { typ; r = e })

let raw_var var (boxed : Type.Var.t) : Local.var = Raw { var; boxed }

let rec shape t (e : Expr.t) : shape =
  match e with
  | Let { body; _ } | Let2 { body; _ } | Seq (_, body) -> shape t body
  | If_then_else { if_expr = a; else_expr = b; _ }
  | Let_cont { body = a; handler = b; _ } ->
    join (shape t a) (shape t b)
  | Br_if { if_else; _ } -> shape t if_else
  | NR _ | Br_table _ -> No_value
  | Unit _ | Unop (I31_new, _) -> Boxed I31
  | Struct_new (((Float | Int32 | Int64 | Nativeint) as typ), [ _ ]) -> Boxed typ
  | Var (V var) -> var_shape t var
  | Global_get g -> (
      match Hashtbl.find_opt t.constants (Global.name g) with
      | Some (typ, _) -> Boxed typ
      | None -> Unknown )
  | _ -> Unknown

let is_boxed_int t e = match shape t e with Boxed I31 -> true | _ -> false

type binding =
  | Keep
  | Keep_and_unbox of Type.Var.t
  | Raw_only of Type.Var.t

let rec expr t (e : Expr.t) : Expr.t =
  match e with
  | Var (V var) -> (
      match var_shape t var with
      | Boxed I31 -> box I31 (Var (V (raw_var var I31)))
      | Boxed _ ->
        Hashtbl.replace t.used_boxed var ();
        e
      | No_value | Unknown -> e )
  | Var (Param _) | I32 _ | I64 _ | F64 _ | Ref_func _ | Global_get _ -> e
  | Unop (I31_get_s, Unop (Ref_cast_i31, arg)) when is_boxed_int t arg ->
    raw t Type.Var.I31 arg
  | Unop (Struct_get { typ; field = 0 }, Ref_cast { typ = cast; r })
    when typ = cast && shape t r = Boxed typ ->
    raw t typ r
  | Unop (I31_new, arg) -> box I31 (expr t arg)
  | Unop (op, arg) -> Unop (op, expr t arg)
  | Binop (Ref_eq, (a, b)) when is_boxed_int t a && is_boxed_int t b ->
    let a = raw t Type.Var.I31 a in
    I_relop (S32, Eq, (a, raw t Type.Var.I31 b))
  | Binop (op, args) -> Binop (op, pair t args)
  | I_relop (size, op, args) -> I_relop (size, op, pair t args)
  | F_relop (size, op, args) -> F_relop (size, op, pair t args)
  | Struct_new (typ, args) -> Struct_new (typ, List.map (expr t) args)
  | Array_new_fixed { typ; fields } ->
    Array_new_fixed { typ; fields = List.map (expr t) fields }
  | Array_new { typ; init; len } -> Array_new { typ; init = expr t init; len }
  | Call_ref { typ; args; func; tail } ->
    Call_ref { typ; args = List.map (expr t) args; func = expr t func; tail }
  | Call { typ; args; func; tail } ->
    Call { typ; args = List.map (expr t) args; func; tail }
  | Ref_cast { typ; r } -> Ref_cast { typ; r = expr t r }
  | Br_if { cond; if_true; if_else } ->
    Br_if { cond = expr t cond; if_true; if_else = expr t if_else }
  | Br_on_cast_fail { typ; r; if_fail } ->
    Br_on_cast_fail { typ; r = expr t r; if_fail }
  | Br_table { cond; cases; default } ->
    Br_table { cond = expr t cond; cases; default }
  | Try { body; param; result_typ; handler } ->
    Try { body = expr t body; param; result_typ; handler = expr t handler }
  | Unit nv -> Unit (no_value t nv)
  | Let _ | Let2 _ | If_then_else _ | Seq _ | Let_cont _ | NR _ ->
    tails t (expr t) e

and raw t (typ : Type.Var.t) (e : Expr.t) : Expr.t =
  match e with
  | Var (V var) when var_shape t var = Boxed typ ->
    Hashtbl.replace t.used_raw var ();
    Var (V (raw_var var typ))
  | Unop (I31_new, arg) when typ = Type.Var.I31 -> wrap_int31 (expr t arg)
  | Struct_new (t', [ arg ]) when t' = typ -> expr t arg
  | Global_get g when Hashtbl.mem t.constants (Global.name g) ->
    snd (Hashtbl.find t.constants (Global.name g))
  | Unit nv when typ = Type.Var.I31 -> Seq ([ no_value t nv ], I32 0l)
  | Let _ | Let2 _ | If_then_else _ | Seq _ | Let_cont _ | NR _ ->
    tails t (raw t typ) e
  | Br_if { cond; if_true; if_else } ->
    Br_if { cond = expr t cond; if_true; if_else = raw t typ if_else }
  | Br_table _ -> expr t e
  | _ -> unbox typ (expr t e)

and tails t tail (e : Expr.t) : Expr.t =
  match e with
  | Let { var; typ; defining_expr; body } -> (
      let body = tail body in
      match if typ = ref_eq then binding t var else Keep with
      | Raw_only boxed ->
        let unboxed = raw t boxed defining_expr in
        let defining_expr =
          if Hashtbl.mem t.used_raw var then unboxed else drop_wraps unboxed
        in
        let var = raw_var var boxed in
        Let { var; typ = Type.unboxed boxed; defining_expr; body }
      | Keep_and_unbox boxed ->
        let defining_expr = expr t defining_expr in
        Let { var; typ; defining_expr; body = bind_raw var boxed body }
      | Keep -> Let { var; typ; defining_expr = expr t defining_expr; body } )
  | Let2 { var1; typ1; var2; typ2; defining_expr; body } ->
    let defining_expr = expr t defining_expr in
    Let2 { var1; typ1; var2; typ2; defining_expr; body = tail body }
  | If_then_else { cond; if_expr; else_expr } ->
    If_then_else
      { cond = expr t cond; if_expr = tail if_expr; else_expr = tail else_expr }
  | Seq (effects, last) -> Seq (List.map (no_value t) effects, tail last)
  | Let_cont { cont; params; handler; body } ->
    let handler = tail handler in
    let conv_param (var, typ) (params, handler) =
      match var with
      | Some var when typ = ref_eq -> (
          match binding t var with
          | Raw_only boxed ->
            ( (Some (raw_var var boxed), Type.unboxed boxed) :: params
            , handler )
          | Keep_and_unbox boxed ->
            Hashtbl.replace t.shapes var Unknown;
            ((Some var, typ) :: params, bind_raw var boxed handler)
          | Keep ->
            Hashtbl.replace t.shapes var Unknown;
            ((Some var, typ) :: params, handler) )
      | _ -> ((var, typ) :: params, handler)
    in
    let params, handler = List.fold_right conv_param params ([], handler) in
    Let_cont { cont; params; handler; body = tail body }
  | NR nr -> NR (no_return t nr)
  | _ -> tail e

and binding t var =
  match var_shape t var with
  | No_value | Unknown -> Keep
  | Boxed I31 -> Raw_only I31
  | Boxed boxed -> (
      match (Hashtbl.mem t.used_raw var, Hashtbl.mem t.used_boxed var) with
      | true, false -> Raw_only boxed
      | true, true -> Keep_and_unbox boxed
      | false, _ -> Keep )

and bind_raw var boxed body : Expr.t =
  Let
    { var = raw_var var boxed
    ; typ = Type.unboxed boxed
    ; defining_expr = unbox boxed (Var (V var))
    ; body
    }

and pair t (a, b) =
  let a = expr t a in
  (a, expr t b)

and no_value t (nv : Expr.no_value_expression) : Expr.no_value_expression =
  match nv with
  | NV -> NV
  | NV_seq effects -> NV_seq (List.map (no_value t) effects)
  | NV_drop e -> NV_drop (expr t e)
  | NV_binop (op, args) -> NV_binop (op, pair t args)
  | Assign { being_assigned; new_value } ->
    (match var_shape t being_assigned with
    | Boxed boxed ->
      Hashtbl.replace t.used_raw being_assigned ();
      Assign
        { being_assigned = raw_var being_assigned boxed
        ; new_value = raw t boxed new_value
        }
    | No_value | Unknown ->
      Assign { being_assigned; new_value = expr t new_value })
  | Array_set { typ; array; field; value } ->
    Array_set
      { typ; array = expr t array; field = expr t field; value = expr t value }
  | Array_copy { typ; dst; dst_offset; src; len } ->
    Array_copy { typ; dst = expr t dst; dst_offset; src = expr t src; len }
  | Global_set (g, e) -> Global_set (g, expr t e)
  | Loop { cont; body } -> Loop { cont; body = no_value t body }
  | NV_br_if { cond; if_true } -> NV_br_if { cond = expr t cond; if_true }
  | NV_if_then_else { cond; if_expr; else_expr } ->
    NV_if_then_else
      { cond = expr t cond
      ; if_expr = no_value t if_expr
      ; else_expr = no_value t else_expr
      }
  | NV_call { typ; args; func; tail } ->
    NV_call { typ; args = List.map (expr t) args; func; tail }
  | Call_multi { func; args; bind; assign } ->
    Call_multi { func; args = List.map (expr t) args; bind; assign }

and no_return t (nr : Expr.no_return) : Expr.no_return =
  match nr with
  | NR_seq (effects, last) ->
    NR_seq (List.map (no_value t) effects, no_return t last)
  | NR_let_cont { cont; params; handler; body } ->
    NR_let_cont
      { cont; params; handler = no_return t handler; body = no_return t body }
  | NR_if_then_else { cond; if_expr; else_expr } ->
    NR_if_then_else
      { cond = expr t cond
      ; if_expr = no_return t if_expr
      ; else_expr = no_return t else_expr
      }
  | NR_br_table { cond; cases; default } ->
    NR_br_table { cond = expr t cond; cases; default }
  | NR_br { cont; args } ->
    let args =
      match cont_params t cont with
      | [] -> List.map (expr t) args
      | params ->
        List.map2
          (fun param arg ->
              match Option.map (var_shape t) param with
              | Some (Boxed boxed) -> raw t boxed arg
              | _ -> expr t arg )
          params args
    in
    NR_br { cont; args }
  | NR_return args -> NR_return (List.map (expr t) args)
  | Throw e -> Throw (expr t e)
  | Unreachable -> Unreachable

let function_body constants (body : Expr.function_body) : Expr.function_body =
  let t =
    { constants
    ; shapes = Hashtbl.create 64
    ; params = Hashtbl.create 16
    ; used_boxed = Hashtbl.create 16
    ; used_raw = Hashtbl.create 16
    ; changed = true
    }
  in
  while t.changed do
    t.changed <- false;
    match body with
    | Value values -> ignore (visit_all t (List.map fst values))
    | No_value nv -> visit_no_value t nv
    | Return (nr, _) -> visit_no_return t nr
  done;
  match body with
  | Value values -> Value (List.map (fun (e, typ) -> (expr t e, typ)) values)
  | No_value nv -> No_value (no_value t nv)
  | Return (nr, types) -> Return (no_return t nr, types)

let constants (decls : Wmodule.Module.t) : constants =
  let constants = Hashtbl.create 16 in
  List.iter
    (fun (decl : Wmodule.Decl.t) ->
        match decl with
        | Const
            { name
            ; descr =
                Expr
                  { e =
                      Struct_new
                        ( ((Float | Int32 | Int64 | Nativeint) as typ)
                        , [ ((F64 _ | I32 _ | I64 _) as value) ] )
                  ; _
                  }
            ; _
            } ->
          Hashtbl.replace constants (Global.name name) (typ, value)
        | _ -> () )
    decls;
  constants

let module_ (decls : Wmodule.Module.t) : Wmodule.Module.t =
  let constants = constants decls in
  List.map
    (fun (decl : Wmodule.Decl.t) : Wmodule.Decl.t ->
        match decl with
        | Func { name; descr = Decl { params; body; type_decl } } ->
          let body = function_body constants body in
          Func { name; descr = Decl { params; body; type_decl } }
        | _ -> decl )
    decls
