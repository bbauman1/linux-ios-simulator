import { fileURLToPath } from "node:url";
import { perform } from "../src/actions.ts";
import { devices } from "../src/devices.ts";
import { Simulator } from "../src/simulator.ts";

export const fakeApp = fileURLToPath(new URL("../build/fake-app", import.meta.url));

export async function startFake(device = "iphone-17", environment: Record<string, string> = {}): Promise<Simulator> {
  const sim = new Simulator([fakeApp], devices[device]!, false, environment);
  await sim.start();
  await sim.waitUntilRunning();
  return sim;
}

export async function screen(sim: Simulator, action: string, input: object = {}): Promise<string> {
  return (await perform(sim, action, input)).text!;
}
