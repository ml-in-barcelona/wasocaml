These tests come from [Melange], commit `b9c533272`, folder `jscomp/test`.
They keep the licence of that project, LGPL 2.1 or later, except
`ocaml_proto_test.ml` (MIT) and `ocaml_re_test.ml`, whose licences are at the
top of each file.

Only the tests that are plain OCaml and check their own results are here.
`mt.ml` replaces Melange's test helper, which needs JavaScript, and
`array_test.ml` no longer expects `Array.create_float` to return zeros.

[Melange]: https://github.com/melange-re/melange
