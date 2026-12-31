// The shared accessibility tree format, and finding elements in it.
import { z } from "zod";

export type Frame = [number, number, number, number];

export interface Element {
  role: string;
  label: string;
  identifier: string;
  value: string;
  /** What people see, where the value is something else, such as "December" for row 11 of a wheel. */
  valueText?: string;
  frame: Frame;
  children: Element[];
  enabled?: boolean;
  /** Whether it and its children lie behind an alert, a sheet or a menu that has to be closed first. */
  covered?: boolean;
  /** Where to tap, when that is not the middle of the frame. */
  activationPoint?: [number, number];
}

const text = z.union([z.string(), z.number(), z.boolean(), z.null()])
  .optional()
  .transform((v) => (v == null ? "" : String(v)));

const elementSchema: z.ZodType<Element, unknown> = z.lazy(() =>
  z.looseObject({
    role: z.string(),
    label: text,
    identifier: text,
    value: text,
    frame: z.tuple([z.number(), z.number(), z.number(), z.number()]),
    children: z.array(elementSchema).nullish().transform((c) => c ?? []),
    valueText: z.string().optional(),
    enabled: z.boolean().optional(),
    covered: z.boolean().optional(),
    activationPoint: z.tuple([z.number(), z.number()]).optional(),
  }),
);

export function parseTree(value: unknown): Element {
  const result = elementSchema.safeParse(value);
  if (!result.success) {
    throw new Error(`The app sent an invalid accessibility tree: ${z.prettifyError(result.error)}`);
  }
  return result.data;
}

export interface Query {
  identifier?: string | undefined;
  label?: string | undefined;
  text?: string | undefined;
  role?: string | undefined;
  index?: number | undefined;
}

export function* walk(element: Element): Generator<Element> {
  yield element;
  for (const child of element.children) yield* walk(child);
}

export function findAll(root: Element, query: Query): Element[] {
  const elements = [...walk(root)].slice(1);
  const wanted = query.text?.toLowerCase();
  // SwiftUI joins the texts in a row into one label, as in "Bea Barnes, Boston".
  // Naming one part is enough when nothing has exactly that label. An empty text field answers to its placeholder, which is its value.
  const exact = elements.some((e) => e.label === query.label);
  return elements.filter((e) =>
    (query.identifier === undefined || e.identifier === query.identifier) &&
    (query.label === undefined || e.label === query.label || (!exact && (e.label.split(", ").includes(query.label) || (/^(text|search|secureText)(Field|View)$/.test(e.role) && e.value === query.label)))) &&
    (query.role === undefined || e.role === query.role) &&
    (wanted === undefined ||
      e.label.toLowerCase().includes(wanted) ||
      e.value.toLowerCase().includes(wanted) ||
      e.valueText?.toLowerCase().includes(wanted)),
  );
}

export function intersect(a: Frame, b: Frame): Frame | null {
  const x = Math.max(a[0], b[0]);
  const y = Math.max(a[1], b[1]);
  const right = Math.min(a[0] + a[2], b[0] + b[2]);
  const bottom = Math.min(a[1] + a[3], b[1] + b[3]);
  return right > x && bottom > y ? [x, y, right - x, bottom - y] : null;
}

/** The part of `target` that is on screen and not scrolled out of an enclosing scroll view. */
export function visibleFrame(root: Element, target: Element): Frame | null {
  const search = (element: Element, clip: Frame | null): Frame | null | undefined => {
    if (element === target) return clip && intersect(element.frame, clip);
    const clips = element === root || element.role === "scrollView";
    const inner = clip && clips ? intersect(element.frame, clip) : clip;
    for (const child of element.children) {
      const found = search(child, inner);
      if (found !== undefined) return found;
    }
    return undefined;
  };
  return search(root, root.frame) ?? null;
}

export function describeQuery(query: Query): string {
  return Object.entries(query)
    .filter(([, v]) => v !== undefined)
    .map(([k, v]) => `${k}=${JSON.stringify(v)}`)
    .join(" ");
}

export function describe(e: Element): string {
  let line = e.role;
  if (e.label) line += ` ${JSON.stringify(e.label)}`;
  if (e.identifier) line += ` #${e.identifier}`;
  if (e.value) line += ` value=${JSON.stringify(e.value)}`;
  if (e.valueText && e.valueText !== e.value) line += ` shows=${JSON.stringify(e.valueText)}`;
  if (e.enabled === false) line += " disabled";
  return `${line} [${e.frame.map((n) => Math.round(n * 10) / 10).join(", ")}]`;
}

export const BEHIND = "Behind that, out of reach until it is closed:";

/** Everything that can't be reached now, because something in front has to be closed first. */
export function coveredElements(root: Element): Set<Element> {
  const found = new Set<Element>();
  const visit = (e: Element, covered: boolean) => {
    if (covered) found.add(e);
    for (const child of e.children) visit(child, covered || child.covered === true);
  };
  visit(root, false);
  return found;
}

/**
 * A compact text form of the tree, cheap for an agent to read. Groups that say nothing are
 * left out and their children kept. Elements that are off screen are only counted.
 */
export function outline(root: Element): string {
  let lines: string[] = [];
  const behind: string[] = [];
  const visit = (e: Element, depth: number, clip: Frame) => {
    if (e.identifier === "UIKeyboardLayoutStar Preview") {
      // Its keys can still be named, but listing them says nothing new.
      const keys = [...walk(e)].filter((key) => key.role === "button");
      const last = keys.find((key) => key.identifier.endsWith(":")) ?? keys.find((key) => key.identifier === "Return");
      lines.push(`${"  ".repeat(depth)}keyboard with ${keys.length} keys${last ? `, return key ${JSON.stringify(last.label)}` : ""} [${e.frame.map((n) => Math.round(n * 10) / 10).join(", ")}]`);
      return;
    }
    const plain = e.role === "group" && !e.label && !e.identifier && !e.value;
    if (!plain) lines.push("  ".repeat(depth) + describe(e));
    const inner = plain ? depth : depth + 1;
    const clips = e === root || e.role === "scrollView";
    const area = clips ? intersect(e.frame, clip) ?? clip : clip;
    let hidden = 0;
    for (const child of e.children) {
      if (![...walk(child)].some((c) => intersect(c.frame, area))) { hidden++; continue; }
      if (!child.covered || lines === behind) { visit(child, inner, area); continue; }
      const front = lines;
      lines = behind;
      visit(child, 1, area);
      lines = front;
    }
    if (hidden) lines.push(`${"  ".repeat(inner)}(${hidden} more off screen)`);
  };
  visit(root, 0, root.frame);
  return [...lines, ...(behind.length ? [BEHIND, ...behind] : [])].join("\n");
}

/** The lines that are gone (-) and new (+), in the order of the screen. */
export function changes(before: string, after: string): string {
  const old = before.split("\n"), now = after.split("\n");
  if (before === after) return "Nothing on the screen changed";
  // The longest common part, so that a row that moved up doesn't count as all rows being new.
  const width = now.length + 1, table = new Uint16Array((old.length + 1) * width);
  for (let i = old.length - 1; i >= 0; i--) {
    for (let j = now.length - 1; j >= 0; j--) {
      table[i * width + j] = old[i] === now[j] ? table[(i + 1) * width + j + 1]! + 1 : Math.max(table[(i + 1) * width + j]!, table[i * width + j + 1]!);
    }
  }
  const lines: string[] = [];
  for (let i = 0, j = 0; i < old.length || j < now.length;) {
    if (i < old.length && j < now.length && old[i] === now[j]) { i++; j++; }
    else if (i < old.length && (j === now.length || table[(i + 1) * width + j]! >= table[i * width + j + 1]!)) lines.push(`- ${old[i++]!.trim()}`);
    else lines.push(`+ ${now[j++]!.trim()}`);
  }
  return lines.length < now.length ? lines.join("\n") : after;
}
