open Wmodule

module type Block = sig
  val make : tag:int -> Expr.t list -> Expr.t
  val make_const : tag:int -> Const.field list -> Const.t
  val get_tag : cast:bool -> Expr.t -> Expr.t
  val get_field : cast:bool -> Expr.t -> field:int -> Expr.t
  val set_field :
    cast:bool -> block:Expr.t -> Expr.t -> field:int -> Expr.no_value_expression
  val get_computed_field : Expr.t -> field:Expr.t -> Expr.t
  val set_computed_field :
    block:Expr.t -> Expr.t -> field:Expr.t -> Expr.no_value_expression
  val gen_block : Type.descr
  val type_decl : Type.Var.t -> int -> Decl.t list
end

module Block : Block

module Float_block : sig
  val make : Expr.t list -> Expr.t
  val get_field : Expr.t -> field:int -> Expr.t
  val set_field : block:Expr.t -> Expr.t -> field:int -> Expr.no_value_expression
end
