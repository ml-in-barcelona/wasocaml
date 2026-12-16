val emit :
     to_file:bool
  -> output_prefix:string
  -> offsets:Wasm_closure_offsets.t
  -> Flambda.program
  -> Wat.t

val output_wat : Format.formatter -> Wat.printable_expr -> unit
