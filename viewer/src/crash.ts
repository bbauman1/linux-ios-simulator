/**
 * The part of an app's output that explains why it ended. After a crash, Swift prints every thread, all registers and
 * a list of libraries, so the last lines say little: this keeps what came just before, the reason and the thread that crashed.
 */
export function explain(output: string[], lines = 20): string[] {
  const crash = output.findLastIndex((line) => /^\*\*\* (Program crashed|Swift runtime failure)/.test(line));
  if (crash < 0) return output.slice(-lines);
  const before = output.slice(0, crash).filter((line) => line.trim() && !line.startsWith("*** Signal")).slice(-5);
  const thread = output.findIndex((line, i) => i > crash && /^Thread \d+.* crashed:/.test(line));
  let end = thread < 0 ? crash + 1 : output.findIndex((line, i) => i > thread && /^(Thread \d+|Registers|Images)\b/.test(line));
  if (end < 0) end = output.length;
  const frames = thread < 0 ? [] : output.slice(thread, end).filter((line) => line.trim()).slice(0, 40);
  const last = output.findLast((line) => line.startsWith("The app "));
  return [...before, output[crash]!, ...frames, ...(last ? [last] : [])];
}
