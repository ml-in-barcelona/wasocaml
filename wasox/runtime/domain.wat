;; Wasm_of_ocaml runtime support
;; http://www.ocsigen.org/js_of_ocaml/
;;
;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU Lesser General Public License as published by
;; the Free Software Foundation, with linking exception;
;; either version 2.1 of the License, or (at your option) any later version.
;;
;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU Lesser General Public License for more details.
;;
;; You should have received a copy of the GNU Lesser General Public License
;; along with this program; if not, write to the Free Software
;; Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA 02111-1307, USA.

(module
   (import "fail" "caml_failwith" (func $caml_failwith (param (ref eq))))

   (type $block (array (mut (ref eq))))
   (type $bytes (array (mut i8)))

   (@if $portable-int
   (@then
      (import "portableint" "portable_int_val"
         (func $portable_int_val (param (ref eq)) (result i64)))
      (import "portableint" "val_portable_int"
         (func $val_portable_int (param i64) (result (ref eq))))
      (import "portableint" "phys_eq"
         (func $phys_eq (param (ref eq)) (param (ref eq)) (result i32)))
   ))


   (func (export "caml_atomic_cas")
      (param $ref (ref eq)) (param $o (ref eq)) (param $n (ref eq))
      (result (ref eq))
      (local $b (ref $block))
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (if (result (ref eq))
         (@if $portable-int
         (@then
            (call $phys_eq (array.get $block (local.get $b) (i32.const 1))
               (local.get $o)))
         (@else
         (ref.eq (array.get $block (local.get $b) (i32.const 1))
                 (local.get $o))
         ))
         (then
            (array.set $block (local.get $b) (i32.const 1) (local.get $n))
            (ref.i31 (i32.const 1)))
         (else
            (ref.i31 (i32.const 0)))))

   (func (export "caml_atomic_cas_field")
      (param $ref (ref eq)) (param $i (ref eq)) (param $o (ref eq))
      (param $n (ref eq)) (result (ref eq))
      (local $b (ref $block))
      (local $j i32)
      (local.set $j
         ;; Compiler-generated atomic field index; always an [i31].
         ;; lint-ignore-start manual-portability-handling-unsafe
         (i32.add (i31.get_u (ref.cast (ref i31) (local.get $i))) (i32.const 1)))
         ;; lint-ignore-end manual-portability-handling-unsafe
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (if (result (ref eq))
         (@if $portable-int
         (@then
            (call $phys_eq (array.get $block (local.get $b) (local.get $j))
               (local.get $o)))
         (@else
         (ref.eq (array.get $block (local.get $b) (local.get $j))
                 (local.get $o))
         ))
         (then
            (array.set $block (local.get $b) (local.get $j) (local.get $n))
            (ref.i31 (i32.const 1)))
         (else
            (ref.i31 (i32.const 0)))))

   (func (export "caml_atomic_compare_exchange")
      (param $ref (ref eq)) (param $o (ref eq)) (param $n (ref eq))
      (result (ref eq))
      (local $b (ref $block))
      (local $old (ref eq))
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (local.set $old (array.get $block (local.get $b) (i32.const 1)))
      (if (result (ref eq))
         (@if $portable-int
         (@then (call $phys_eq (local.get $old) (local.get $o)))
         (@else
         (ref.eq (local.get $old) (local.get $o))
         ))
         (then
            (array.set $block (local.get $b) (i32.const 1) (local.get $n))
            (local.get $old))
         (else
            (local.get $old))))

   (func (export "caml_atomic_load") (param $b (ref eq)) (result (ref eq))
      (array.get $block (ref.cast (ref $block) (local.get $b)) (i32.const 1)))

   (func (export "caml_atomic_load_field")
      (param $b (ref eq)) (param $i (ref eq)) (result (ref eq))
      ;; Compiler-generated atomic field index; always an [i31].
      ;; lint-ignore-start manual-portability-handling-unsafe
      (array.get $block (ref.cast (ref $block) (local.get $b))
        (i32.add (i31.get_u (ref.cast (ref i31) (local.get $i))) (i32.const 1))))
      ;; lint-ignore-end manual-portability-handling-unsafe

   (func (export "caml_atomic_fetch_add")
      (param $ref (ref eq)) (param $i (ref eq)) (result (ref eq))
      (local $b (ref $block))
      (local $old (ref eq))
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (local.set $old (array.get $block (local.get $b) (i32.const 1)))
      (@if $portable-int
      (@then
         (array.set $block (local.get $b) (i32.const 1)
            (call $val_portable_int
               (i64.add (call $portable_int_val (local.get $old))
                  (call $portable_int_val (local.get $i)))))
      )
      (@else
      (array.set $block (local.get $b) (i32.const 1)
         (ref.i31 (i32.add (i31.get_s (ref.cast (ref i31) (local.get $old)))
                           (i31.get_s (ref.cast (ref i31) (local.get $i))))))
      ))
      (local.get $old))

   (func (export "caml_atomic_fetch_add_field")
      (param $ref (ref eq)) (param $i (ref eq)) (param $n (ref eq))
      (result (ref eq))
      (local $b (ref $block))
      (local $old (ref eq))
      (local $j i32)
      (local.set $j
         ;; Compiler-generated atomic field index; always an [i31].
         ;; lint-ignore-start manual-portability-handling-unsafe
         (i32.add (i31.get_u (ref.cast (ref i31) (local.get $i))) (i32.const 1)))
         ;; lint-ignore-end manual-portability-handling-unsafe
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (local.set $old (array.get $block (local.get $b) (local.get $j)))
      (@if $portable-int
      (@then
         (array.set $block (local.get $b) (local.get $j)
            (call $val_portable_int
               (i64.add (call $portable_int_val (local.get $old))
                  (call $portable_int_val (local.get $n)))))
      )
      (@else
      (array.set $block (local.get $b) (local.get $j)
         (ref.i31 (i32.add (i31.get_s (ref.cast (ref i31) (local.get $old)))
                           (i31.get_s (ref.cast (ref i31) (local.get $n))))))
      ))
      (local.get $old))

   (func (export "caml_atomic_add")
      (param $ref (ref eq)) (param $i (ref eq)) (result (ref eq))
      (local $b (ref $block))
      (local $old (ref eq))
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (local.set $old (array.get $block (local.get $b) (i32.const 1)))
      (@if $portable-int
      (@then
         (array.set $block (local.get $b) (i32.const 1)
            (call $val_portable_int
               (i64.add (call $portable_int_val (local.get $old))
                  (call $portable_int_val (local.get $i)))))
      )
      (@else
      (array.set $block (local.get $b) (i32.const 1)
         (ref.i31 (i32.add (i31.get_s (ref.cast (ref i31) (local.get $old)))
                           (i31.get_s (ref.cast (ref i31) (local.get $i))))))
      ))
      (ref.i31 (i32.const 0)))

   (func (export "caml_atomic_sub")
      (param $ref (ref eq)) (param $i (ref eq)) (result (ref eq))
      (local $b (ref $block))
      (local $old (ref eq))
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (local.set $old (array.get $block (local.get $b) (i32.const 1)))
      (@if $portable-int
      (@then
         (array.set $block (local.get $b) (i32.const 1)
            (call $val_portable_int
               (i64.sub (call $portable_int_val (local.get $old))
                  (call $portable_int_val (local.get $i)))))
      )
      (@else
      (array.set $block (local.get $b) (i32.const 1)
         (ref.i31 (i32.sub (i31.get_s (ref.cast (ref i31) (local.get $old)))
                           (i31.get_s (ref.cast (ref i31) (local.get $i))))))
      ))
      (ref.i31 (i32.const 0)))

   (func (export "caml_atomic_land")
      (param $ref (ref eq)) (param $i (ref eq)) (result (ref eq))
      (local $b (ref $block))
      (local $old (ref eq))
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (local.set $old (array.get $block (local.get $b) (i32.const 1)))
      (@if $portable-int
      (@then
         (array.set $block (local.get $b) (i32.const 1)
            (call $val_portable_int
               (i64.and (call $portable_int_val (local.get $old))
                  (call $portable_int_val (local.get $i)))))
      )
      (@else
      (array.set $block (local.get $b) (i32.const 1)
         (ref.i31 (i32.and (i31.get_s (ref.cast (ref i31) (local.get $old)))
                           (i31.get_s (ref.cast (ref i31) (local.get $i))))))
      ))
      (ref.i31 (i32.const 0)))

   (func (export "caml_atomic_lor")
      (param $ref (ref eq)) (param $i (ref eq)) (result (ref eq))
      (local $b (ref $block))
      (local $old (ref eq))
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (local.set $old (array.get $block (local.get $b) (i32.const 1)))
      (@if $portable-int
      (@then
         (array.set $block (local.get $b) (i32.const 1)
            (call $val_portable_int
               (i64.or (call $portable_int_val (local.get $old))
                  (call $portable_int_val (local.get $i)))))
      )
      (@else
      (array.set $block (local.get $b) (i32.const 1)
         (ref.i31 (i32.or (i31.get_s (ref.cast (ref i31) (local.get $old)))
                           (i31.get_s (ref.cast (ref i31) (local.get $i))))))
      ))
      (ref.i31 (i32.const 0)))

   (func (export "caml_atomic_lxor")
      (param $ref (ref eq)) (param $i (ref eq)) (result (ref eq))
      (local $b (ref $block))
      (local $old (ref eq))
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (local.set $old (array.get $block (local.get $b) (i32.const 1)))
      (@if $portable-int
      (@then
         (array.set $block (local.get $b) (i32.const 1)
            (call $val_portable_int
               (i64.xor (call $portable_int_val (local.get $old))
                  (call $portable_int_val (local.get $i)))))
      )
      (@else
      (array.set $block (local.get $b) (i32.const 1)
         (ref.i31 (i32.xor (i31.get_s (ref.cast (ref i31) (local.get $old)))
                           (i31.get_s (ref.cast (ref i31) (local.get $i))))))
      ))
      (ref.i31 (i32.const 0)))

   (func (export "caml_atomic_exchange")
      (param $ref (ref eq)) (param $v (ref eq)) (result (ref eq))
      (local $b (ref $block))
      (local $r (ref eq))
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (local.set $r (array.get $block (local.get $b) (i32.const 1)))
      (array.set $block (local.get $b) (i32.const 1) (local.get $v))
      (local.get $r))

   (func (export "caml_atomic_exchange_field")
      (param $ref (ref eq)) (param $i (ref eq)) (param $v (ref eq))
      (result (ref eq))
      (local $b (ref $block))
      (local $r (ref eq))
      (local $j i32)
      (local.set $j
         ;; Compiler-generated atomic field index; always an [i31].
         ;; lint-ignore-start manual-portability-handling-unsafe
         (i32.add (i31.get_u (ref.cast (ref i31) (local.get $i))) (i32.const 1)))
         ;; lint-ignore-end manual-portability-handling-unsafe
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (local.set $r (array.get $block (local.get $b) (local.get $j)))
      (array.set $block (local.get $b) (local.get $j) (local.get $v))
      (local.get $r))

   (func (export "caml_atomic_set")
      (param $ref (ref eq)) (param $v (ref eq)) (result (ref eq))
      (local $b (ref $block))
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (array.set $block (local.get $b) (i32.const 1) (local.get $v))
      (ref.i31 (i32.const 0)))

   (func (export "caml_atomic_make_contended")
      (param $v (ref eq)) (result (ref eq))
      (array.new_fixed $block 2 (ref.i31 (i32.const 0)) (local.get $v)))

   (global $caml_domain_dls (mut (ref eq))
      (array.new_fixed $block 1 (ref.i31 (i32.const 0))))

   (func (export "caml_domain_dls_set") (param $a (ref eq)) (result (ref eq))
      (global.set $caml_domain_dls (local.get $a))
      (ref.i31 (i32.const 0)))

   (func (export "caml_domain_dls_compare_and_set") (param $old (ref eq)) (param $new (ref eq)) (result (ref eq))
      (if (result (ref eq))
         (ref.eq (global.get $caml_domain_dls) (local.get $old))
         (then
            (global.set $caml_domain_dls (local.get $new))
            (ref.i31 (i32.const 1)))
         (else
            (ref.i31 (i32.const 0)))))

   (func (export "caml_domain_dls_get") (param (ref eq)) (result (ref eq))
      (global.get $caml_domain_dls))

   (global $caml_domain_tls (mut (ref eq))
      (array.new_fixed $block 1 (ref.i31 (i32.const 0))))

   (func (export "caml_domain_tls_set") (param $a (ref eq)) (result (ref eq))
      (global.set $caml_domain_tls (local.get $a))
      (ref.i31 (i32.const 0)))

   (func (export "caml_domain_tls_get") (param (ref eq)) (result (ref eq))
      (global.get $caml_domain_tls))

   (global $domain_unique_token (ref eq)
      (array.new_fixed $block 1 (ref.i31 (i32.const 0))))

   (func (export "caml_ml_domain_unique_token")
      (param (ref eq)) (result (ref eq))
      (global.get $domain_unique_token))

   (func (export "caml_ml_domain_set_name")
      (param (ref eq)) (result (ref eq))
      (ref.i31 (i32.const 0)))

   (func (export "caml_recommended_domain_count")
      (param (ref eq)) (result (ref eq))
      (ref.i31 (i32.const 1)))

   (func (export "caml_max_domain_count")
      (param (ref eq)) (result (ref eq))
      (ref.i31 (i32.const 1)))

   (global $caml_domain_id (export "caml_domain_id") (mut i32) (i32.const 0))
   (global $caml_domain_latest_id (export "caml_domain_latest_id") (mut i32)
      (i32.const 1))

   (@string $spawn_unsupported "Domain.spawn is not supported")

   (func (export "caml_domain_spawn")
      (param (ref eq)) (param (ref eq)) (result (ref eq))
      (call $caml_failwith (global.get $spawn_unsupported))
      (ref.i31 (i32.const 0)))


   ;; There are no systhreads, so each domain has a single thread.
   (func (export "caml_ml_domain_id") (export "caml_ml_domain_index")
      (export "caml_ml_thread_self_id")
      (param (ref eq)) (result (ref eq))
      (ref.i31 (global.get $caml_domain_id)))

   (func (export "caml_ml_domain_cpu_relax") (param (ref eq)) (result (ref eq))
      (ref.i31 (i32.const 0)))

   (func (export "caml_domain_count")
      (param (ref eq)) (result (ref eq))
      (ref.i31 (i32.const 1)))

   (@string $tick_not_implemented "[Domain.Tick] not implemented")

   (func (export "caml_domain_set_tick_interval_usec_bytecode")
      (param (ref eq)) (result (ref eq))
      (call $caml_failwith (global.get $tick_not_implemented))
      (ref.i31 (i32.const 0)))

   (func (export "caml_atomic_add_field")
      (param $ref (ref eq)) (param $field (ref eq)) (param $i (ref eq))
      (result (ref eq))
      (local $b (ref $block))
      (local $idx i32)
      (local $old (ref eq))
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (local.set $idx
         ;; Compiler-generated atomic field index; always an [i31].
         ;; lint-ignore-start manual-portability-handling-unsafe
         (i32.add (i31.get_s (ref.cast (ref i31) (local.get $field)))
            (i32.const 1)))
         ;; lint-ignore-end manual-portability-handling-unsafe
      (local.set $old (array.get $block (local.get $b) (local.get $idx)))
      (@if $portable-int
      (@then
         (array.set $block (local.get $b) (local.get $idx)
            (call $val_portable_int
               (i64.add (call $portable_int_val (local.get $old))
                  (call $portable_int_val (local.get $i)))))
      )
      (@else
      (array.set $block (local.get $b) (local.get $idx)
         (ref.i31 (i32.add (i31.get_s (ref.cast (ref i31) (local.get $old)))
                           (i31.get_s (ref.cast (ref i31) (local.get $i))))))
      ))
      (ref.i31 (i32.const 0)))

   (func (export "caml_atomic_sub_field")
      (param $ref (ref eq)) (param $field (ref eq)) (param $i (ref eq))
      (result (ref eq))
      (local $b (ref $block))
      (local $idx i32)
      (local $old (ref eq))
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (local.set $idx
         ;; Compiler-generated atomic field index; always an [i31].
         ;; lint-ignore-start manual-portability-handling-unsafe
         (i32.add (i31.get_s (ref.cast (ref i31) (local.get $field)))
            (i32.const 1)))
         ;; lint-ignore-end manual-portability-handling-unsafe
      (local.set $old (array.get $block (local.get $b) (local.get $idx)))
      (@if $portable-int
      (@then
         (array.set $block (local.get $b) (local.get $idx)
            (call $val_portable_int
               (i64.sub (call $portable_int_val (local.get $old))
                  (call $portable_int_val (local.get $i)))))
      )
      (@else
      (array.set $block (local.get $b) (local.get $idx)
         (ref.i31 (i32.sub (i31.get_s (ref.cast (ref i31) (local.get $old)))
                           (i31.get_s (ref.cast (ref i31) (local.get $i))))))
      ))
      (ref.i31 (i32.const 0)))

   (func (export "caml_atomic_land_field")
      (param $ref (ref eq)) (param $field (ref eq)) (param $i (ref eq))
      (result (ref eq))
      (local $b (ref $block))
      (local $idx i32)
      (local $old (ref eq))
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (local.set $idx
         ;; Compiler-generated atomic field index; always an [i31].
         ;; lint-ignore-start manual-portability-handling-unsafe
         (i32.add (i31.get_s (ref.cast (ref i31) (local.get $field)))
            (i32.const 1)))
         ;; lint-ignore-end manual-portability-handling-unsafe
      (local.set $old (array.get $block (local.get $b) (local.get $idx)))
      (@if $portable-int
      (@then
         (array.set $block (local.get $b) (local.get $idx)
            (call $val_portable_int
               (i64.and (call $portable_int_val (local.get $old))
                  (call $portable_int_val (local.get $i)))))
      )
      (@else
      (array.set $block (local.get $b) (local.get $idx)
         (ref.i31 (i32.and (i31.get_s (ref.cast (ref i31) (local.get $old)))
                           (i31.get_s (ref.cast (ref i31) (local.get $i))))))
      ))
      (ref.i31 (i32.const 0)))

   (func (export "caml_atomic_lor_field")
      (param $ref (ref eq)) (param $field (ref eq)) (param $i (ref eq))
      (result (ref eq))
      (local $b (ref $block))
      (local $idx i32)
      (local $old (ref eq))
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (local.set $idx
         ;; Compiler-generated atomic field index; always an [i31].
         ;; lint-ignore-start manual-portability-handling-unsafe
         (i32.add (i31.get_s (ref.cast (ref i31) (local.get $field)))
            (i32.const 1)))
         ;; lint-ignore-end manual-portability-handling-unsafe
      (local.set $old (array.get $block (local.get $b) (local.get $idx)))
      (@if $portable-int
      (@then
         (array.set $block (local.get $b) (local.get $idx)
            (call $val_portable_int
               (i64.or (call $portable_int_val (local.get $old))
                  (call $portable_int_val (local.get $i)))))
      )
      (@else
      (array.set $block (local.get $b) (local.get $idx)
         (ref.i31 (i32.or (i31.get_s (ref.cast (ref i31) (local.get $old)))
                          (i31.get_s (ref.cast (ref i31) (local.get $i))))))
      ))
      (ref.i31 (i32.const 0)))

   (func (export "caml_atomic_lxor_field")
      (param $ref (ref eq)) (param $field (ref eq)) (param $i (ref eq))
      (result (ref eq))
      (local $b (ref $block))
      (local $idx i32)
      (local $old (ref eq))
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (local.set $idx
         ;; Compiler-generated atomic field index; always an [i31].
         ;; lint-ignore-start manual-portability-handling-unsafe
         (i32.add (i31.get_s (ref.cast (ref i31) (local.get $field)))
            (i32.const 1)))
         ;; lint-ignore-end manual-portability-handling-unsafe
      (local.set $old (array.get $block (local.get $b) (local.get $idx)))
      (@if $portable-int
      (@then
         (array.set $block (local.get $b) (local.get $idx)
            (call $val_portable_int
               (i64.xor (call $portable_int_val (local.get $old))
                  (call $portable_int_val (local.get $i)))))
      )
      (@else
      (array.set $block (local.get $b) (local.get $idx)
         (ref.i31 (i32.xor (i31.get_s (ref.cast (ref i31) (local.get $old)))
                           (i31.get_s (ref.cast (ref i31) (local.get $i))))))
      ))
      (ref.i31 (i32.const 0)))

   (func (export "caml_atomic_compare_exchange_field")
      (param $ref (ref eq)) (param $field (ref eq)) (param $o (ref eq))
      (param $n (ref eq)) (result (ref eq))
      (local $b (ref $block))
      (local $idx i32)
      (local $old (ref eq))
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (local.set $idx
         ;; Compiler-generated atomic field index; always an [i31].
         ;; lint-ignore-start manual-portability-handling-unsafe
         (i32.add (i31.get_s (ref.cast (ref i31) (local.get $field)))
            (i32.const 1)))
         ;; lint-ignore-end manual-portability-handling-unsafe
      (local.set $old (array.get $block (local.get $b) (local.get $idx)))
      (@if $portable-int
      (@then
         (if (call $phys_eq (local.get $old) (local.get $o))
            (then
               (array.set $block (local.get $b) (local.get $idx)
                  (local.get $n)))))
      (@else
      (if (ref.eq (local.get $old) (local.get $o))
         (then
            (array.set $block (local.get $b) (local.get $idx) (local.get $n))))
      ))
      (local.get $old))

   (func (export "caml_atomic_set_field")
      (param $ref (ref eq)) (param $field (ref eq)) (param $v (ref eq))
      (result (ref eq))
      (local $b (ref $block))
      (local $idx i32)
      (local.set $b (ref.cast (ref $block) (local.get $ref)))
      (local.set $idx
         ;; Compiler-generated atomic field index; always an [i31].
         ;; lint-ignore-start manual-portability-handling-unsafe
         (i32.add (i31.get_s (ref.cast (ref i31) (local.get $field)))
            (i32.const 1)))
         ;; lint-ignore-end manual-portability-handling-unsafe
      (array.set $block (local.get $b) (local.get $idx) (local.get $v))
      (ref.i31 (i32.const 0)))
)
