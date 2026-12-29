// Framing for the app link. See PROTOCOL.md.
import type { Socket } from "node:net";

export type LinkMessage = { type: string; [key: string]: unknown };

const MAX_JSON = 16 << 20;
const MAX_PAYLOAD = 256 << 20;

export function encodeMessage(message: LinkMessage): Buffer {
  const json = Buffer.from(JSON.stringify(message));
  const head = Buffer.alloc(8);
  head.writeUInt32LE(json.length, 0);
  return Buffer.concat([head, json]);
}

/** Calls `onMessage` for each message, in order. Throws nothing: bad input destroys the socket. */
export function readMessages(
  socket: Socket,
  onMessage: (message: LinkMessage, payload: Buffer) => void,
): void {
  let chunks: Buffer[] = [];
  let size = 0;
  let needed = 8;

  // Joins chunks only when a whole message is here, so large frames copy once.
  socket.on("data", (chunk: Buffer) => {
    chunks.push(chunk);
    size += chunk.length;
    if (size < needed) return;
    let data = chunks.length === 1 ? chunk : Buffer.concat(chunks, size);
    try {
      for (;;) {
        needed = 8;
        if (data.length < 8) break;
        const jsonLength = data.readUInt32LE(0);
        const payloadLength = data.readUInt32LE(4);
        if (jsonLength > MAX_JSON || payloadLength > MAX_PAYLOAD) throw new Error("message is too large");
        needed = 8 + jsonLength + payloadLength;
        if (data.length < needed) break;
        const message = JSON.parse(data.toString("utf8", 8, 8 + jsonLength)) as LinkMessage;
        onMessage(message, data.subarray(8 + jsonLength, needed));
        data = data.subarray(needed);
      }
    } catch (error) {
      socket.destroy(new Error(`Bad message from the app: ${(error as Error).message}`));
      return;
    }
    chunks = data.length ? [data] : [];
    size = data.length;
  });
}
