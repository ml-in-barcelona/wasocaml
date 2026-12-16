import { createHost } from './host.mjs';

const src = "./a.out.wasm";
const decoders = [new TextDecoder(), new TextDecoder()];

class Exit extends Error {}

const host = createHost({
  args: [src],
  env: {},
  write(fd, bytes) {
    const text = decoders[fd - 1].decode(bytes, { stream: true });
    document.getElementById("output").append(text);
  },
  exit(code) {
    throw new Exit(`exit code ${code}`);
  },
});

try {
  const { instance } =
    await WebAssembly.instantiateStreaming(fetch(src), host.imports);
  await host.run(instance);
} catch (error) {
  if (!(error instanceof Exit)) throw error;
  console.log(error.message);
} finally {
  host.flush();
}
