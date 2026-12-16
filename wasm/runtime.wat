(module
  (type $Float (sub final (struct (field (mut f64)))))
  (type $String (sub final (array (mut i8))))
  (type $FloatArray (sub final (array (mut f64))))
  (type $Gen_block (sub (array (mut (ref eq)))))
  (type $Array (sub final $Gen_block (array (mut (ref eq)))))
  (rec
    (type $Func_1 (func (param (ref eq) (ref $Env)) (result i32 (ref eq))))
    (type $Env (sub (struct (field (mut i8)) (field (mut (ref $Func_1)))))))

  (rec
    (type $Fiber
      (sub final
        (struct
          (field $cell externref)
          (field $retc (mut (ref eq)))
          (field $exnc (mut (ref eq)))
          (field $effc (mut (ref eq)))
          (field $parent (mut (ref null $Fiber)))))))

  (import "js_runtime" "has_jspi" (func $has_jspi (result i32)))
  (import "js_runtime" "new_cell" (func $new_cell (result externref)))
  (import "js_runtime" "wake" (func $wake (param externref)))
  (import "js_runtime" "switch" (func $switch (param externref externref)))
  (import "js_runtime" "spawn"
    (func $spawn (param externref funcref anyref anyref anyref)))
  (import "imports" "caml_named_value"
    (func $caml_named_value (param (ref $String)) (result (ref eq))))
  (import "imports" "string_of_int"
    (func $string_of_int (param i32) (result (ref $String))))
  (import "imports" "prerr_string"
    (func $prerr_string (param (ref $String))))
  (import "imports" "caml_sys_exit"
    (func $caml_sys_exit (param (ref eq)) (result (ref eq))))

  ;; ==========
  ;; Exceptions
  ;; ==========

  (global $exn_pending (export "caml_exn_pending") (mut i32) (i32.const 0))
  (global $exn_value (export "caml_exn_value") (mut (ref eq)) (ref.i31 (i32.const 0)))

  (global $Out_of_memory (export "caml_exn_Out_of_memory") (ref eq)
    (array.new_fixed $Gen_block 3
      (ref.i31 (i32.const 248)) (ref.i31 (i32.const 0)) (ref.i31 (i32.const -1))))
  (global $Sys_error (export "caml_exn_Sys_error") (ref eq)
    (array.new_fixed $Gen_block 3
      (ref.i31 (i32.const 248)) (ref.i31 (i32.const 0)) (ref.i31 (i32.const -2))))
  (global $Failure (export "caml_exn_Failure") (ref eq)
    (array.new_fixed $Gen_block 3
      (ref.i31 (i32.const 248)) (ref.i31 (i32.const 0)) (ref.i31 (i32.const -3))))
  (global $Invalid_argument (export "caml_exn_Invalid_argument") (ref eq)
    (array.new_fixed $Gen_block 3
      (ref.i31 (i32.const 248)) (ref.i31 (i32.const 0)) (ref.i31 (i32.const -4))))
  (global $End_of_file (export "caml_exn_End_of_file") (ref eq)
    (array.new_fixed $Gen_block 3
      (ref.i31 (i32.const 248)) (ref.i31 (i32.const 0)) (ref.i31 (i32.const -5))))
  (global $Division_by_zero (export "caml_exn_Division_by_zero") (ref eq)
    (array.new_fixed $Gen_block 3
      (ref.i31 (i32.const 248)) (ref.i31 (i32.const 0)) (ref.i31 (i32.const -6))))
  (global $Not_found (export "caml_exn_Not_found") (ref eq)
    (array.new_fixed $Gen_block 3
      (ref.i31 (i32.const 248)) (ref.i31 (i32.const 0)) (ref.i31 (i32.const -7))))
  (global $Match_failure (export "caml_exn_Match_failure") (ref eq)
    (array.new_fixed $Gen_block 3
      (ref.i31 (i32.const 248)) (ref.i31 (i32.const 0)) (ref.i31 (i32.const -8))))
  (global $Stack_overflow (export "caml_exn_Stack_overflow") (ref eq)
    (array.new_fixed $Gen_block 3
      (ref.i31 (i32.const 248)) (ref.i31 (i32.const 0)) (ref.i31 (i32.const -9))))
  (global $Sys_blocked_io (export "caml_exn_Sys_blocked_io") (ref eq)
    (array.new_fixed $Gen_block 3
      (ref.i31 (i32.const 248)) (ref.i31 (i32.const 0)) (ref.i31 (i32.const -10))))
  (global $Assert_failure (export "caml_exn_Assert_failure") (ref eq)
    (array.new_fixed $Gen_block 3
      (ref.i31 (i32.const 248)) (ref.i31 (i32.const 0)) (ref.i31 (i32.const -11))))
  (global $Undefined_recursive_module
    (export "caml_exn_Undefined_recursive_module") (ref eq)
    (array.new_fixed $Gen_block 3
      (ref.i31 (i32.const 248)) (ref.i31 (i32.const 0)) (ref.i31 (i32.const -12))))

  (data $Out_of_memory "Out_of_memory")
  (data $Sys_error "Sys_error")
  (data $Failure "Failure")
  (data $Invalid_argument "Invalid_argument")
  (data $End_of_file "End_of_file")
  (data $Division_by_zero "Division_by_zero")
  (data $Not_found "Not_found")
  (data $Match_failure "Match_failure")
  (data $Stack_overflow "Stack_overflow")
  (data $Sys_blocked_io "Sys_blocked_io")
  (data $Assert_failure "Assert_failure")
  (data $Undefined_recursive_module "Undefined_recursive_module")

  (func $name_exception (param $exn (ref eq)) (param $name (ref $String))
    (array.set $Gen_block (ref.cast (ref $Gen_block) (local.get $exn))
      (i32.const 1) (local.get $name)))

  (func $name_exceptions
    (call $name_exception (global.get $Out_of_memory)
      (array.new_data $String $Out_of_memory (i32.const 0) (i32.const 13)))
    (call $name_exception (global.get $Sys_error)
      (array.new_data $String $Sys_error (i32.const 0) (i32.const 9)))
    (call $name_exception (global.get $Failure)
      (array.new_data $String $Failure (i32.const 0) (i32.const 7)))
    (call $name_exception (global.get $Invalid_argument)
      (array.new_data $String $Invalid_argument (i32.const 0) (i32.const 16)))
    (call $name_exception (global.get $End_of_file)
      (array.new_data $String $End_of_file (i32.const 0) (i32.const 11)))
    (call $name_exception (global.get $Division_by_zero)
      (array.new_data $String $Division_by_zero (i32.const 0) (i32.const 16)))
    (call $name_exception (global.get $Not_found)
      (array.new_data $String $Not_found (i32.const 0) (i32.const 9)))
    (call $name_exception (global.get $Match_failure)
      (array.new_data $String $Match_failure (i32.const 0) (i32.const 13)))
    (call $name_exception (global.get $Stack_overflow)
      (array.new_data $String $Stack_overflow (i32.const 0) (i32.const 14)))
    (call $name_exception (global.get $Sys_blocked_io)
      (array.new_data $String $Sys_blocked_io (i32.const 0) (i32.const 14)))
    (call $name_exception (global.get $Assert_failure)
      (array.new_data $String $Assert_failure (i32.const 0) (i32.const 14)))
    (call $name_exception (global.get $Undefined_recursive_module)
      (array.new_data $String $Undefined_recursive_module
        (i32.const 0) (i32.const 26))))

  (start $name_exceptions)

  (func $caml_raise (export "caml_raise") (param $exn (ref eq)) (result (ref eq))
    (global.set $exn_value (local.get $exn))
    (global.set $exn_pending (i32.const 1))
    (ref.i31 (i32.const 0)))

  (func $raise_with_arg (param $exn (ref eq)) (param $arg (ref eq)) (result (ref eq))
    (return_call $caml_raise
      (array.new_fixed $Gen_block 3
        (ref.i31 (i32.const 0)) (local.get $exn) (local.get $arg))))

  (func $caml_failwith (export "caml_failwith") (param $msg (ref eq)) (result (ref eq))
    (return_call $raise_with_arg (global.get $Failure) (local.get $msg)))

  (func $caml_invalid_argument (export "caml_invalid_argument")
    (param $msg (ref eq)) (result (ref eq))
    (return_call $raise_with_arg (global.get $Invalid_argument) (local.get $msg)))

  (func (export "caml_raise_sys_error") (param $msg (ref eq)) (result (ref eq))
    (return_call $raise_with_arg (global.get $Sys_error) (local.get $msg)))

  (func (export "caml_raise_not_found") (result (ref eq))
    (return_call $caml_raise (global.get $Not_found)))

  (func (export "caml_raise_end_of_file") (result (ref eq))
    (return_call $caml_raise (global.get $End_of_file)))

  (data $index_out_of_bounds "index out of bounds")

  (func $caml_array_bound_error (export "caml_array_bound_error") (result (ref eq))
    (return_call $caml_invalid_argument
      (array.new_data $String $index_out_of_bounds (i32.const 0) (i32.const 19))))

  (func $concat (param $a (ref $String)) (param $b (ref $String))
    (result (ref $String))
    (local $r (ref $String))
    (local.set $r
      (array.new_default $String
        (i32.add (array.len (local.get $a)) (array.len (local.get $b)))))
    (array.copy $String $String
      (local.get $r) (i32.const 0)
      (local.get $a) (i32.const 0) (array.len (local.get $a)))
    (array.copy $String $String
      (local.get $r) (array.len (local.get $a))
      (local.get $b) (i32.const 0) (array.len (local.get $b)))
    (local.get $r))

  (func $char (param $c i32) (result (ref $String))
    (array.new_fixed $String 1 (local.get $c)))

  (func $is_special_exception (param $exn (ref eq)) (result i32)
    (i32.or
      (ref.eq (local.get $exn) (global.get $Match_failure))
      (i32.or
        (ref.eq (local.get $exn) (global.get $Assert_failure))
        (ref.eq (local.get $exn) (global.get $Undefined_recursive_module)))))

  (func $exception_name (param $exn (ref $Gen_block)) (result (ref $String))
    (ref.cast (ref $String)
      (array.get $Gen_block (local.get $exn) (i32.const 1))))

  (func $format_exception_arg (param $v (ref eq)) (result (ref $String))
    (if (ref.test (ref i31) (local.get $v))
      (then
        (return_call $string_of_int
          (i31.get_s (ref.cast (ref i31) (local.get $v))))))
    (if (ref.test (ref $String) (local.get $v))
      (then
        (return
          (call $concat
            (call $concat (call $char (i32.const 34))
              (ref.cast (ref $String) (local.get $v)))
            (call $char (i32.const 34))))))
    (call $char (i32.const 95)))

  (data $comma ", ")

  (func $format_exception (param $v (ref eq)) (result (ref $String))
    (local $exn (ref $Gen_block)) (local $args (ref $Gen_block))
    (local $first (ref eq)) (local $s (ref $String))
    (local $i i32) (local $start i32)
    (local.set $exn (ref.cast (ref $Gen_block) (local.get $v)))
    (if
      (ref.eq (array.get $Gen_block (local.get $exn) (i32.const 0))
        (ref.i31 (i32.const 248)))
      (then (return_call $exception_name (local.get $exn))))
    (local.set $s
      (call $concat
        (call $exception_name
          (ref.cast (ref $Gen_block)
            (array.get $Gen_block (local.get $exn) (i32.const 1))))
        (call $char (i32.const 40))))
    (local.set $args (local.get $exn))
    (local.set $start (i32.const 2))
    (if
      (i32.and
        (i32.eq (array.len (local.get $exn)) (i32.const 3))
        (call $is_special_exception
          (array.get $Gen_block (local.get $exn) (i32.const 1))))
      (then
        (local.set $first (array.get $Gen_block (local.get $exn) (i32.const 2)))
        (if (ref.test (ref $Gen_block) (local.get $first))
          (then
            (local.set $args (ref.cast (ref $Gen_block) (local.get $first)))
            (local.set $start (i32.const 1))))))
    (local.set $i (local.get $start))
    (loop $next
      (if (i32.lt_s (local.get $i) (array.len (local.get $args)))
        (then
          (if (i32.gt_s (local.get $i) (local.get $start))
            (then
              (local.set $s
                (call $concat (local.get $s)
                  (array.new_data $String $comma (i32.const 0) (i32.const 2))))))
          (local.set $s
            (call $concat (local.get $s)
              (call $format_exception_arg
                (array.get $Gen_block (local.get $args) (local.get $i)))))
          (local.set $i (i32.add (local.get $i) (i32.const 1)))
          (br $next))))
    (call $concat (local.get $s) (call $char (i32.const 41))))

  (func $callback (export "callback") (param $f (ref eq)) (param $arg (ref eq)) (result i32 (ref eq))
    (local $env (ref $Env))
    (local.set $env (ref.cast (ref $Env) (local.get $f)))
    (return_call_ref $Func_1 (local.get $arg) (local.get $env)
      (struct.get $Env 1 (local.get $env))))

  (data $handle_uncaught_exception "Printexc.handle_uncaught_exception")
  (data $do_at_exit "Pervasives.do_at_exit")
  (data $fatal_error "Fatal error: exception ")

  (func (export "caml_fatal_uncaught_exception") (param $exn (ref eq))
    (result (ref eq))
    (local $f (ref eq)) (local $msg (ref $String)) (local $raised i32)
    (local.set $f
      (call $caml_named_value
        (array.new_data $String $handle_uncaught_exception
          (i32.const 0) (i32.const 34))))
    (if (ref.test (ref $Env) (local.get $f))
      (then
        (local.set $raised
          (local.set $f (call $callback (local.get $f) (local.get $exn))))
        (drop (drop (call $callback (local.get $f) (ref.i31 (i32.const 0))))))
      (else
        (local.set $msg (call $format_exception (local.get $exn)))
        (local.set $f
          (call $caml_named_value
            (array.new_data $String $do_at_exit (i32.const 0) (i32.const 21))))
        (if (ref.test (ref $Env) (local.get $f))
          (then
            (drop (drop (call $callback (local.get $f) (ref.i31 (i32.const 0)))))))
        (call $prerr_string
          (call $concat
            (call $concat
              (array.new_data $String $fatal_error (i32.const 0) (i32.const 23))
              (local.get $msg))
            (call $char (i32.const 10))))))
    (return_call $caml_sys_exit (ref.i31 (i32.const 2))))

  ;; =======
  ;; Effects
  ;; =======

  ;; A fiber runs on its own stack, made by JavaScript promise integration.
  ;; Only one fiber runs at a time. It hands over with $switch: it wakes
  ;; another fiber, then sleeps until somebody wakes it. The globals below
  ;; say why the fiber was woken.

  (global $fiber (mut (ref null $Fiber)) (ref.null $Fiber))

  ;; 0: $from returned $a       1: $from raised $a
  ;; 2: $from performed $a, with continuation $b and last fiber $c
  ;; 3: apply $b to $a          4: raise $a
  (global $event (mut i32) (i32.const 0))
  (global $from (mut (ref null $Fiber)) (ref.null $Fiber))
  (global $a (mut (ref eq)) (ref.i31 (i32.const 0)))
  (global $b (mut (ref eq)) (ref.i31 (i32.const 0)))
  (global $c (mut (ref eq)) (ref.i31 (i32.const 0)))

  (elem declare func $run_fiber)

  (data $no_jspi "effects need JavaScript promise integration (Node 25 or later)")
  (data $unhandled "Effect.Unhandled")
  (data $already_resumed "Effect.Continuation_already_resumed")

  (func $current (result (ref $Fiber))
    (if (ref.is_null (global.get $fiber))
      (then
        (global.set $fiber
          (struct.new $Fiber (call $new_cell)
            (ref.i31 (i32.const 0)) (ref.i31 (i32.const 0))
            (ref.i31 (i32.const 0)) (ref.null $Fiber)))))
    (ref.as_non_null (global.get $fiber)))

  ;; The Effect module registers these. It may not be linked.
  (func $effect_exception (param $name (ref $String)) (result (ref eq))
    (local $exn (ref eq))
    (local.set $exn (call $caml_named_value (local.get $name)))
    (if (ref.test (ref i31) (local.get $exn))
      (then
        (call $prerr_string
          (call $concat
            (call $concat
              (array.new_data $String $fatal_error (i32.const 0) (i32.const 23))
              (local.get $name))
            (call $char (i32.const 10))))
        (drop (call $caml_sys_exit (ref.i31 (i32.const 2))))))
    (local.get $exn))

  (func $unhandled (param $eff (ref eq)) (result (ref eq))
    (array.new_fixed $Gen_block 3 (ref.i31 (i32.const 0))
      (call $effect_exception
        (array.new_data $String $unhandled (i32.const 0) (i32.const 16)))
      (local.get $eff)))

  ;; Called by the fiber that was just woken
  (func $handle_event (result i32 (ref eq))
    (local $a (ref eq)) (local $b (ref eq)) (local $c (ref eq))
    (local $from (ref $Fiber)) (local $raised i32)
    (local.set $a (global.get $a))
    (local.set $b (global.get $b))
    (local.set $c (global.get $c))
    (global.set $a (ref.i31 (i32.const 0)))
    (global.set $b (ref.i31 (i32.const 0)))
    (global.set $c (ref.i31 (i32.const 0)))
    (if (i32.eq (global.get $event) (i32.const 3))
      (then (return_call $callback (local.get $b) (local.get $a))))
    (if (i32.eq (global.get $event) (i32.const 4))
      (then (return (i32.const 1) (local.get $a))))
    (local.set $from (ref.as_non_null (global.get $from)))
    (global.set $from (ref.null $Fiber))
    (if (i32.eqz (global.get $event))
      (then
        (return_call $callback (struct.get $Fiber $retc (local.get $from))
          (local.get $a))))
    (if (i32.eq (global.get $event) (i32.const 1))
      (then
        (return_call $callback (struct.get $Fiber $exnc (local.get $from))
          (local.get $a))))
    (local.set $raised
      (local.set $a
        (call $callback (struct.get $Fiber $effc (local.get $from))
          (local.get $a))))
    (if (local.get $raised) (then (return (i32.const 1) (local.get $a))))
    (local.set $raised
      (local.set $a (call $callback (local.get $a) (local.get $b))))
    (if (local.get $raised) (then (return (i32.const 1) (local.get $a))))
    (return_call $callback (local.get $a) (local.get $c)))

  (func $switch_to (param $target (ref $Fiber)) (param $self (ref $Fiber))
    (result i32 (ref eq))
    (global.set $fiber (local.get $target))
    (call $switch (struct.get $Fiber $cell (local.get $target))
      (struct.get $Fiber $cell (local.get $self)))
    (return_call $handle_event))

  ;; The first function of a fiber, called by JavaScript
  (func $run_fiber (param $fiber anyref) (param $f anyref) (param $arg anyref)
    (local $self (ref $Fiber)) (local $parent (ref $Fiber))
    (local $v (ref eq)) (local $raised i32)
    (local.set $self (ref.cast (ref $Fiber) (local.get $fiber)))
    (local.set $raised
      (local.set $v
        (call $callback (ref.cast (ref eq) (local.get $f))
          (ref.cast (ref eq) (local.get $arg)))))
    (local.set $parent
      (ref.as_non_null (struct.get $Fiber $parent (local.get $self))))
    (global.set $event (local.get $raised))
    (global.set $from (local.get $self))
    (global.set $a (local.get $v))
    (global.set $fiber (local.get $parent))
    (call $wake (struct.get $Fiber $cell (local.get $parent))))

  (func (export "runstack") (param $stack (ref eq)) (param $f (ref eq))
    (param $arg (ref eq)) (result i32 (ref eq))
    (local $self (ref $Fiber)) (local $new (ref $Fiber))
    (local.set $self (call $current))
    (local.set $new (ref.cast (ref $Fiber) (local.get $stack)))
    (struct.set $Fiber $parent (local.get $new) (local.get $self))
    (global.set $fiber (local.get $new))
    (call $spawn (struct.get $Fiber $cell (local.get $self))
      (ref.func $run_fiber) (local.get $new) (local.get $f) (local.get $arg))
    (return_call $handle_event))

  (func $do_perform (param $eff (ref eq)) (param $k (ref $Gen_block))
    (result i32 (ref eq))
    (local $self (ref $Fiber)) (local $parent (ref null $Fiber))
    (local $performer (ref $Fiber))
    (local.set $self (call $current))
    (array.set $Gen_block (local.get $k) (i32.const 2) (local.get $self))
    (local.set $parent (struct.get $Fiber $parent (local.get $self)))
    (if (ref.is_null (local.get $parent))
      (then
        (local.set $performer
          (ref.cast (ref $Fiber)
            (array.get $Gen_block (local.get $k) (i32.const 1))))
        (if (ref.eq (local.get $performer) (local.get $self))
          (then
            (return (i32.const 1) (call $unhandled (local.get $eff)))))
        (global.set $event (i32.const 4))
        (global.set $a (call $unhandled (local.get $eff)))
        (return_call $switch_to (local.get $performer) (local.get $self))))
    (struct.set $Fiber $parent (local.get $self) (ref.null $Fiber))
    (global.set $event (i32.const 2))
    (global.set $from (local.get $self))
    (global.set $a (local.get $eff))
    (global.set $b (local.get $k))
    (global.set $c (local.get $self))
    (return_call $switch_to (ref.as_non_null (local.get $parent))
      (local.get $self)))

  (func (export "perform") (param $eff (ref eq)) (result i32 (ref eq))
    (local $self (ref $Fiber))
    (local.set $self (call $current))
    (return_call $do_perform (local.get $eff)
      (array.new_fixed $Gen_block 3 (ref.i31 (i32.const 245))
        (local.get $self) (local.get $self))))

  (func (export "reperform") (param $eff (ref eq)) (param $k (ref eq))
    (param $last (ref eq)) (result i32 (ref eq))
    (struct.set $Fiber $parent (ref.cast (ref $Fiber) (local.get $last))
      (call $current))
    (return_call $do_perform (local.get $eff)
      (ref.cast (ref $Gen_block) (local.get $k))))

  (func (export "resume") (param $stack (ref eq)) (param $f (ref eq))
    (param $arg (ref eq)) (param $last (ref eq)) (result i32 (ref eq))
    (local $self (ref $Fiber))
    (if (ref.test (ref i31) (local.get $stack))
      (then
        (return (i32.const 1)
          (call $effect_exception
            (array.new_data $String $already_resumed
              (i32.const 0) (i32.const 35))))))
    (local.set $self (call $current))
    (struct.set $Fiber $parent (ref.cast (ref $Fiber) (local.get $last))
      (local.get $self))
    (global.set $event (i32.const 3))
    (global.set $a (local.get $arg))
    (global.set $b (local.get $f))
    (return_call $switch_to (ref.cast (ref $Fiber) (local.get $stack))
      (local.get $self)))

  (func (export "alloc_stack") (param $retc (ref eq))
    (param $exnc (ref eq)) (param $effc (ref eq)) (result (ref eq))
    (if (i32.eqz (call $has_jspi))
      (then
        (return_call $caml_failwith
          (array.new_data $String $no_jspi (i32.const 0) (i32.const 62)))))
    (struct.new $Fiber (call $new_cell) (local.get $retc) (local.get $exnc)
      (local.get $effc) (ref.null $Fiber)))

  ;; ====================
  ;; Domain-local storage
  ;; ====================

  (global $dls (mut (ref eq)) (ref.i31 (i32.const 0)))

  (func (export "dls_get") (param (ref eq)) (result (ref eq))
    (global.get $dls))

  (func (export "dls_set") (param $state (ref eq))
    (global.set $dls (local.get $state)))

  ;; ===========
  ;; Comparisons
  ;; ===========

  (func (export "compare_ints") (param $a (ref eq)) (param $b (ref eq)) (result (ref eq))
    (local $a' i32) (local $b' i32)
    (local.set $a' (i31.get_s (ref.cast (ref i31) (local.get $a))))
    (local.set $b' (i31.get_s (ref.cast (ref i31) (local.get $b))))
    (ref.i31
      (i32.sub
        (i32.gt_s (local.get $a') (local.get $b'))
        (i32.lt_s (local.get $a') (local.get $b')))))

  (func (export "compare_floats") (param $a (ref eq)) (param $b (ref eq)) (result (ref eq))
    (local $a' f64) (local $b' f64)
    (local.set $a' (struct.get $Float 0 (ref.cast (ref $Float) (local.get $a))))
    (local.set $b' (struct.get $Float 0 (ref.cast (ref $Float) (local.get $b))))
    (ref.i31
      (i32.add
        (i32.sub
          (f64.gt (local.get $a') (local.get $b'))
          (f64.lt (local.get $a') (local.get $b')))
        (i32.sub
          (f64.eq (local.get $a') (local.get $a'))
          (f64.eq (local.get $b') (local.get $b'))))))

  ;; ======
  ;; Arrays
  ;; ======

  (func $int (param $v (ref eq)) (result i32)
    (i31.get_s (ref.cast (ref i31) (local.get $v))))

  (func (export "array_length") (param $arr (ref eq)) (result (ref eq))
    (if (ref.test (ref $Array) (local.get $arr))
      (then
        (return (ref.i31 (array.len (ref.cast (ref $Array) (local.get $arr)))))))
    (if (ref.test (ref $FloatArray) (local.get $arr))
      (then
        (return
          (ref.i31 (array.len (ref.cast (ref $FloatArray) (local.get $arr)))))))
    (ref.i31
      (i32.sub
        (array.len (ref.cast (ref $Gen_block) (local.get $arr)))
        (i32.const 1))))

  (func (export "array_get_safe")
    (param $arr (ref eq)) (param $field (ref eq)) (result (ref eq))
    (local $i i32) (local $a (ref $Array)) (local $f (ref $FloatArray))
    (local $b (ref $Gen_block))
    (local.set $i (call $int (local.get $field)))
    (if (ref.test (ref $Array) (local.get $arr))
      (then
        (local.set $a (ref.cast (ref $Array) (local.get $arr)))
        (if (i32.ge_u (local.get $i) (array.len (local.get $a)))
          (then (return_call $caml_array_bound_error)))
        (return (array.get $Array (local.get $a) (local.get $i)))))
    (if (ref.test (ref $FloatArray) (local.get $arr))
      (then
        (local.set $f (ref.cast (ref $FloatArray) (local.get $arr)))
        (if (i32.ge_u (local.get $i) (array.len (local.get $f)))
          (then (return_call $caml_array_bound_error)))
        (return
          (struct.new $Float
            (array.get $FloatArray (local.get $f) (local.get $i))))))
    (local.set $b (ref.cast (ref $Gen_block) (local.get $arr)))
    (if
      (i32.ge_u (local.get $i)
        (i32.sub (array.len (local.get $b)) (i32.const 1)))
      (then (return_call $caml_array_bound_error)))
    (array.get $Gen_block (local.get $b)
      (i32.add (local.get $i) (i32.const 1))))

  (func (export "array_get_unsafe")
    (param $arr (ref eq)) (param $field (ref eq)) (result (ref eq))
    (local $i i32)
    (local.set $i (call $int (local.get $field)))
    (if (ref.test (ref $Array) (local.get $arr))
      (then
        (return
          (array.get $Array (ref.cast (ref $Array) (local.get $arr))
            (local.get $i)))))
    (if (ref.test (ref $FloatArray) (local.get $arr))
      (then
        (return
          (struct.new $Float
            (array.get $FloatArray (ref.cast (ref $FloatArray) (local.get $arr))
              (local.get $i))))))
    (array.get $Gen_block (ref.cast (ref $Gen_block) (local.get $arr))
      (i32.add (local.get $i) (i32.const 1))))

  (func (export "array_set_safe")
    (param $arr (ref eq)) (param $field (ref eq)) (param $value (ref eq))
    (result (ref eq))
    (local $i i32) (local $a (ref $Array)) (local $f (ref $FloatArray))
    (local $b (ref $Gen_block))
    (local.set $i (call $int (local.get $field)))
    (if (ref.test (ref $Array) (local.get $arr))
      (then
        (local.set $a (ref.cast (ref $Array) (local.get $arr)))
        (if (i32.ge_u (local.get $i) (array.len (local.get $a)))
          (then (return_call $caml_array_bound_error)))
        (array.set $Array (local.get $a) (local.get $i) (local.get $value))
        (return (ref.i31 (i32.const 0)))))
    (if (ref.test (ref $FloatArray) (local.get $arr))
      (then
        (local.set $f (ref.cast (ref $FloatArray) (local.get $arr)))
        (if (i32.ge_u (local.get $i) (array.len (local.get $f)))
          (then (return_call $caml_array_bound_error)))
        (array.set $FloatArray (local.get $f) (local.get $i)
          (struct.get $Float 0 (ref.cast (ref $Float) (local.get $value))))
        (return (ref.i31 (i32.const 0)))))
    (local.set $b (ref.cast (ref $Gen_block) (local.get $arr)))
    (if
      (i32.ge_u (local.get $i)
        (i32.sub (array.len (local.get $b)) (i32.const 1)))
      (then (return_call $caml_array_bound_error)))
    (array.set $Gen_block (local.get $b)
      (i32.add (local.get $i) (i32.const 1)) (local.get $value))
    (ref.i31 (i32.const 0)))

  (func (export "array_set_unsafe")
    (param $arr (ref eq)) (param $field (ref eq)) (param $value (ref eq))
    (result (ref eq))
    (local $i i32)
    (local.set $i (call $int (local.get $field)))
    (if (ref.test (ref $Array) (local.get $arr))
      (then
        (array.set $Array (ref.cast (ref $Array) (local.get $arr))
          (local.get $i) (local.get $value))
        (return (ref.i31 (i32.const 0)))))
    (if (ref.test (ref $FloatArray) (local.get $arr))
      (then
        (array.set $FloatArray (ref.cast (ref $FloatArray) (local.get $arr))
          (local.get $i)
          (struct.get $Float 0 (ref.cast (ref $Float) (local.get $value))))
        (return (ref.i31 (i32.const 0)))))
    (array.set $Gen_block (ref.cast (ref $Gen_block) (local.get $arr))
      (i32.add (local.get $i) (i32.const 1)) (local.get $value))
    (ref.i31 (i32.const 0)))

  (func (export "duparray") (param $src (ref eq)) (result (ref eq))
    (local $f (ref $FloatArray)) (local $b (ref $Gen_block))
    (local $fr (ref $FloatArray)) (local $r (ref $Array))
    (local $tag_size i32) (local $len i32)
    (if (ref.test (ref $FloatArray) (local.get $src))
      (then
        (local.set $f (ref.cast (ref $FloatArray) (local.get $src)))
        (local.set $fr
          (array.new_default $FloatArray (array.len (local.get $f))))
        (array.copy $FloatArray $FloatArray
          (local.get $fr) (i32.const 0)
          (local.get $f) (i32.const 0) (array.len (local.get $f)))
        (return (local.get $fr))))
    (local.set $b (ref.cast (ref $Gen_block) (local.get $src)))
    (local.set $tag_size
      (i32.eqz (ref.test (ref $Array) (local.get $b))))
    (local.set $len
      (i32.sub (array.len (local.get $b)) (local.get $tag_size)))
    (local.set $r
      (array.new $Array (ref.i31 (i32.const 0)) (local.get $len)))
    (array.copy $Array $Gen_block
      (local.get $r) (i32.const 0)
      (local.get $b) (local.get $tag_size) (local.get $len))
    (local.get $r))

  ;; ============
  ;; String/Bytes
  ;; ============

  (func (export "bytes_set") (param $arr (ref eq)) (param $field (ref eq))
    (param $value (ref eq)) (result (ref eq))
    (local $i i32) (local $s (ref $String))
    (local.set $i (call $int (local.get $field)))
    (local.set $s (ref.cast (ref $String) (local.get $arr)))
    (if (i32.ge_u (local.get $i) (array.len (local.get $s)))
      (then (return_call $caml_array_bound_error)))
    (array.set $String (local.get $s) (local.get $i)
      (call $int (local.get $value)))
    (ref.i31 (i32.const 0)))

  (func (export "string_get") (param $arr (ref eq)) (param $field (ref eq))
    (result (ref eq))
    (local $i i32) (local $s (ref $String))
    (local.set $i (call $int (local.get $field)))
    (local.set $s (ref.cast (ref $String) (local.get $arr)))
    (if (i32.ge_u (local.get $i) (array.len (local.get $s)))
      (then (return_call $caml_array_bound_error)))
    (ref.i31 (array.get_u $String (local.get $s) (local.get $i))))

  (func $string_eq (param $a (ref $String)) (param $b (ref $String)) (result i32)
    (local $len i32) (local $pos i32)
    (local.set $len (array.len (local.get $a)))
    (if (i32.ne (local.get $len) (array.len (local.get $b)))
      (then (return (i32.const 0))))
    (loop $next_char
      (if (i32.eq (local.get $len) (local.get $pos))
        (then (return (i32.const 1))))
      (if
        (i32.ne (array.get_u $String (local.get $a) (local.get $pos))
          (array.get_u $String (local.get $b) (local.get $pos)))
        (then (return (i32.const 0))))
      (local.set $pos (i32.add (i32.const 1) (local.get $pos)))
      (br $next_char))
    (unreachable))

  (func (export "string_eq") (param $a (ref eq)) (param $b (ref eq)) (result (ref eq))
    (ref.i31
      (call $string_eq (ref.cast (ref $String) (local.get $a))
        (ref.cast (ref $String) (local.get $b)))))

  (func (export "string_neq") (param $a (ref eq)) (param $b (ref eq)) (result (ref eq))
    (ref.i31
      (i32.eqz
        (call $string_eq (ref.cast (ref $String) (local.get $a))
          (ref.cast (ref $String) (local.get $b))))))

  ;; ==========
  ;; Undefineds
  ;; ==========

  (data $unimplemented " is not implemented in Wasm\n")

  (func (export "unimplemented_1") (param $name (ref eq)) (result (ref eq))
    (call $prerr_string (ref.cast (ref $String) (local.get $name)))
    (call $prerr_string
      (array.new_data $String $unimplemented (i32.const 0) (i32.const 28)))
    (unreachable))
)
