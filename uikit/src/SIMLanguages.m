// Which of an app's languages fits the phone's. GNUstep only takes one that is spelled the same, so an app with "en" on a phone set to "en-US" got
// the first language in its folder.
#ifndef _GNU_SOURCE
#define _GNU_SOURCE  // dladdr
#endif
#import "UIKitPrivate.h"
#import <dlfcn.h>
#import <objc/runtime.h>

// GNUstep looks for its tables (names of languages, short names of time zones) in the folder it was built for. In a download that folder
// doesn't exist, and a phone's language was "English" instead of "en". So tell it where its library is now.
// Called before anything here asks GNUstep for a language or a time zone.
void SIMFindGNUstep(void) {
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    @autoreleasepool {
      Dl_info library;
      if ([NSBundle bundleForLibrary:@"gnustep-base"] || !dladdr((void *)GNUstepConfig, &library) || !library.dli_fname) return;
      NSString *folder = [@(library.dli_fname).stringByStandardizingPath.stringByDeletingLastPathComponent stringByAppendingPathComponent:@"GNUstep"];
      if (![NSFileManager.defaultManager fileExistsAtPath:[folder stringByAppendingPathComponent:@"Libraries/gnustep-base"]]) return;
      NSMutableDictionary *settings = GNUstepConfig(nil);
      settings[@"GNUSTEP_SYSTEM_LIBRARY"] = folder;
      GNUstepConfig(settings);
    }
  });
}

// Language, script and region in lower case, such as "zh", "hans", "". Chinese has two scripts, which a region implies.
static NSArray<NSString *> *Parts(NSString *code) {
  static NSDictionary *old, *traditional;
  if (!old) old = @{@"english" : @"en", @"french" : @"fr", @"german" : @"de", @"italian" : @"it", @"japanese" : @"ja", @"spanish" : @"es", @"dutch" : @"nl"};
  if (!traditional) traditional = @{@"tw" : @1, @"hk" : @1, @"mo" : @1};
  NSArray<NSString *> *all = [[code.lowercaseString stringByReplacingOccurrencesOfString:@"_" withString:@"-"] componentsSeparatedByString:@"-"];
  NSString *language = old[all[0]] ?: all[0], *script = @"", *region = @"";
  if ([language isEqual:@"no"]) language = @"nb";
  for (NSUInteger i = 1; i < all.count; i++) {
    if (all[i].length == 4) script = all[i];
    else if (all[i].length == 2 || all[i].length == 3) region = all[i];
  }
  if ([language isEqual:@"zh"] && !script.length) script = traditional[region] ? @"hant" : @"hans";
  return @[ language, script, region ];
}
// The best for one wanted language, or nil: the same, then the one without a region, then one of another region.
static NSString *Match(NSArray<NSString *> *all, NSString *wanted) {
  NSArray<NSString *> *w = Parts(wanted);
  NSString *best = nil;
  int most = 0;
  for (NSString *l in all) {
    NSArray<NSString *> *p = Parts(l);
    if (![p[0] isEqual:w[0]] || (p[1].length && w[1].length && ![p[1] isEqual:w[1]])) continue;
    int points = [p[2] isEqual:w[2]] ? 3 : !p[2].length ? 2 : 1;
    if (points > most) { most = points; best = l; }
  }
  return best;
}

// Never made. Its methods take the place of NSBundle's, which a category can't do once an app has used the class.
@interface SIMBundleLanguages : NSBundle @end
@implementation SIMBundleLanguages
+ (NSArray<NSString *> *)preferredLocalizationsFromArray:(NSArray<NSString *> *)all { return [self preferredLocalizationsFromArray:all forPreferences:NSLocale.preferredLanguages]; }
+ (NSArray<NSString *> *)preferredLocalizationsFromArray:(NSArray<NSString *> *)all forPreferences:(NSArray<NSString *> *)wanted {
  for (NSString *w in wanted ?: NSLocale.preferredLanguages) {
    NSString *l = Match(all, w);
    if (l) return @[ l ];
  }
  return all.count ? @[ all[0] ] : @[];
}
- (NSArray<NSString *> *)preferredLocalizations {
  NSMutableArray<NSString *> *all = [self.localizations mutableCopy], *wanted = [NSLocale.preferredLanguages mutableCopy] ?: [NSMutableArray new];
  BOOL base = [all containsObject:@"Base"];
  [all removeObject:@"Base"];
  // Without any of the phone's languages an app runs in the one it was written in.
  NSString *own = self.infoDictionary[@"CFBundleDevelopmentRegion"];
  // The Base folder is in that language. An English app with only Arabic beside Base was Arabic.
  if (base && all.count && [own isKindOfClass:NSString.class] && own.length && !Match(all, own)) [all insertObject:own atIndex:0];
  if ([own isKindOfClass:NSString.class] && own.length) [wanted addObject:own];
  if (all.count) return [NSBundle preferredLocalizationsFromArray:all forPreferences:wanted];
  return [own isKindOfClass:NSString.class] && own.length ? @[ own ] : @[];
}
@end
__attribute__((constructor)) static void FindLanguages(void) {
  SIMFindGNUstep();
  Class own = SIMBundleLanguages.class, all = NSBundle.class;
  for (NSString *name in @[ @"preferredLocalizationsFromArray:", @"preferredLocalizationsFromArray:forPreferences:" ])
    method_setImplementation(class_getClassMethod(all, NSSelectorFromString(name)), method_getImplementation(class_getClassMethod(own, NSSelectorFromString(name))));
  method_setImplementation(class_getInstanceMethod(all, @selector(preferredLocalizations)), method_getImplementation(class_getInstanceMethod(own, @selector(preferredLocalizations))));
}
