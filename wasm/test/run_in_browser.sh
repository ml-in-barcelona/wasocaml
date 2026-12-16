#!/bin/sh

set -eu

#UNSAFE="-unsafe"
UNSAFE=""

../../ocamlopt $UNSAFE -O3 ./fannkuch2.ml -o a.out.wasm

python3 -m http.server 8000 --directory .
