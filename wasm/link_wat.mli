type wasm_compilation_unit = string

type error =
  | Missing_wasm of wasm_compilation_unit
  | Missing_runtime of string
  | Command_failed of string * int
  | Unresolved_imports of string list

exception Error of error

val link : (wasm_compilation_unit * Wat.t option) list -> output:string -> unit

val remove_outputs : string -> unit
