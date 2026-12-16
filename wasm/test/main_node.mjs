import { readFileSync, writeSync } from 'node:fs';
import { setFlagsFromString } from 'node:v8';
import { createHost } from './host.mjs';

const stackSize = process.execArgv.join(' ').match(/--stack[-_]size[= ](\d+)/);
if (stackSize)
  setFlagsFromString(`--wasm-stack-switching-stack-size=${stackSize[1]}`);

const args = process.argv.length > 2 ? process.argv.slice(2) : ["./a.out.wasm"];

const pause = new Int32Array(new SharedArrayBuffer(4));

function write(fd, bytes) {
  let written = 0;
  while (written < bytes.length) {
    try {
      written += writeSync(fd, bytes, written);
    } catch (error) {
      if (error.code !== "EAGAIN") throw error;
      Atomics.wait(pause, 0, 0, 1);
    }
  }
}

const host = createHost({
  args,
  env: process.env,
  write,
  exit: code => process.exit(code),
});

try {
  const { instance } =
    await WebAssembly.instantiate(readFileSync(args[0]), host.imports);
  await host.run(instance);
  host.flush();
} catch (error) {
  host.flush();
  console.error(error);
  process.exitCode = 1;
}
