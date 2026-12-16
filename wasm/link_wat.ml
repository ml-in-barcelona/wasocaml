type wasm_compilation_unit = string

type error =
  | Missing_wasm of wasm_compilation_unit
  | Missing_runtime of string
  | Command_failed of string * int
  | Unresolved_imports of string list

exception Error of error

type tmp_file =
  { name : string
  ; filename : string
  }

let out_file (name, (wat : Wat.t)) =
  let filename, oc = Filename.open_temp_file ("caml" ^ name) ".wat" in
  Misc.try_finally
    ~always:(fun () -> close_out oc)
    ~exceptionally:(fun () -> Misc.remove_file filename)
    (fun () -> output_string oc wat.module_);
  { name; filename }

let features =
  [ "--enable-multivalue"
  ; "--enable-gc"
  ; "--enable-reference-types"
  ; "--enable-tail-call"
  ; "--enable-nontrapping-float-to-int"
  ; "--enable-bulk-memory"
  ] @ match Wstate.exception_repr with
    | Native_exceptions -> [ "--enable-exception-handling" ]
    | Multi_return ->  []

let runtime = [  "runtime"; "imports" ]
  @ match Wstate.exception_repr with
    | Native_exceptions -> [ "exn_tag" ]
    | Multi_return ->  []

let runtime_files () =
  List.map
    (fun name ->
        let filename =
          Filename.concat Config.standard_library (name ^ ".wat")
        in
        if not (Sys.file_exists filename) then
          raise (Error (Missing_runtime filename));
        { name; filename } )
    runtime

let run ?stdout tool args =
  let code =
    try Ccomp.command (Filename.quote_command ?stdout tool args)
    with Sys_error _ -> 127
  in
  if code <> 0 then raise (Error (Command_failed (tool, code)))

let keep_loops_separate = [ "--no-inline=" ^ Wident.Func_id.loop_prefix ^ "*" ]

let optimize options output =
  let graph, oc = Filename.open_temp_file "camlwasm" ".json" in
  Misc.try_finally
    ~always:(fun () -> Misc.remove_file graph)
    (fun () ->
        output_string oc {|[{"name":"host","root":true,"reaches":[]}]|};
        close_out oc;
        run "wasm-metadce" ~stdout:Filename.null
          (features @ [ "-g"; "-f"; graph; output; "-o"; output ]));
  run "wasm-opt"
    (features @ keep_loops_separate @ options @ [ "-g"; output; "-o"; output ])

let merge files output =
  run "wasm-merge"
    ( features
      @ [ "-g" ]
      @ List.concat_map (fun { name; filename } -> [ filename; name ]) files
      @ [ "-o"; output ] )

let wasm_opt_options () =
  match Sys.getenv_opt "WASM_OPT" with
  | None -> [ "-O2" ]
  | Some "0" -> []
  | Some options ->
    List.filter (fun s -> s <> "") (String.split_on_char ' ' options)

let strip_names filename =
  let wasm = In_channel.with_open_bin filename In_channel.input_all in
  let rec read_size pos shift size =
    let byte = Char.code wasm.[pos] in
    let size = size lor ((byte land 0x7F) lsl shift) in
    if byte < 0x80 then (size, pos + 1) else read_size (pos + 1) (shift + 7) size
  in
  let names = "\004name" in
  let is_names start =
    start + String.length names <= String.length wasm
    && String.equal (String.sub wasm start (String.length names)) names
  in
  let header_size = 8 in
  Out_channel.with_open_bin filename (fun oc ->
    output_substring oc wasm 0 header_size;
    let rec copy_sections pos =
      if pos < String.length wasm then begin
        let size, start = read_size (pos + 1) 0 0 in
        let next = start + size in
        let custom = wasm.[pos] = '\000' in
        if not (custom && is_names start) then
          output_substring oc wasm pos (next - pos);
        copy_sections next
      end
    in
    copy_sections header_size;
    flush oc )

let check_imports filename =
  let ic = open_in_bin filename in
  let rec loop unresolved =
    match input_line ic with
    | exception End_of_file -> List.rev unresolved
    | line when String.starts_with ~prefix:" (import " line ->
      Scanf.sscanf line " (import %S %S" (fun module_ name ->
        if module_ = "js_runtime" then loop unresolved
        else loop ((module_ ^ "." ^ name) :: unresolved) )
    | _ -> loop unresolved
  in
  match Misc.try_finally ~always:(fun () -> close_in ic) (fun () -> loop []) with
  | [] -> ()
  | unresolved -> raise (Error (Unresolved_imports unresolved))

let wat_output output = output ^ ".wat"

let wasm_output output = output ^ ".wasm"

let remove_outputs output =
  Misc.remove_file (wat_output output);
  Misc.remove_file (wasm_output output)

let link (modules : (wasm_compilation_unit * Wat.t option) list) ~output =
  let tmp_files = ref [] in
  Misc.try_finally
    ~always:(fun () ->
      if not !Clflags.keep_startup_file then
        List.iter (fun { filename; _ } -> Misc.remove_file filename) !tmp_files )
    (fun () ->
        let runtime_files = runtime_files () in
        List.iter
          (function
            | name, None -> raise (Error (Missing_wasm name))
            | name, Some wat -> tmp_files := out_file (name, wat) :: !tmp_files)
          modules;
        let files = runtime_files @ List.rev !tmp_files in
        let wasm = wasm_output output in
        let wat = wat_output output in
        merge files wasm;
        (match wasm_opt_options () with
        | [] -> ()
        | options -> optimize options wasm);
        run "wasm-dis" (features @ [ wasm; "-o"; wat ]);
        check_imports wat;
        strip_names wasm )

let report_error ppf = function
  | Missing_wasm name ->
    Format_doc.fprintf ppf
      "The module %s has no Wasm code: it was built with -pack or WASM=0.@ Set \
       WASM=0 to link native code only." name
  | Missing_runtime filename ->
    Format_doc.fprintf ppf "Cannot find the Wasm runtime file %a"
      Location.Doc.quoted_filename filename
  | Command_failed (tool, 127) ->
    Format_doc.fprintf ppf "Cannot run %s: is Binaryen installed and in the PATH?"
      tool
  | Command_failed ((("wasm-opt" | "wasm-dis") as tool), code) ->
    Format_doc.fprintf ppf
      "Error during Wasm linking: %s failed (exit code %d).@ Set WASM_OPT=0 \
       to link without wasm-opt." tool code
  | Command_failed (tool, code) ->
    Format_doc.fprintf ppf "Error during Wasm linking: %s failed (exit code %d)"
      tool code
  | Unresolved_imports names ->
    Format_doc.fprintf ppf
      "@[<v>The Wasm runtime has no definition of these functions:@,%a@,Set \
       WASM=0 to link native code only.@]"
      (Format_doc.pp_print_list Format_doc.pp_print_string)
      names

let () =
  Location.register_error_of_exn (function
    | Error err -> Some (Location.error_of_printer_file report_error err)
    | _ -> None )
