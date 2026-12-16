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

let remove_unreachable output =
  let graph, oc = Filename.open_temp_file "camlwasm" ".json" in
  Misc.try_finally
    ~always:(fun () -> Misc.remove_file graph)
    (fun () ->
        output_string oc {|[{"name":"host","root":true,"reaches":[]}]|};
        close_out oc;
        run "wasm-metadce" ~stdout:Filename.null
          (features @ [ "-g"; "-f"; graph; output; "-o"; output ]))

let optimize options output =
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

let string_of_size size =
  let buffer = Buffer.create 5 in
  let rec loop size =
    if size < 0x80 then Buffer.add_uint8 buffer size
    else begin
      Buffer.add_uint8 buffer (size land 0x7F lor 0x80);
      loop (size lsr 7)
    end
  in
  loop size;
  Buffer.contents buffer

type section =
  { id : int
  ; contents : string
  }

let read_size s pos =
  let rec loop pos shift size =
    let byte = Char.code s.[pos] in
    let size = size lor ((byte land 0x7F) lsl shift) in
    if byte < 0x80 then (size, pos + 1) else loop (pos + 1) (shift + 7) size
  in
  loop pos 0 0

let rewrite_sections filename f =
  let wasm = In_channel.with_open_bin filename In_channel.input_all in
  let header_size = 8 in
  let rec sections pos =
    if pos >= String.length wasm then []
    else
      let size, start = read_size wasm (pos + 1) in
      { id = Char.code wasm.[pos]; contents = String.sub wasm start size }
      :: sections (start + size)
  in
  let sections = f (sections header_size) in
  Out_channel.with_open_bin filename (fun oc ->
    output_substring oc wasm 0 header_size;
    List.iter
      (fun { id; contents } ->
        output_byte oc id;
        output_string oc (string_of_size (String.length contents));
        output_string oc contents)
      sections;
    flush oc )

let strip_names filename =
  rewrite_sections filename
    (List.filter (fun { id; contents } ->
       not (id = 0 && String.starts_with ~prefix:"\004name" contents)))

(* JavaScript can only suspend a function that it calls, so the start function
   becomes the export "main". *)
let export_start filename =
  let export_id = 7 and start_id = 8 in
  rewrite_sections filename (fun sections ->
    let exports, sections =
      List.partition (fun { id; _ } -> id = export_id) sections
    in
    let count, exports =
      match exports with
      | [] -> (0, "")
      | { contents; _ } :: _ ->
        let count, start = read_size contents 0 in
        (count, String.sub contents start (String.length contents - start))
    in
    List.map
      (fun { id; contents } ->
        if id = start_id then
          { id = export_id
          ; contents =
              string_of_size (count + 1) ^ exports ^ "\004main\000" ^ contents
          }
        else { id; contents })
      sections )

type imports =
  { unresolved : string list
  ; can_suspend : bool
  }

let read_imports filename =
  let ic = open_in_bin filename in
  let rec loop imports =
    match input_line ic with
    | exception End_of_file -> imports
    | line when String.starts_with ~prefix:" (import " line ->
      Scanf.sscanf line " (import %S %S" (fun module_ name ->
        if module_ = "js_runtime" then
          loop
            { imports with can_suspend = imports.can_suspend || name = "switch" }
        else
          loop
            { imports with
              unresolved = (module_ ^ "." ^ name) :: imports.unresolved
            } )
    | _ -> loop imports
  in
  Misc.try_finally
    ~always:(fun () -> close_in ic)
    (fun () -> loop { unresolved = []; can_suspend = false })

let wasm_output output = if Wstate.only then output else output ^ ".wasm"

let wat_output output =
  let output =
    if Wstate.only then Option.value ~default:output (Filename.chop_suffix_opt ~suffix:".wasm" output) else output
  in
  output ^ ".wat"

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
        remove_unreachable wasm;
        (match wasm_opt_options () with
        | [] -> ()
        | options -> optimize options wasm);
        let disassemble () = run "wasm-dis" (features @ [ wasm; "-o"; wat ]) in
        disassemble ();
        let { unresolved; can_suspend } = read_imports wat in
        if unresolved <> [] then
          raise (Error (Unresolved_imports (List.rev unresolved)));
        if can_suspend then begin
          export_start wasm;
          disassemble ()
        end;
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
