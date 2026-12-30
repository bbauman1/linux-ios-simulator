#pragma once
// A key of a hardware keyboard: where it is on the keyboard (the numbers of the USB standard) and what it types.
#import <UIKit/UIKeyCommand.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UIKeyboardHIDUsage) {
  UIKeyboardHIDUsageKeyboardErrorRollOver = 1,
  UIKeyboardHIDUsageKeyboardA = 0x04, UIKeyboardHIDUsageKeyboardB = 0x05, UIKeyboardHIDUsageKeyboardC = 0x06, UIKeyboardHIDUsageKeyboardD = 0x07,
  UIKeyboardHIDUsageKeyboardE = 0x08, UIKeyboardHIDUsageKeyboardF = 0x09, UIKeyboardHIDUsageKeyboardG = 0x0A, UIKeyboardHIDUsageKeyboardH = 0x0B,
  UIKeyboardHIDUsageKeyboardI = 0x0C, UIKeyboardHIDUsageKeyboardJ = 0x0D, UIKeyboardHIDUsageKeyboardK = 0x0E, UIKeyboardHIDUsageKeyboardL = 0x0F,
  UIKeyboardHIDUsageKeyboardM = 0x10, UIKeyboardHIDUsageKeyboardN = 0x11, UIKeyboardHIDUsageKeyboardO = 0x12, UIKeyboardHIDUsageKeyboardP = 0x13,
  UIKeyboardHIDUsageKeyboardQ = 0x14, UIKeyboardHIDUsageKeyboardR = 0x15, UIKeyboardHIDUsageKeyboardS = 0x16, UIKeyboardHIDUsageKeyboardT = 0x17,
  UIKeyboardHIDUsageKeyboardU = 0x18, UIKeyboardHIDUsageKeyboardV = 0x19, UIKeyboardHIDUsageKeyboardW = 0x1A, UIKeyboardHIDUsageKeyboardX = 0x1B,
  UIKeyboardHIDUsageKeyboardY = 0x1C, UIKeyboardHIDUsageKeyboardZ = 0x1D, UIKeyboardHIDUsageKeyboard1 = 0x1E, UIKeyboardHIDUsageKeyboard2 = 0x1F,
  UIKeyboardHIDUsageKeyboard3 = 0x20, UIKeyboardHIDUsageKeyboard4 = 0x21, UIKeyboardHIDUsageKeyboard5 = 0x22, UIKeyboardHIDUsageKeyboard6 = 0x23,
  UIKeyboardHIDUsageKeyboard7 = 0x24, UIKeyboardHIDUsageKeyboard8 = 0x25, UIKeyboardHIDUsageKeyboard9 = 0x26, UIKeyboardHIDUsageKeyboard0 = 0x27,
  UIKeyboardHIDUsageKeyboardReturnOrEnter = 0x28, UIKeyboardHIDUsageKeyboardEscape = 0x29, UIKeyboardHIDUsageKeyboardDeleteOrBackspace = 0x2A, UIKeyboardHIDUsageKeyboardTab = 0x2B,
  UIKeyboardHIDUsageKeyboardSpacebar = 0x2C, UIKeyboardHIDUsageKeyboardHyphen = 0x2D, UIKeyboardHIDUsageKeyboardEqualSign = 0x2E, UIKeyboardHIDUsageKeyboardOpenBracket = 0x2F,
  UIKeyboardHIDUsageKeyboardCloseBracket = 0x30, UIKeyboardHIDUsageKeyboardBackslash = 0x31, UIKeyboardHIDUsageKeyboardNonUSPound = 0x32, UIKeyboardHIDUsageKeyboardSemicolon = 0x33,
  UIKeyboardHIDUsageKeyboardQuote = 0x34, UIKeyboardHIDUsageKeyboardGraveAccentAndTilde = 0x35, UIKeyboardHIDUsageKeyboardComma = 0x36, UIKeyboardHIDUsageKeyboardPeriod = 0x37,
  UIKeyboardHIDUsageKeyboardSlash = 0x38, UIKeyboardHIDUsageKeyboardCapsLock = 0x39, UIKeyboardHIDUsageKeyboardF1 = 0x3A, UIKeyboardHIDUsageKeyboardF2 = 0x3B,
  UIKeyboardHIDUsageKeyboardF3 = 0x3C, UIKeyboardHIDUsageKeyboardF4 = 0x3D, UIKeyboardHIDUsageKeyboardF5 = 0x3E, UIKeyboardHIDUsageKeyboardF6 = 0x3F,
  UIKeyboardHIDUsageKeyboardF7 = 0x40, UIKeyboardHIDUsageKeyboardF8 = 0x41, UIKeyboardHIDUsageKeyboardF9 = 0x42, UIKeyboardHIDUsageKeyboardF10 = 0x43,
  UIKeyboardHIDUsageKeyboardF11 = 0x44, UIKeyboardHIDUsageKeyboardF12 = 0x45, UIKeyboardHIDUsageKeyboardPrintScreen = 0x46, UIKeyboardHIDUsageKeyboardScrollLock = 0x47,
  UIKeyboardHIDUsageKeyboardPause = 0x48, UIKeyboardHIDUsageKeyboardInsert = 0x49, UIKeyboardHIDUsageKeyboardHome = 0x4A, UIKeyboardHIDUsageKeyboardPageUp = 0x4B,
  UIKeyboardHIDUsageKeyboardDeleteForward = 0x4C, UIKeyboardHIDUsageKeyboardEnd = 0x4D, UIKeyboardHIDUsageKeyboardPageDown = 0x4E, UIKeyboardHIDUsageKeyboardRightArrow = 0x4F,
  UIKeyboardHIDUsageKeyboardLeftArrow = 0x50, UIKeyboardHIDUsageKeyboardDownArrow = 0x51, UIKeyboardHIDUsageKeyboardUpArrow = 0x52, UIKeyboardHIDUsageKeypadNumLock = 0x53,
  UIKeyboardHIDUsageKeypadSlash = 0x54, UIKeyboardHIDUsageKeypadAsterisk = 0x55, UIKeyboardHIDUsageKeypadHyphen = 0x56, UIKeyboardHIDUsageKeypadPlus = 0x57,
  UIKeyboardHIDUsageKeypadEnter = 0x58, UIKeyboardHIDUsageKeypad1 = 0x59, UIKeyboardHIDUsageKeypad2 = 0x5A, UIKeyboardHIDUsageKeypad3 = 0x5B,
  UIKeyboardHIDUsageKeypad4 = 0x5C, UIKeyboardHIDUsageKeypad5 = 0x5D, UIKeyboardHIDUsageKeypad6 = 0x5E, UIKeyboardHIDUsageKeypad7 = 0x5F,
  UIKeyboardHIDUsageKeypad8 = 0x60, UIKeyboardHIDUsageKeypad9 = 0x61, UIKeyboardHIDUsageKeypad0 = 0x62, UIKeyboardHIDUsageKeypadPeriod = 0x63,
  UIKeyboardHIDUsageKeyboardF13 = 0x68, UIKeyboardHIDUsageKeyboardF14 = 0x69, UIKeyboardHIDUsageKeyboardF15 = 0x6A, UIKeyboardHIDUsageKeyboardF16 = 0x6B,
  UIKeyboardHIDUsageKeyboardF17 = 0x6C, UIKeyboardHIDUsageKeyboardF18 = 0x6D, UIKeyboardHIDUsageKeyboardF19 = 0x6E, UIKeyboardHIDUsageKeyboardF20 = 0x6F,
  UIKeyboardHIDUsageKeyboardF21 = 0x70, UIKeyboardHIDUsageKeyboardF22 = 0x71, UIKeyboardHIDUsageKeyboardF23 = 0x72, UIKeyboardHIDUsageKeyboardF24 = 0x73,
  UIKeyboardHIDUsageKeyboardLeftControl = 0xE0, UIKeyboardHIDUsageKeyboardLeftShift = 0xE1, UIKeyboardHIDUsageKeyboardLeftAlt = 0xE2, UIKeyboardHIDUsageKeyboardLeftGUI = 0xE3,
  UIKeyboardHIDUsageKeyboardRightControl = 0xE4, UIKeyboardHIDUsageKeyboardRightShift = 0xE5, UIKeyboardHIDUsageKeyboardRightAlt = 0xE6, UIKeyboardHIDUsageKeyboardRightGUI = 0xE7,
};
@interface UIKey : NSObject <NSCopying>
@property(nonatomic, readonly) NSString *characters, *charactersIgnoringModifiers;
@property(nonatomic, readonly) UIKeyModifierFlags modifierFlags;
@property(nonatomic, readonly) UIKeyboardHIDUsage keyCode;
@end
NS_ASSUME_NONNULL_END
