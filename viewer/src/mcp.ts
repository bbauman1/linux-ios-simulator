// An MCP server over stdio. Each action is one tool.
import { mkdtempSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import { actions } from "./actions.ts";
import { call, type Session } from "./session.ts";

const instructions = `Controls one iOS app running on Linux.
Read the screen with tree, which is cheaper and more exact than screenshot. Use screenshot to check how things look.
Name elements by identifier or label instead of coordinates where you can. Every action waits for animations and returns the new tree.
If the app crashes, read logs, then use restart.`;

/** `getSession` runs for each call, so a server that was restarted is found again. */
export async function serveMcp(getSession: () => Session): Promise<void> {
  const server = new McpServer({ name: "ios-simulator", version: "0.1.0" }, { instructions });
  for (const [name, action] of Object.entries(actions)) {
    server.registerTool(
      name,
      {
        description: action.description,
        inputSchema: action.input,
        annotations: { readOnlyHint: action.readOnly ?? false, openWorldHint: false },
      },
      async (input: unknown) => {
        const session = getSession();
        const { image, video, audio, json, settled } = await call(session, name, input);
        const content: ({ type: "text"; text: string } | { type: "image"; data: string; mimeType: string })[] = [];
        if (image) content.push({ type: "image", data: image.toString("base64"), mimeType: "image/png" });
        if (image && json?.text) content.push({ type: "text", text: json.text });
        if (video ?? audio) {
          const file = join(mkdtempSync(join(tmpdir(), "simview-recording-")), video ? "recording.mp4" : "sound.wav");
          writeFileSync(file, (video ?? audio)!);
          content.push({ type: "text", text: `Saved ${file}${audio ? `\n${json.text}` : ""}` });
        } else if (name === "status") content.push({ type: "text", text: JSON.stringify({ ...json.data, viewer: session.viewerUrl }) });
        else if (!image) content.push({ type: "text", text: json.text });
        if (!settled) content.push({ type: "text", text: "Note: the app was still moving when this was read. settle_timeout=<ms> sets how long to wait for it." });
        return { content };
      },
    );
  }
  const transport = new StdioServerTransport();
  await server.connect(transport);
  await new Promise<void>((resolve) => {
    server.server.onclose = resolve;
    process.stdin.once("end", resolve);
  });
}
