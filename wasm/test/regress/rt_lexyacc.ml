module Parser = struct
type token =
  | INT of (int)
  | MINUS
  | TIMES
  | SEMI
  | EOF

let parse_error = Parsing.parse_error
let yytransl_const = [| 258; 259; 260; 0; 0 |]
let yytransl_block = [| 257; 0 |]
let yylhs = "\255\255\001\000\001\000\001\000\002\000\002\000\002\000\000\000"
let yylen = "\002\000\001\000\003\000\003\000\001\000\003\000\003\000\002\000"
let yydefred = "\000\000\000\000\000\000\000\000\004\000\001\000\007\000\000\000\
     \000\000\000\000\000\000\000\000\003\000\000\000\006\000\002\000"
let yydgoto = "\002\000\006\000\007\000"
let yysindex = "\007\000\001\000\000\000\254\254\000\000\000\000\000\000\002\255\
     \001\000\009\255\009\255\001\000\000\000\010\255\000\000\000\000"
let yyrindex = String.make 26 '\000' ^ "\005\255\000\000\000\000"
let yygindex = "\000\000\248\255\002\000"
let yytablesize = 258
let yytable = "\012\000\005\000\008\000\015\000\009\000\010\000\011\000\005\000\
     \001\000\005\000\004\000\013\000\014\000\010"
    ^ String.make 487 '\000'
    ^ "\003\000\004\000"
let yycheck = "\008\000\000\000\004\001\011\000\002\001\003\001\004\001\002\001\
     \001\000\004\001\001\001\009\000\010\000\003\001"
    ^ String.make 486 '\255'
    ^ "\000\001\001\001"
let yynames_const = "MINUS\000TIMES\000SEMI\000EOF\000"
let yynames_block = "INT\000"
let yyact = [|
  (fun _ -> failwith "parser")
; (fun _ -> Obj.repr ([] : int list))
; (fun env ->
    let _1 : int = Parsing.peek_val env 2 in
    let _3 : int list = Parsing.peek_val env 0 in
    Obj.repr (_1 :: _3))
; (fun env ->
    let _3 : int list = Parsing.peek_val env 0 in
    Obj.repr (-1 :: _3))
; (fun env ->
    let _1 : int = Parsing.peek_val env 0 in
    Obj.repr _1)
; (fun env ->
    let _1 : int = Parsing.peek_val env 2 in
    let _3 : int = Parsing.peek_val env 0 in
    Obj.repr (_1 - _3))
; (fun env ->
    let _1 : int = Parsing.peek_val env 2 in
    let _3 : int = Parsing.peek_val env 0 in
    Obj.repr (_1 * _3))
; (fun env -> raise (Parsing.YYexit (Parsing.peek_val env 0)))
|]
let yytables =
  { Parsing.actions=yyact;
    transl_const=yytransl_const;
    transl_block=yytransl_block;
    lhs=yylhs;
    len=yylen;
    defred=yydefred;
    dgoto=yydgoto;
    sindex=yysindex;
    rindex=yyrindex;
    gindex=yygindex;
    tablesize=yytablesize;
    table=yytable;
    check=yycheck;
    error_function=parse_error;
    names_const=yynames_const;
    names_block=yynames_block }
let main (lexfun : Lexing.lexbuf -> token) (lexbuf : Lexing.lexbuf) =
   (Parsing.yyparse yytables 1 lexfun lexbuf : int list)
end

module Lexer = struct
open Parser
let tables = {
  Lexing.lex_base =
   "\000\000\250\255\251\255\252\255\253\255\012\000\001\000";
  lex_backtrk =
   "\255\255\255\255\255\255\255\255\255\255\001\000\000\000";
  lex_default =
   "\255\255\000\000\000\000\000\000\000\000\255\255\255\255";
  lex_trans =
   String.make 64 '\000'
    ^ "\006\000\006"
    ^ String.make 17 '\000'
    ^ "\003\000\000\000\000\000\004\000\000\000\000\000\005\000\005\000\
     \005\000\005\000\005\000\005\000\005\000\005\000\005\000\005\000\
     \000\000\002\000\005\000\005\000\005\000\005\000\005\000\005\000\
     \005\000\005\000\005\000\005"
    ^ String.make 373 '\000'
    ^ "\001"
    ^ String.make 25 '\000';
  lex_check =
   String.make 64 '\255'
    ^ "\000\000\006\000"
    ^ String.make 16 '\255'
    ^ "\000\000\255\255\255\255\000\000\255\255\255\255"
    ^ String.make 20 '\000'
    ^ "\255\255\000\000\005\000\005\000\005\000\005\000\005\000\005\000\
     \005\000\005\000\005\000\005\000"
    ^ String.make 372 '\255'
    ^ "\000\000"
    ^ String.make 24 '\255';
  lex_base_code = "";
  lex_backtrk_code = "";
  lex_default_code = "";
  lex_trans_code = "";
  lex_check_code = "";
  lex_code = "";
}

let rec token lexbuf =
  match Lexing.engine tables 0 lexbuf with
  | 0 -> token lexbuf
  | 1 -> INT (int_of_string (Lexing.lexeme lexbuf))
  | 2 -> MINUS
  | 3 -> TIMES
  | 4 -> SEMI
  | _ -> EOF
end

let parse s =
  match Parser.main Lexer.token (Lexing.from_string s) with
  | items -> print_endline (String.concat "," (List.map string_of_int items))
  | exception Parsing.Parse_error -> print_endline "Parse_error"
  | exception Failure m -> Printf.printf "Failure %s\n" m

let () =
  List.iter parse
    [ ""; "7;"; "20-2*3-4; 5;"; "1 - ; 2;"; "1"; "1 ? 2;";
      String.concat "-" (List.init 2000 string_of_int) ^ ";" ]
