export interface Device {
  name: string;
  /** What Apple calls it in code. Apps look up the name and the size of the device with this. */
  model: string;
  /** Points. */
  width: number;
  height: number;
  scale: number;
  safeTop: number;
  safeBottom: number;
  safeLeft?: number;
  safeRight?: number;
  /** The safe area with the device on its side: top, sides, bottom, and the right side if it is another. */
  sideways: [top: number, sides: number, bottom: number, right?: number];
  cornerRadius: number;
  /** The whole screen, if the app has only part of an iPad's. */
  screen?: { width: number; height: number };
  /** How far a folding iPhone is open, in degrees: 0 is closed and 180 is flat. Other devices have none. */
  hinge?: number;
  /** What a folding iPhone shows on the display inside. The rest of the device is then the display outside. */
  inside?: Pick<Device, "width" | "height" | "safeTop" | "safeBottom" | "safeLeft" | "safeRight" | "sideways">;
}

export const devices: Record<string, Device> = {
  "iphone-17": { name: "iPhone 17", model: "iPhone18,3", width: 402, height: 874, scale: 3, safeTop: 62, safeBottom: 34, sideways: [20, 62, 20], cornerRadius: 55 },
  "iphone-17-pro-max": { name: "iPhone 17 Pro Max", model: "iPhone18,2", width: 440, height: 956, scale: 3, safeTop: 62, safeBottom: 34, sideways: [20, 62, 20], cornerRadius: 55 },
  "iphone-16": { name: "iPhone 16", model: "iPhone17,3", width: 393, height: 852, scale: 3, safeTop: 59, safeBottom: 34, sideways: [0, 59, 21], cornerRadius: 55 },
  // Apple gives the sizes of both displays in pixels, for screenshots in the App Store. The safe area at the top without a navigation bar
  // and the one on the inner display held upright are guesses, and none of it is measured on Apple's simulator yet. Apple's name for it in code isn't known to us.
  "iphone-duo": {
    name: "iPhone Duo", model: "iPhoneDuo", width: 466, height: 678, scale: 3, safeTop: 28, safeBottom: 34, safeRight: 84, sideways: [28, 0, 21, 84], cornerRadius: 55, hinge: 180,
    inside: { width: 669, height: 951, safeTop: 62, safeBottom: 34, sideways: [28, 0, 34, 84] },
  },
  "iphone-se": { name: "iPhone SE", model: "iPhone14,6", width: 375, height: 667, scale: 2, safeTop: 20, safeBottom: 0, sideways: [0, 0, 0], cornerRadius: 0 },
  "ipad-11": { name: "iPad 11-inch", model: "iPad15,7", width: 820, height: 1180, scale: 2, safeTop: 24, safeBottom: 25, sideways: [24, 0, 25], cornerRadius: 18 },
  "ipad-pro-11": { name: "iPad Pro 11-inch", model: "iPad16,3", width: 834, height: 1210, scale: 2, safeTop: 24, safeBottom: 25, sideways: [24, 0, 25], cornerRadius: 30 },
};

/** With the look of iOS 27 an iPad's status bar is higher. */
export function forLook(device: Device, ios: string): Device {
  return isPad(device) && ios === "27" ? { ...device, safeTop: 32, safeBottom: 20, sideways: [32, 0, 20] } : device;
}

/** The device on its side. */
export function turned(device: Device): Device {
  const [safeTop, sides, safeBottom, right = sides] = device.sideways;
  return { ...device, width: device.height, height: device.width, safeTop, safeBottom, safeLeft: sides, safeRight: right };
}

/** A folding iPhone shows the display inside as soon as it opens. The angle at which Apple's does that isn't measured. */
export const isOpen = (hinge = 0) => hinge >= 10;

/** A folding iPhone at that angle, held upright. */
export function folded(device: Device, hinge: number): Device {
  return isOpen(hinge) && device.inside ? { ...device, safeLeft: 0, safeRight: 0, ...device.inside, hinge } : { ...device, hinge };
}

/** An app with only part of an iPad's screen, as in Split View. It keeps the full height. */
export function windowed(device: Device, width: number): Device {
  return width >= device.width ? device : { ...device, width, screen: { width: device.width, height: device.height } };
}

export const isPad = (device: Device) => Math.min(device.width, device.height) >= 700;
