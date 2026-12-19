open Js_of_ocaml_compiler
open Javascript

let () =
  let source = Parse_js.parse `Script (Parse_js.Lexer.of_file Sys.argv.(1)) in
  let body =
    match source with
    | [ Expression_statement (EArrow ((_, _, [ Return_statement
          (Some (EArrow ((_, _, body, _), _, _)), _), _ ], _), _, _)), _ ] -> body
    | _ -> failwith "unexpected wasm_of_ocaml launcher"
  in
  let imports = Array.to_list Sys.argv |> List.drop 2 in
  let used name = List.mem name imports in
  let instantiate =
    Parse_js.parse_expr
      (Parse_js.Lexer.of_string {|instantiateModule(loadCode(src + "/code.wasm"))|})
  in
  let declarations =
    List.filter_map
      (fun (stmt, loc) ->
        let keep name stmt = Some (name, (stmt, loc)) in
        match stmt with
        | Variable_statement (kind, [ DeclIdent ((S { name = Utf8 name; _ } as id),
              Some (EObj fields, p)) ]) when List.mem name [ "bindings"; "math"; "string_ops" ] ->
            let fields = List.filter (function
              | Property (PNI (Utf8 key), _) -> used (name ^ "." ^ key)
              | _ -> failwith ("unexpected property in " ^ name)) fields in
            keep name (Variable_statement (kind, [ DeclIdent (id, Some (EObj fields, p)) ]))
        | Variable_statement (kind, [ DeclIdent ((S { name = Utf8 "wasmModule"; _ } as id),
              Some (EUn (Await, _), p)) ]) ->
            keep "wasmModule" (Variable_statement (kind, [ DeclIdent (id, Some (EUn (Await, instantiate), p)) ]))
        | Function_declaration (S { name = Utf8 name; _ }, _)
        | Variable_statement (_, [ DeclIdent (S { name = Utf8 name; _ }, _) ]) ->
            keep name stmt
        | ForOf_statement _ -> keep "record_backtrace_flag" stmt
        | If_statement (EDot (_, _, Utf8 "files"), _, _) -> None
        | If_statement _ when not (used "caml_handle_uncaught_exception") -> None
        | Expression_statement (EBin (_, EVar (S { name = Utf8 "start_fiber"; _ }), _)) ->
            keep "start_fiber" stmt
        | _ -> keep "" stmt)
      body
  in
  let live = Hashtbl.create 32 in
  let rec visit name =
    if not (Hashtbl.mem live name) then (
      Hashtbl.add live name ();
      List.iter (fun (id, stmt) ->
        if id = name then (new Js_traverse.fast_freevar visit)#program [stmt]) declarations)
  in
  visit "";
  let program = List.filter_map (fun (name, stmt) ->
    if Hashtbl.mem live name then Some stmt else None) declarations in
  let pp = Pretty_print.to_out_channel stdout in
  Pretty_print.set_compact pp true;
  ignore (Js_output.program pp program)
