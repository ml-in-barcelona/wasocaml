const view = new DataView(new ArrayBuffer(8));

function bitsOfFloat(x) {
  view.setFloat64(0, x);
  return view.getBigUint64(0);
}

// |x| = mantissa * 2^exponent, for a finite x
function decompose(x) {
  const bits = bitsOfFloat(x);
  const exponent = Number((bits >> 52n) & 0x7ffn);
  const fraction = bits & 0xfffffffffffffn;
  return exponent === 0
    ? [fraction, -1074]
    : [fraction | 0x10000000000000n, exponent - 1075];
}

function divideHalfEven(n, d) {
  const q = n / d;
  const twice = (n % d) * 2n;
  return twice > d || (twice === d && (q & 1n)) ? q + 1n : q;
}

// |x| * 10^p, rounded to an integer, ties to even
function scaled(x, p) {
  const [mantissa, exponent] = decompose(x);
  let n = mantissa;
  let d = 1n;
  if (exponent >= 0) n <<= BigInt(exponent);
  else d <<= BigInt(-exponent);
  if (p >= 0) n *= 10n ** BigInt(p);
  else d *= 10n ** BigInt(-p);
  return divideHalfEven(n, d);
}

function scientific(x, precision) {
  if (x === 0) return ["0".repeat(precision + 1), 0];
  let exponent = Math.floor(Math.log10(Math.abs(x)) - 1e-12);
  for (;;) {
    const digits = scaled(x, precision - exponent).toString();
    if (digits.length === precision + 1) return [digits, exponent];
    exponent += 1;
  }
}

function withPoint(integer, fraction, alternate) {
  return fraction || alternate ? `${integer}.${fraction}` : integer;
}

function formatE(x, precision, alternate) {
  const [digits, exponent] = scientific(x, precision);
  return withPoint(digits[0], digits.slice(1), alternate)
    + (exponent < 0 ? "e-" : "e+")
    + Math.abs(exponent).toString().padStart(2, "0");
}

function formatF(x, precision, alternate) {
  const digits = scaled(x, precision).toString().padStart(precision + 1, "0");
  const point = digits.length - precision;
  return withPoint(digits.slice(0, point), digits.slice(point), alternate);
}

function formatG(x, precision, alternate) {
  const p = precision || 1;
  const exponent = scientific(x, p - 1)[1];
  const fixed = exponent >= -4 && exponent < p;
  const s = fixed
    ? formatF(x, p - 1 - exponent, alternate)
    : formatE(x, p - 1, alternate);
  if (alternate || !s.includes(".")) return s;
  return fixed ? s.replace(/\.?0+$/, "") : s.replace(/\.?0*e/, "e");
}

function parseFormat(format, conversions) {
  const m = /^%([-+ #0]*)(\d*)(?:\.(\d*))?[lnL]?([a-zA-Z])$/.exec(format);
  if (!m || !conversions.includes(m[4])) {
    throw new Error(`unsupported format ${JSON.stringify(format)}`);
  }
  return {
    flags: m[1],
    width: Number(m[2]),
    precision: m[3] === undefined ? undefined : Number(m[3]),
    conversion: m[4],
  };
}

function pad(sign, body, { flags, width }, zeros) {
  const missing = width - sign.length - body.length;
  if (missing <= 0) return sign + body;
  if (flags.includes("-")) return sign + body + " ".repeat(missing);
  if (zeros && flags.includes("0")) return sign + "0".repeat(missing) + body;
  return " ".repeat(missing) + sign + body;
}

function signOf(negative, flags) {
  if (negative) return "-";
  if (flags.includes("+")) return "+";
  return flags.includes(" ") ? " " : "";
}

function formatFloat(format, x) {
  const spec = parseFormat(format, "eEfFgG");
  const negative = x < 0 || Object.is(x, -0);
  const sign = signOf(negative, spec.flags);
  const conversion = spec.conversion.toLowerCase();
  const precision = spec.precision ?? 6;
  const alternate = spec.flags.includes("#");
  let body;
  if (Number.isNaN(x)) body = "nan";
  else if (!Number.isFinite(x)) body = "inf";
  else if (conversion === "e") body = formatE(x, precision, alternate);
  else if (conversion === "f") body = formatF(x, precision, alternate);
  else body = formatG(x, precision, alternate);
  if (conversion !== spec.conversion) body = body.toUpperCase();
  return pad(sign, body, spec, Number.isFinite(x));
}

function formatInt(format, value, bits) {
  const spec = parseFormat(format, "diuxXo");
  const { flags, precision, conversion } = spec;
  const signed = conversion === "d" || conversion === "i";
  const n = signed ? value : BigInt.asUintN(bits, value);
  const magnitude = n < 0n ? -n : n;
  const base = { x: 16, X: 16, o: 8 }[conversion] ?? 10;
  let body = precision === 0 && n === 0n
    ? ""
    : magnitude.toString(base).padStart(precision ?? 0, "0");
  let sign = signed ? signOf(n < 0n, flags) : "";
  if (flags.includes("#")) {
    if (base === 8 && !body.startsWith("0")) body = "0" + body;
    if (base === 16 && n !== 0n) sign = "0x";
  }
  if (conversion === "X") {
    body = body.toUpperCase();
    sign = sign.toUpperCase();
  }
  return pad(sign, body, spec, precision === undefined);
}

function hexOfFloat(x, precision, style) {
  const bits = bitsOfFloat(x);
  const negative = bits >> 63n;
  const plus = style === 43 ? "+" : style === 32 ? " " : "";
  const sign = negative ? "-" : plus;
  let exponent = Number((bits >> 52n) & 0x7ffn);
  let mantissa = bits & 0xfffffffffffffn;
  if (exponent === 0x7ff) return sign + (mantissa ? "nan" : "infinity");
  if (exponent === 0) {
    if (mantissa) exponent = -1022;
  } else {
    exponent -= 1023;
    mantissa |= 1n << 52n;
  }
  if (precision >= 0 && precision < 13) {
    const unit = 1n << BigInt(52 - precision * 4);
    mantissa = divideHalfEven(mantissa, unit) * unit;
  }
  let fraction = (mantissa & 0xfffffffffffffn).toString(16).padStart(13, "0");
  fraction = precision >= 0
    ? fraction.slice(0, precision).padEnd(precision, "0")
    : fraction.replace(/0+$/, "");
  const integer = (mantissa >> 52n).toString(16);
  return `${sign}0x${withPoint(integer, fraction, false)}p`
    + (exponent < 0 ? "" : "+") + exponent;
}

function ldexp(x, n) {
  if (n > 1023) {
    x *= 2 ** 1023;
    n -= 1023;
    if (n > 1023) {
      x *= 2 ** 1023;
      n = Math.min(n - 1023, 1023);
    }
  } else if (n < -1022) {
    x *= 2 ** -969;
    n += 969;
    if (n < -1022) {
      x *= 2 ** -969;
      n = Math.max(n + 969, -1022);
    }
  }
  return x * 2 ** n;
}

// n * 2^exponent rounded once to a double
function floatOfExact(n, exponent) {
  const negative = n < 0n;
  const magnitude = negative ? -n : n;
  const bits = magnitude.toString(2).length;
  const shift = Math.max(bits - 53, -1074 - exponent, 0);
  const rounded = divideHalfEven(magnitude, 1n << BigInt(shift));
  const x = ldexp(Number(rounded), exponent + shift);
  return negative ? -x : x;
}

function fma(x, y, z) {
  if (!Number.isFinite(x) || !Number.isFinite(y) || x === 0 || y === 0) {
    return x * y + z;
  }
  if (!Number.isFinite(z)) return z;
  if (z === 0) return x * y;
  const [mx, ex] = decompose(x);
  const [my, ey] = decompose(y);
  const [mz, ez] = decompose(z);
  const product = (x < 0) !== (y < 0) ? -(mx * my) : mx * my;
  const addend = z < 0 ? -mz : mz;
  const exponent = Math.min(ex + ey, ez);
  const sum = (product << BigInt(ex + ey - exponent))
    + (addend << BigInt(ez - exponent));
  return sum === 0n ? 0 : floatOfExact(sum, exponent);
}

function floatOfHex(negative, integer, fraction, exponent) {
  const digits = integer + fraction;
  if (digits === "") return undefined;
  let mantissa = BigInt("0x" + digits);
  let shift = Number(exponent ?? 0) - 4 * fraction.length;
  const significant = digits.replace(/^0+/, "").length;
  if (significant > 15) {
    const dropped = 4 * (significant - 15);
    const odd = mantissa & ((1n << BigInt(dropped)) - 1n) ? 1n : 0n;
    mantissa = (mantissa >> BigInt(dropped)) | odd;
    shift += dropped;
  }
  const x = ldexp(Number(mantissa), shift);
  return negative ? -x : x;
}

function floatOfString(string) {
  const s = string.replace(/_/g, "").replace(/^[ \t\n\v\f\r]+/, "");
  const hex = /^([+-]?)0x([0-9a-f]*)(?:\.([0-9a-f]*))?(?:p([+-]?\d+))?$/i.exec(s);
  if (hex) return floatOfHex(hex[1] === "-", hex[2], hex[3] ?? "", hex[4]);
  if (/^[+-]?(\d+\.?\d*|\.\d+)(e[+-]?\d+)?$/i.test(s)) return Number(s);
  if (/^[+-]?inf(inity)?$/i.test(s)) return s[0] === "-" ? -Infinity : Infinity;
  return /^[+-]?nan$/i.test(s) ? NaN : undefined;
}

function intOfString(s, bits) {
  const m = /^([+-]?)(?:0([xXoObBuU]))?([0-9a-fA-F][0-9a-fA-F_]*)$/.exec(s);
  if (!m) return undefined;
  const prefix = (m[2] ?? "").toLowerCase();
  const digits = m[3].replace(/_/g, "");
  const allowed = { x: /^[0-9a-f]+$/i, o: /^[0-7]+$/, b: /^[01]+$/ }[prefix] ?? /^\d+$/;
  if (!allowed.test(digits)) return undefined;
  const magnitude = BigInt(("xob".includes(prefix) && prefix ? "0" + prefix : "") + digits);
  const negative = m[1] === "-";
  const limit = prefix
    ? (1n << BigInt(bits)) - 1n
    : (1n << BigInt(bits - 1)) - (negative ? 0n : 1n);
  if (magnitude > limit) return undefined;
  return BigInt.asIntN(64, negative ? -magnitude : magnitude);
}

function polynomial(x, coefficients) {
  return coefficients.reduceRight((sum, c) => sum * x + c, 0);
}

/*
 * erf and erfc are ported from fdlibm's s_erf.c:
 * ====================================================
 * Copyright (C) 1993 by Sun Microsystems, Inc. All rights reserved.
 *
 * Developed at SunPro, a Sun Microsystems, Inc. business.
 * Permission to use, copy, modify, and distribute this
 * software is freely granted, provided that this notice
 * is preserved.
 * ====================================================
 */
const erfSmallP = [
  1.28379167095512558561e-01, -3.25042107247001499370e-01,
  -2.84817495755985104766e-02, -5.77027029648944159157e-03,
  -2.37630166566501626084e-05,
];
const erfSmallQ = [
  1, 3.97917223959155352819e-01, 6.50222499887672944485e-02,
  5.08130628187576562776e-03, 1.32494738004321644526e-04,
  -3.96022827877536812320e-06,
];
const erfMiddleP = [
  -2.36211856075265944077e-03, 4.14856118683748331666e-01,
  -3.72207876035701323847e-01, 3.18346619901161753674e-01,
  -1.10894694282396677476e-01, 3.54783043256182359371e-02,
  -2.16637559486879084300e-03,
];
const erfMiddleQ = [
  1, 1.06420880400844228286e-01, 5.40397917702171048937e-01,
  7.18286544141962662868e-02, 1.26171219808761642112e-01,
  1.36370839120290507362e-02, 1.19844998467991074170e-02,
];
const erfcNearP = [
  -9.86494403484714822705e-03, -6.93858572707181764372e-01,
  -1.05586262253232909814e+01, -6.23753324503260060396e+01,
  -1.62396669462573470355e+02, -1.84605092906711035994e+02,
  -8.12874355063065934246e+01, -9.81432934416914548592e+00,
];
const erfcNearQ = [
  1, 1.96512716674392571292e+01, 1.37657754143519042600e+02,
  4.34565877475229228821e+02, 6.45387271733267880336e+02,
  4.29008140027567833386e+02, 1.08635005541779435134e+02,
  6.57024977031928170135e+00, -6.04244152148580987438e-02,
];
const erfcFarP = [
  -9.86494292470009928597e-03, -7.99283237680523006574e-01,
  -1.77579549177547519889e+01, -1.60636384855821916062e+02,
  -6.37566443368389627722e+02, -1.02509513161107724954e+03,
  -4.83519191608651397019e+02,
];
const erfcFarQ = [
  1, 3.03380607434824582924e+01, 3.25792512996573918826e+02,
  1.53672958608443695994e+03, 3.19985821950859553908e+03,
  2.55305040643316442583e+03, 4.74528541206955367215e+02,
  -2.24409524465858183362e+01,
];

function erfcTail(x) {
  if (x < 1.25) {
    const s = x - 1;
    return 1 - 8.45062911510467529297e-01
      - polynomial(s, erfMiddleP) / polynomial(s, erfMiddleQ);
  }
  const s = 1 / (x * x);
  const near = x < 1 / 0.35;
  const r = polynomial(s, near ? erfcNearP : erfcFarP)
    / polynomial(s, near ? erfcNearQ : erfcFarQ);
  view.setFloat64(0, x);
  view.setUint32(4, 0);
  const z = view.getFloat64(0);
  return Math.exp(-z * z - 0.5625) * Math.exp((z - x) * (z + x) + r) / x;
}

function erfSmall(x) {
  const z = x * x;
  return x * (polynomial(z, erfSmallP) / polynomial(z, erfSmallQ));
}

function erf(x) {
  const magnitude = Math.abs(x);
  if (Number.isNaN(x)) return x;
  if (magnitude < 2 ** -28) return 0.125 * (8 * x + 1.02703333676410069053 * x);
  if (magnitude < 0.84375) return x + erfSmall(x);
  const y = magnitude < 6 ? 1 - erfcTail(magnitude) : 1;
  return x < 0 ? -y : y;
}

function erfc(x) {
  const magnitude = Math.abs(x);
  if (Number.isNaN(x)) return x;
  if (magnitude < 0.84375) {
    if (x < 0.25) return 1 - (x + erfSmall(x));
    return 0.5 - (x - 0.5 + erfSmall(x));
  }
  if (magnitude < 28) return x < 0 ? 2 - erfcTail(magnitude) : erfcTail(x);
  return x < 0 ? 2 : 0;
}

// -log(j / 128) for 90 <= j <= 182, as a double and its remainder
const logTable = Array.from({ length: 183 }, (_, j) => {
  if (j < 90) return undefined;
  const ratio = (BigInt(128 - j) << 120n) / BigInt(128 + j);
  let sum = 0n;
  for (let term = 2n * ratio, n = 1n; term !== 0n; n += 2n) {
    sum += term / n;
    term = (((term * ratio) >> 120n) * ratio) / (1n << 120n);
  }
  const high = Number(sum) * 2 ** -120;
  return [high, Number(sum - BigInt(high * 2 ** 120)) * 2 ** -120];
});

// x * y - product, where product is x * y rounded
function productError(x, y, product) {
  const xs = x * 134217729;
  const ys = y * 134217729;
  const xh = xs - (xs - x);
  const yh = ys - (ys - y);
  const xl = x - xh;
  const yl = y - yh;
  return ((xh * yh - product) + xh * yl + xl * yh) + xl * yl;
}

// x + y - sum, where sum is x + y rounded
function sumError(x, y, sum) {
  const rounded = sum - x;
  return (x - (sum - rounded)) + (y - rounded);
}

let logRemainder = 0;

// log(x) as the result plus logRemainder, for a positive finite x
function preciseLog(x) {
  let k = 0;
  if (x < 2 ** -1022) {
    x *= 2 ** 54;
    k = -54;
  }
  view.setFloat64(0, x);
  const word = view.getInt32(0);
  const halve = (word & 0xfffff) > 0x6a09e ? 1 : 0;
  k += (word >> 20) - 1023 + halve;
  view.setInt32(0, (word & 0xfffff) | ((1023 - halve) << 20));
  const z = view.getFloat64(0);
  view.setInt32(4, 0);
  const zh = view.getFloat64(0);
  const j = Math.round(128 / z);
  const a = zh * (j / 128) - 1;
  const b = (z - zh) * (j / 128);
  const r = a + b;
  const rLow = sumError(a, b, r);
  const square = r * r;
  const tail = r * square * (1 / 3 - r * (1 / 4 - r * (1 / 5 - r * (1 / 6
    - r * (1 / 7 - r * (1 / 8 - r * (1 / 9 - r / 10)))))));
  const [c, cLow] = logTable[j];
  const n = k * 6.93147180369123816490e-01;
  const s1 = n + c;
  const s2 = s1 + r;
  const s3 = s2 - square / 2;
  const low = sumError(n, c, s1) + sumError(s1, r, s2)
    + sumError(s2, -square / 2, s3)
    + (tail + rLow - r * rLow - productError(r, r, square) / 2
      + cLow + k * 1.90821492927058770002e-10);
  const high = s3 + low;
  logRemainder = low - (high - s3);
  return high;
}

function pow(x, y) {
  if (x === 1 || (x === -1 && Math.abs(y) === Infinity)) return 1;
  const estimate = x ** y;
  const magnitude = Math.abs(estimate);
  if (y === 0 || !(magnitude >= 2 ** -1022 && magnitude < Infinity)) {
    return estimate;
  }
  const log = preciseLog(Math.abs(x));
  const product = y * log;
  const low = productError(y, log, product) + y * logRemainder;
  const error = product - preciseLog(magnitude) + (low - logRemainder);
  return estimate + estimate * error;
}

const md5Shifts = [[7, 12, 17, 22], [5, 9, 14, 20], [4, 11, 16, 23], [6, 10, 15, 21]];
const md5Constants = Array.from({ length: 64 }, (_, i) =>
  Math.floor(Math.abs(Math.sin(i + 1)) * 2 ** 32) | 0);

function md5(input) {
  const length = input.length;
  const message = new Uint8Array((((length + 8) >> 6) + 1) << 6);
  message.set(input);
  message[length] = 0x80;
  const words = new DataView(message.buffer);
  words.setUint32(message.length - 8, length << 3, true);
  words.setUint32(message.length - 4, length >>> 29, true);
  const state = [0x67452301, 0xefcdab89 | 0, 0x98badcfe | 0, 0x10325476];
  for (let block = 0; block < message.length; block += 64) {
    let [a, b, c, d] = state;
    for (let i = 0; i < 64; i++) {
      const round = i >> 4;
      let f;
      let k;
      if (round === 0) [f, k] = [(b & c) | (~b & d), i];
      else if (round === 1) [f, k] = [(d & b) | (~d & c), (5 * i + 1) & 15];
      else if (round === 2) [f, k] = [b ^ c ^ d, (3 * i + 5) & 15];
      else [f, k] = [c ^ (b | ~d), (7 * i) & 15];
      const sum = (a + f + md5Constants[i] + words.getInt32(block + 4 * k, true)) | 0;
      const shift = md5Shifts[round][i & 3];
      [a, d, c, b] = [d, c, b, (b + ((sum << shift) | (sum >>> (32 - shift)))) | 0];
    }
    state[0] = (state[0] + a) | 0;
    state[1] = (state[1] + b) | 0;
    state[2] = (state[2] + c) | 0;
    state[3] = (state[3] + d) | 0;
  }
  const digest = new DataView(new ArrayBuffer(16));
  state.forEach((word, i) => digest.setInt32(4 * i, word, true));
  return new Uint8Array(digest.buffer);
}

const jspi = "Suspending" in WebAssembly;

// Strings cross the boundary as bytes at the start of the shared memory.
export function createHost({ args, env, write, exit }) {
  const memory = new WebAssembly.Memory({ initial: 1 });
  const bufferSize = 65536;
  const channels = [1, 2].map(fd => ({ fd, bytes: new Uint8Array(bufferSize), used: 0 }));

  function flush(fd) {
    const channel = channels[fd - 1];
    const bytes = channel.bytes.slice(0, channel.used);
    channel.used = 0;
    if (bytes.length > 0) write(fd, bytes);
  }

  function flushAll() {
    channels.forEach(({ fd }) => flush(fd));
  }

  function output(fd, bytes) {
    const channel = channels[fd - 1];
    if (channel.used + bytes.length > bufferSize) flush(fd);
    if (bytes.length > bufferSize) write(fd, bytes.slice());
    else {
      channel.bytes.set(bytes, channel.used);
      channel.used += bytes.length;
    }
  }

  function getBytes(length) {
    return new Uint8Array(memory.buffer, 0, length);
  }

  function getString(length) {
    let s = "";
    for (const byte of getBytes(length)) s += String.fromCharCode(byte);
    return s;
  }

  function putBytes(bytes) {
    const missing = bytes.length - memory.buffer.byteLength;
    if (missing > 0) memory.grow(Math.ceil(missing / 65536));
    new Uint8Array(memory.buffer).set(bytes);
    return bytes.length;
  }

  function putString(s) {
    return putBytes(Uint8Array.from(s, c => c.charCodeAt(0)));
  }

  function putText(s) {
    return s === undefined ? -1 : putBytes(new TextEncoder().encode(s));
  }

  let fail;
  let promisingRunFiber;

  function suspending(f) {
    return jspi
      ? new WebAssembly.Suspending(f)
      : () => { throw new Error("no JavaScript promise integration"); };
  }

  // A program that uses effects exports main; any other has already run
  async function run({ exports }) {
    if (!exports.main) return;
    if (!jspi) return exports.main();
    const failed = new Promise((_, reject) => { fail = reject; });
    await Promise.race([WebAssembly.promising(exports.main)(), failed]);
  }

  const js_runtime = {
    memory,
    has_jspi: () => jspi,
    new_cell: () => ({ wake: null }),
    wake: cell => cell.wake(),
    switch: suspending((target, self) => new Promise(resolve => {
      self.wake = resolve;
      target.wake();
    })),
    spawn: suspending((self, runFiber, fiber, f, arg) => new Promise(resolve => {
      self.wake = resolve;
      promisingRunFiber ??= WebAssembly.promising(runFiber);
      // Not called directly: nested fibers would fill the JavaScript stack
      queueMicrotask(() => promisingRunFiber(fiber, f, arg).catch(fail));
    })),
    write: (fd, length) => output(fd, getBytes(length)),
    putchar(fd, c) {
      const channel = channels[fd - 1];
      if (channel.used === bufferSize) flush(fd);
      channel.bytes[channel.used++] = c;
    },
    flush,
    exit(code) {
      flushAll();
      exit(code);
    },
    getenv: length =>
      putText(env[new TextDecoder().decode(getBytes(length).slice())]),
    argv: i => putText(args[i]),
    time: () => performance.now() / 1000,
    random: () => crypto.getRandomValues(new Int32Array(1))[0],
    md5: length => putBytes(md5(getBytes(length))),
    format_int: (length, value, bits) =>
      putString(formatInt(getString(length), value, bits)),
    format_float: (length, x) => putString(formatFloat(getString(length), x)),
    hexstring_of_float: (x, precision, style) =>
      putString(hexOfFloat(x, precision, style)),
    int_of_string(length, bits) {
      const value = intOfString(getString(length), bits);
      return value === undefined ? [0, 0n] : [1, value];
    },
    float_of_string(length) {
      const value = floatOfString(getString(length));
      return value === undefined ? [0, 0] : [1, value];
    },
    ldexp,
    fma,
    erf,
    erfc,
    pow,
    exp2: x => 2 ** x,
    fmod: (x, y) => x % y,
  };
  for (const name of [
    "acos", "acosh", "asin", "asinh", "atan", "atan2", "atanh", "cbrt", "cos",
    "cosh", "exp", "expm1", "hypot", "log", "log10", "log1p", "log2", "sin",
    "sinh", "tan", "tanh",
  ]) js_runtime[name] = Math[name];

  return { imports: { js_runtime }, flush: flushAll, run };
}
