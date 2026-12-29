# Nib loader

`UINib`, `UIStoryboard`, `UIStoryboardSegue` and the coder that `initWithCoder:` receives, in Objective-C. Reads the format in
[`contracts/compiled-nibs.md`](../../../contracts/compiled-nibs.md).

It is meant to move into `uikit/`. When it does:

- Delete `SIMNibHooks.m` and the two categories at the end of `UINib.h`. `UIView` and `UIViewController` should implement
  `initWithCoder:` themselves: set the object up without calling an app's `initWithFrame:` or `init`, then call `SIMNibDecode`.
- `-[UIViewController loadView]` should call `SIMNibLoadView` first.
- App launch should read `UISceneStoryboardFile` and `UIMainStoryboardFile`.

What UIKit does not have yet is logged once, with the prefix `[nib]`, and skipped. Tables, navigation, presentation and images go
through the public UIKit methods as soon as those exist, and have not been tested. Static table sections, button configurations,
attributed strings and symbol configurations are compiled but not loaded yet. Size classes are taken from the screen at load time.
