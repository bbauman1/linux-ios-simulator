export interface Device {
  name: string;
  /** Points. */
  width: number;
  height: number;
  scale: number;
  safeTop: number;
  safeBottom: number;
  cornerRadius: number;
}

export const devices: Record<string, Device> = {
  "iphone-17": { name: "iPhone 17", width: 402, height: 874, scale: 3, safeTop: 62, safeBottom: 34, cornerRadius: 55 },
  "iphone-17-pro-max": { name: "iPhone 17 Pro Max", width: 440, height: 956, scale: 3, safeTop: 62, safeBottom: 34, cornerRadius: 55 },
  "iphone-16": { name: "iPhone 16", width: 393, height: 852, scale: 3, safeTop: 59, safeBottom: 34, cornerRadius: 55 },
  "iphone-se": { name: "iPhone SE", width: 375, height: 667, scale: 2, safeTop: 20, safeBottom: 0, cornerRadius: 0 },
  "ipad-11": { name: "iPad 11-inch", width: 820, height: 1180, scale: 2, safeTop: 24, safeBottom: 20, cornerRadius: 18 },
};
