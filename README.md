# Wasocaml

*Wasocaml* is an [OCaml] compiler to [Wasm].

It uses the Flambda IR of the compiler as a source language and targets [Wasm-GC].

This is a fork of [OCamlPro/wasocaml], whose authors describe it as an unmaintained prototype. The fork is based on OCaml 5.5.2. It is still a prototype: see [Known gaps](#known-gaps).

## Quickstart

### Install

#### Binaryen

You need `wasm-merge` in your path. The build is tested with [Binaryen] 132:

```shell-session
$ npm install --global binaryen@132.0.0
```

#### OCaml

Wasocaml only produces Wasm, so a native OCaml 5.5.2 has to build it. Its `ocamlopt` must be in your path, for example from an opam switch:

```shell-session
$ opam switch create 5.5.2
```

#### Wasocaml

You can now build and install Wasocaml:

```shell-session
$ ./configure --enable-flambda --prefix="$HOME/wasocaml"
$ make
$ make installcross
```

Keep `$HOME/wasocaml/bin` out of your path: its `ocamlopt` has the same name as the native one.

### Usage

The compiler writes the Wasm program to the file that `-o` names, and its text format next to it:

```shell-session
$ ~/wasocaml/bin/ocamlopt -O3 file.ml -o file.wasm
$ ls file.wa*
file.wasm file.wat
```

Run the program with Node, from this repository. Node 22 is enough, except for programs that use effects, which need Node 25 or later:

```shell-session
$ node wasm/test/main_node.mjs path/to/file.wasm
```

The `.o`, `.a` and `.cmxs` files are empty. Build tools expect them, and Wasm does not need them.

Two settings change the output:

- `WASM_OPT` in the environment gives the options for `wasm-opt`, which are `-O2` by default. `WASM_OPT=0` skips it: programs link in about two thirds of the time, but are larger and slower.
- `-S` also writes the Wasm text of each module, such as `file.cmx.wat` for `file.ml`.

### Tests

`check.sh` compiles each program in `wasm/test` and `wasm/test/regress` with Wasocaml and with the native `ocamlopt` in your path, then compares their output and exit code. It also runs OCaml's own tests of effects, so it needs Node 25 or later. `wasm/test/regress/melange` holds tests from [Melange]:

```shell-session
$ wasm/test/check.sh -o ~/wasocaml/bin/ocamlopt
```

### Known gaps

- `int` has 31 bits and `nativeint` has 32, as on a 32-bit system. The compiler warns about constants that do not fit, and wraps them.
- `int_of_float` of a number that does not fit 64 bits, and shifts by more than the size of the integer, give other results than native code. OCaml leaves both unspecified.
- Effects use JavaScript promise integration, so they need Node 25 or Chrome 137. Programs that use them cannot recurse as deeply in a browser: each fiber, and the main program, has a stack of about 1 MB. Their start code is the export `main`, which the host must call, as `host.mjs` does.
- Each live fiber has its own stack in the JavaScript engine. 100,000 live fibers take about 650 MB in Node, and two memory mappings each: past the `vm.max_map_count` of Linux, Node aborts. With the common limit of 65530, that is about 32,000 live fibers.
- `Domain.spawn` is not supported, and raises an exception. Mutexes, atomics and domain-local storage work, for the one domain that exists.
- Files, standard input, Marshal and signal handlers are not supported. Their functions raise an exception.
- The only Bigarrays supported are those that `Random` needs: one dimension, `int64`, C layout. Creating any other raises an exception, and so do `sub` and the functions of `Genarray` that read, write or reshape.
- Programs that need their own C code, Unix or threads do not link. The options `-pack` and `-output-obj` are not supported.
- Backtraces are empty.
- `ocamlopt -config` describes the machine that runs the compiler, not Wasm: it gives 63 for `int_size`.
- `Stack_overflow` cannot be caught: V8 does not let Wasm catch it. In Node, `wasm/test/main_node.mjs` gives a stack of 1 GB, as native OCaml 5 does, and reports an overflow as native does. Deep recursion, as in `wasm/test/kb.ml`, needs more stack than a browser gives by default.
- The npm build of `wasm-opt` can run out of stack on a function with a chain of more than about 300 definitions that use each other. Set `WASM_OPT=0` to link such a program.
- Weak references and ephemerons keep their values alive, and finalisers never run.
- `1. ** nan` is `1.`, where native code gives `nan`.
- Some float functions differ from native code in the last digits, by at most 4 units in the last place in our samples. `%f`, `%e` and `%g` print `nan` without a sign.
- There is no way to bind JavaScript functions.
- A program in a browser has no environment variables. `wasm/test/index.html` is tested by hand in Chromium only.

### Publications & talks

#### Publications

- [Wasocaml: compiling OCaml to WebAssembly]

#### Talks

- [Wasm GC meeting] - January 2023 - Online
- [Foundations of WebAssembly (Dagstuhl Seminar 23101)] - March 2023 - Dagstuhl (Germany)
- [IFL'23] - August 2023 - Braga (Portugal)
- [ICFP ML track] - September 2023 - Seattle (U.S.)
- [Wasm Research Day] - October 2023 - Munich (Germany) (accepted but we retracted to let the wasm\_of\_ocaml people present their work)

[Binaryen]: https://github.com/WebAssembly/binaryen
[Foundations of WebAssembly (Dagstuhl Seminar 23101)]: https://drops.dagstuhl.de/storage/04dagstuhl-reports/volume13/issue03/DagRep.13.3/DagRep.13.3.pdf#subsection.3.2
[ICFP ML track]: https://invidious.zapashcanon.fr/watch?v=i8PQXQ6a22Q
[IFL'23]: https://ifl23.github.io/accepted_papers.html
[Melange]: https://github.com/melange-re/melange
[OCaml]: https://ocaml.org
[Wasm]: https://webassembly.org
[Wasm-GC]: https://github.com/WebAssembly/gc
[Wasm GC meeting]: https://github.com/WebAssembly/meetings/blob/main/gc/2023/GC-01-10.md
[Wasm Research Day]: https://www.cs.cmu.edu/wrc/wrc-events
[Wasocaml: compiling OCaml to WebAssembly]: https://inria.hal.science/hal-04311345
[OCamlPro/wasocaml]: https://github.com/OCamlPro/wasocaml
