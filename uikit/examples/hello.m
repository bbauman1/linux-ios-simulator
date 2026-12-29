// test-apps/01-hello-uikit in Objective-C, as an ordinary app.
#include "HelloApp.h"
int main(int argc, char **argv) {
  @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass([AppDelegate class])); }
}
