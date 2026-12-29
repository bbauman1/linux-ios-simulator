// The shared accessibility tree format, and finding elements in it.
import { z } from "zod";

export type Frame = [number, number, number, number];

export interface Element {
  role: string;
  label: string;
  identifier: string;
  value: string;
  frame: Frame;
  children: Element[];
  enabled?: boolean;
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
    enabled: z.boolean().optional(),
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
  // Naming one part is enough when nothing has exactly that label.
  const exact = elements.some((e) => e.label === query.label);
  return elements.filter((e) =>
    (query.identifier === undefined || e.identifier === query.identifier) &&
    (query.label === undefined || e.label === query.label || (!exact && e.label.split(", ").includes(query.label))) &&
    (query.role === undefined || e.role === query.role) &&
    (wanted === undefined ||
      e.label.toLowerCase().includes(wanted) ||
      e.value.toLowerCase().includes(wanted)),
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
  if (e.enabled === false) line += " disabled";
  return `${line} [${e.frame.map((n) => Math.round(n * 10) / 10).join(", ")}]`;
}

/**
 * A compact text form of the tree, cheap for an agent to read. Groups that say nothing are
 * left out and their children kept. Elements that are off screen are only counted.
 */
export function outline(root: Element): string {
  const lines: string[] = [];
  const visit = (e: Element, depth: number, clip: Frame) => {
    const plain = e.role === "group" && !e.label && !e.identifier && !e.value;
    if (!plain) lines.push("  ".repeat(depth) + describe(e));
    const inner = plain ? depth : depth + 1;
    const clips = e === root || e.role === "scrollView";
    const area = clips ? intersect(e.frame, clip) ?? clip : clip;
    let hidden = 0;
    for (const child of e.children) {
      if ([...walk(child)].some((c) => intersect(c.frame, area))) visit(child, inner, area);
      else hidden++;
    }
    if (hidden) lines.push(`${"  ".repeat(inner)}(${hidden} more off screen)`);
  };
  visit(root, 0, root.frame);
  return lines.join("\n");
}
