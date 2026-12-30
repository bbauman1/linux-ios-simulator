#import "UIKitPrivate.h"
#import <UIKit/UIDocument.h>
#import <Foundation/NSFileWrapper.h>
NSNotificationName const UIDocumentStateChangedNotification = @"UIDocumentStateChangedNotification";
// The type of a file name's extension, or the extension of a type: the app's own types first, then common ones.
NSString *SIMFileType(NSString *k, BOOL back) {
  if (!k.length) return nil;
  if (!back) k = k.lowercaseString;
  for (NSString *list in @[ @"UTExportedTypeDeclarations", @"UTImportedTypeDeclarations" ])
    for (NSDictionary *t in [NSBundle.mainBundle objectForInfoDictionaryKey:list]) {
      id e = t[@"UTTypeTagSpecification"][@"public.filename-extension"];
      NSArray *all = [e isKindOfClass:[NSArray class]] ? e : e ? @[ e ] : @[];
      if (back ? [t[@"UTTypeIdentifier"] isEqual:k] : [all containsObject:k]) return back ? all.firstObject : t[@"UTTypeIdentifier"];
    }
  static NSArray *known;
  if (!known) known = @[ @[ @"txt", @"public.plain-text" ], @[ @"text", @"public.plain-text" ], @[ @"json", @"public.json" ], @[ @"xml", @"public.xml" ], @[ @"html", @"public.html" ], @[ @"htm", @"public.html" ],
    @[ @"md", @"net.daringfireball.markdown" ], @[ @"csv", @"public.comma-separated-values-text" ], @[ @"rtf", @"public.rtf" ], @[ @"rtfd", @"com.apple.rtfd" ], @[ @"pdf", @"com.adobe.pdf" ], @[ @"plist", @"com.apple.property-list" ],
    @[ @"jpeg", @"public.jpeg" ], @[ @"jpg", @"public.jpeg" ], @[ @"png", @"public.png" ], @[ @"gif", @"com.compuserve.gif" ], @[ @"heic", @"public.heic" ], @[ @"zip", @"public.zip-archive" ],
    @[ @"mp3", @"public.mp3" ], @[ @"mp4", @"public.mpeg-4" ], @[ @"mov", @"com.apple.quicktime-movie" ], @[ @"swift", @"public.swift-source" ] ];
  for (NSArray *p in known) if ([p[back] isEqualToString:k]) return p[!back];
  return back ? nil : @"public.data";
}
@implementation UIDocument {
  NSURL *_url; NSUndoManager *_undo;
  dispatch_queue_t _files;
  // Every state that undo and redo can reach, by number, which of them is current, and which the file has.
  NSMutableArray<NSNumber *> *_states; NSUInteger _at; NSInteger _saved, _made;
  NSUInteger _wait;
  UIDocumentState _state;
}
@synthesize fileModificationDate = _fileModificationDate;
- (instancetype)initWithFileURL:(NSURL *)u {
  if ((self = [super init])) {
    _url = u; _state = UIDocumentStateClosed; _states = [NSMutableArray arrayWithObject:@0];
    _files = dispatch_queue_create("UIDocument File Access", DISPATCH_QUEUE_SERIAL);
    for (NSString *n in @[ UIApplicationWillResignActiveNotification, UIApplicationDidEnterBackgroundNotification, UIApplicationWillTerminateNotification ])
      [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(simLeaving) name:n object:nil];
  }
  return self;
}
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }
- (NSURL *)fileURL { return _url; }
- (NSString *)localizedName { return _url.lastPathComponent.stringByDeletingPathExtension; }
- (NSString *)fileType { return SIMFileType(_url.pathExtension, NO); }
- (NSString *)savingFileType { return self.fileType; }
- (NSString *)fileNameExtensionForType:(NSString *)t saveOperation:(UIDocumentSaveOperation)o { return ([t isEqualToString:self.fileType] ? nil : SIMFileType(t, YES)) ?: _url.pathExtension ?: @""; }
- (UIDocumentState)documentState { return _state; }
- (NSProgress *)progress { return nil; }  // files are never fetched from elsewhere
- (void)simState:(UIDocumentState)s {
  if (s == _state) return;
  _state = s;
  [NSNotificationCenter.defaultCenter postNotificationName:UIDocumentStateChangedNotification object:self];
}

#pragma mark Changes
- (NSUndoManager *)undoManager { if (!_undo) self.undoManager = [NSUndoManager new]; return _undo; }
- (void)setUndoManager:(NSUndoManager *)m {
  NSNotificationCenter *c = NSNotificationCenter.defaultCenter;
  for (NSString *n in @[ NSUndoManagerWillCloseUndoGroupNotification, NSUndoManagerDidUndoChangeNotification, NSUndoManagerDidRedoChangeNotification ]) {
    if (_undo) [c removeObserver:self name:n object:_undo];
    if (m) [c addObserver:self selector:@selector(simUndoChanged:) name:n object:m];
  }
  _undo = m;
}
- (void)simUndoChanged:(NSNotification *)n {
  // What closes while undoing is the step back, which has a notification of its own.
  if ([n.name isEqualToString:NSUndoManagerWillCloseUndoGroupNotification] && (_undo.isUndoing || _undo.isRedoing || _undo.groupingLevel > 1)) return;
  [self updateChangeCount:[n.name isEqualToString:NSUndoManagerDidUndoChangeNotification] ? UIDocumentChangeUndone : [n.name isEqualToString:NSUndoManagerDidRedoChangeNotification] ? UIDocumentChangeRedone : UIDocumentChangeDone];
}
- (BOOL)hasUnsavedChanges { return _states[_at].integerValue != _saved; }
- (void)simSaved { _saved = _states[_at].integerValue; SIMEndTypingSteps(); }
- (void)updateChangeCount:(UIDocumentChangeKind)k {
  switch (k) {
    case UIDocumentChangeCleared: [self simSaved]; return;
    case UIDocumentChangeUndone: if (_at) _at--; else [_states insertObject:@(++_made) atIndex:0]; break;
    case UIDocumentChangeRedone: if (++_at == _states.count) [_states addObject:@(++_made)]; break;
    case UIDocumentChangeDone:  // what was undone can't come back
      [_states removeObjectsInRange:NSMakeRange(_at + 1, _states.count - _at - 1)];
      [_states addObject:@(++_made)]; _at++;
  }
  if (self.hasUnsavedChanges) [self simSaveSoon];
}
- (id)changeCountTokenForSaveOperation:(UIDocumentSaveOperation)o { return _states[_at]; }
- (void)updateChangeCountWithToken:(id)t forSaveOperation:(UIDocumentSaveOperation)o { if ([t isKindOfClass:[NSNumber class]]) _saved = [t integerValue]; if (self.hasUnsavedChanges) [self simSaveSoon]; }
// The delay is from memory.
- (void)simSaveSoon {
  NSUInteger turn = ++_wait;
  __weak UIDocument *me = self;
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ UIDocument *d = me; if (d && d->_wait == turn) [d simAutosave]; });
}
- (void)simAutosave { if (!(_state & UIDocumentStateClosed) && self.hasUnsavedChanges) [self autosaveWithCompletionHandler:nil]; }
- (void)simLeaving { [self simAutosave]; }
- (void)disableEditing {}
- (void)enableEditing {}

#pragma mark Reading
- (void)performAsynchronousFileAccessUsingBlock:(void (^)(void))b { dispatch_async(_files, b); }
- (BOOL)loadFromContents:(id)c ofType:(NSString *)t error:(NSError **)e { return YES; }
- (id)contentsForType:(NSString *)t error:(NSError **)e { return nil; }
- (BOOL)readFromURL:(NSURL *)u error:(NSError **)e {
  BOOL folder = NO;
  if (![NSFileManager.defaultManager fileExistsAtPath:u.path isDirectory:&folder]) {
    if (e) *e = [NSError errorWithDomain:NSCocoaErrorDomain code:NSFileReadNoSuchFileError userInfo:@{NSURLErrorKey : u, NSFilePathErrorKey : u.path}];
    return NO;
  }
  id c = folder ? (id)[[NSFileWrapper alloc] initWithPath:u.path] : (id)[NSData dataWithContentsOfFile:u.path];
  if (!c) {
    if (e) *e = [NSError errorWithDomain:NSCocoaErrorDomain code:NSFileReadUnknownError userInfo:@{NSURLErrorKey : u, NSFilePathErrorKey : u.path}];
    return NO;
  }
  NSDate *d = [NSFileManager.defaultManager attributesOfItemAtPath:u.path error:NULL].fileModificationDate;
  __block BOOL ok = NO;
  __block NSError *failed;
  dispatch_block_t load = ^{ NSError *x; ok = [self loadFromContents:c ofType:self.fileType error:&x]; failed = x; if (ok) self.fileModificationDate = d; };
  if (NSThread.isMainThread) load(); else dispatch_sync(dispatch_get_main_queue(), load);
  if (!ok && e) *e = failed;
  return ok;
}
- (void)simRead:(NSURL *)u done:(void (^)(BOOL))done {
  [self performAsynchronousFileAccessUsingBlock:^{
    NSError *x;
    BOOL ok = [self readFromURL:u error:&x];
    dispatch_async(dispatch_get_main_queue(), ^{ if (!ok) [self handleError:x ?: [NSError errorWithDomain:NSCocoaErrorDomain code:NSFileReadUnknownError userInfo:nil] userInteractionPermitted:YES]; done(ok); });
  }];
}
- (void)openWithCompletionHandler:(void (^)(BOOL))done {
  [self simRead:_url done:^(BOOL ok) {
    if (ok) { [self simSaved]; [self->_undo removeAllActions]; [self simState:UIDocumentStateNormal]; }
    if (done) done(ok);
  }];
}
- (void)revertToContentsOfURL:(NSURL *)u completionHandler:(void (^)(BOOL))done {
  [self disableEditing];
  [self simState:_state | UIDocumentStateEditingDisabled];
  [self simRead:u done:^(BOOL ok) {
    if (ok) { [self simSaved]; [self->_undo removeAllActions]; }
    [self simState:self->_state & ~UIDocumentStateEditingDisabled];
    [self enableEditing];
    if (done) done(ok);
  }];
}

#pragma mark Writing
- (NSDictionary *)fileAttributesToWriteToURL:(NSURL *)u forSaveOperation:(UIDocumentSaveOperation)o error:(NSError **)e { return @{}; }
- (BOOL)writeContents:(id)c toURL:(NSURL *)u forSaveOperation:(UIDocumentSaveOperation)o originalContentsURL:(NSURL *)was error:(NSError **)e {
  if ([c isKindOfClass:[NSData class]]) return [c writeToFile:u.path options:NSDataWritingAtomic error:e];
  if ([c isKindOfClass:[NSFileWrapper class]] && [c writeToFile:u.path atomically:YES updateFilenames:NO]) return YES;
  if (e) *e = [NSError errorWithDomain:NSCocoaErrorDomain code:NSFileWriteUnknownError userInfo:@{NSURLErrorKey : u}];
  return NO;
}
- (BOOL)writeContents:(id)c andAttributes:(NSDictionary *)a safelyToURL:(NSURL *)u forSaveOperation:(UIDocumentSaveOperation)o error:(NSError **)e {
  if (![self writeContents:c toURL:u forSaveOperation:o originalContentsURL:_url error:e]) return NO;
  if (a.count) [NSFileManager.defaultManager setAttributes:a ofItemAtPath:u.path error:NULL];
  return YES;
}
- (void)saveToURL:(NSURL *)u forSaveOperation:(UIDocumentSaveOperation)o completionHandler:(void (^)(BOOL))done {
  NSError *x;
  id c = [self contentsForType:self.savingFileType ?: @"public.data" error:&x];
  void (^finish)(BOOL, NSError *) = ^(BOOL ok, NSError *x) {
    if (!ok) {
      [self simState:self->_state | UIDocumentStateSavingError];
      [self handleError:x ?: [NSError errorWithDomain:NSCocoaErrorDomain code:NSFileWriteUnknownError userInfo:nil] userInteractionPermitted:YES];
    }
    if (done) done(ok);
  };
  if (!c) { dispatch_async(dispatch_get_main_queue(), ^{ finish(NO, x); }); return; }
  id token = [self changeCountTokenForSaveOperation:o];
  SIMEndTypingSteps();
  NSDictionary *a = [self fileAttributesToWriteToURL:u forSaveOperation:o error:NULL];
  [self performAsynchronousFileAccessUsingBlock:^{
    NSError *x;
    BOOL ok = [self writeContents:c andAttributes:a safelyToURL:u forSaveOperation:o error:&x];
    NSDate *d = [NSFileManager.defaultManager attributesOfItemAtPath:u.path error:NULL].fileModificationDate;
    dispatch_async(dispatch_get_main_queue(), ^{
      if (ok) {
        self->_url = u;
        self.fileModificationDate = d;
        [self updateChangeCountWithToken:token forSaveOperation:o];
        [self simState:self->_state & ~(UIDocumentStateSavingError | (o == UIDocumentSaveForCreating ? UIDocumentStateClosed : 0))];
      }
      finish(ok, x);
    });
  }];
}
- (void)autosaveWithCompletionHandler:(void (^)(BOOL))done {
  if (!self.hasUnsavedChanges) { if (done) dispatch_async(dispatch_get_main_queue(), ^{ done(YES); }); return; }
  [self saveToURL:_url forSaveOperation:UIDocumentSaveForOverwriting completionHandler:done];
}
- (void)closeWithCompletionHandler:(void (^)(BOOL))done {
  [self autosaveWithCompletionHandler:^(BOOL ok) { if (ok) [self simState:UIDocumentStateClosed]; if (done) done(ok); }];
}

#pragma mark Errors
- (void)handleError:(NSError *)e userInteractionPermitted:(BOOL)p { NSLog(@"UIDocument: %@", e.localizedDescription); [self finishedHandlingError:e recovered:NO]; }
- (void)finishedHandlingError:(NSError *)e recovered:(BOOL)r {}
- (void)userInteractionNoLongerPermittedForError:(NSError *)e {}
@end
