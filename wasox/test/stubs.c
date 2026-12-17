#include <stdio.h>
#include <string.h>
#include <stdint.h>
#include <inttypes.h>
#include <caml/callback.h>
#include <caml/mlvalues.h>
value wasox_print_int(intnat n) { printf("%ld\n", (long)n); fflush(stdout); return Val_unit; }
value wasox_print_int_byte(value n) { return wasox_print_int(Long_val(n)); }
value wasox_print_float(double f) { int64_t b; memcpy(&b, &f, 8); printf("%" PRId64 "\n", b); fflush(stdout); return Val_unit; }
value wasox_print_float_byte(value f) { return wasox_print_float(Double_val(f)); }
#include <stdlib.h>
#include <inttypes.h>
value wasox_print_bits(int64_t b) { printf("%" PRId64 "\n", b); fflush(stdout); return Val_unit; }
value wasox_print_bits_byte(value b) { return wasox_print_bits(Int64_val(b)); }
intnat wasox_arg(value u) { (void)u; const char *s = getenv("WASOX_ARG"); return s ? atol(s) : 0; }
value wasox_arg_byte(value u) { return Val_long(wasox_arg(u)); }
