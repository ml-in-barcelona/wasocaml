import { readFileSync, writeSync } from 'node:fs';
import { setFlagsFromString } from 'node:v8';
import { Worker, isMainThread } from 'node:worker_threads';
import { createHost } from './host.mjs';

if (isMainThread) {
  const stackSize = process.execArgv.join(' ').match(/--stack[-_]size[= ](\d+)/);
  const kb = stackSize ? Number(stackSize[1]) : 1 << 20;
  setFlagsFromString(`--stack-size=${kb}`);
  setFlagsFromString(`--wasm-stack-switching-stack-size=${kb}`);
  new Worker(new URL(import.meta.url), {
    argv: process.argv.slice(2),
    resourceLimits: { stackSizeMb: Math.ceil(kb / 1024) + 1 },
  }).on('exit', code => { process.exitCode = code; });
} else {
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
    if (error instanceof RangeError
        && error.message === 'Maximum call stack size exceeded') {
      write(2, new TextEncoder().encode('Fatal error: exception Stack_overflow\n'));
      process.exitCode = 2;
    } else {
      console.error(error);
      process.exitCode = 1;
    }
  }
}
