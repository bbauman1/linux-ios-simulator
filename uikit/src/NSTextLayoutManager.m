// TextKit 2 on top of NSLayoutManager. A text layout manager lays out its own copy of the text, because the content
// storage's delegate may show other text for a paragraph, and because rendering attributes belong to one layout only.
#import "UIKitPrivate.h"
#import "SIMBridge.h"
#import <objc/runtime.h>

@interface NSTextLayoutManager (SIMPrivate)
- (void)simDropFragments;
- (NSLayoutManager *)simLayout;
- (nullable NSTextAttachmentViewProvider *)simProviderAt:(NSUInteger)index;
@end
@interface NSTextLineFragment (SIMPrivate)
- (instancetype)initShared:(NSAttributedString *)s range:(NSRange)r;
@end
@interface NSTextContentStorage (SIMPrivate)
- (NSTextParagraph *)simParagraph:(NSRange)range;
@end

#pragma mark Places and ranges
@interface SIMTextPlace : NSObject <NSTextLocation> { @public NSUInteger _i; }
@end
@implementation SIMTextPlace
- (NSComparisonResult)compare:(SIMTextPlace *)o { return _i < o->_i ? NSOrderedAscending : _i > o->_i ? NSOrderedDescending : NSOrderedSame; }
- (BOOL)isEqual:(id)o { return [o isKindOfClass:SIMTextPlace.class] && ((SIMTextPlace *)o)->_i == _i; }
- (NSUInteger)hash { return _i; }
- (NSString *)description { return [NSString stringWithFormat:@"%lu", (unsigned long)_i]; }
@end
static id<NSTextLocation> Place(NSUInteger i) { SIMTextPlace *p = [SIMTextPlace new]; p->_i = i; return p; }
static NSUInteger At(id<NSTextLocation> l) { return [l isKindOfClass:SIMTextPlace.class] ? ((SIMTextPlace *)l)->_i : 0; }
static NSTextRange *Wrap(NSRange r) { return [[NSTextRange alloc] initWithLocation:Place(r.location) endLocation:Place(NSMaxRange(r))]; }
static NSRange Plain(NSTextRange *r) { return r ? NSMakeRange(At(r.location), At(r.endLocation) - At(r.location)) : NSMakeRange(0, 0); }

@implementation NSTextRange
- (instancetype)initWithLocation:(id<NSTextLocation>)a endLocation:(id<NSTextLocation>)b {
  if (b && [a compare:b] == NSOrderedDescending) return nil;
  if ((self = [super init])) { _location = a; _endLocation = b ?: a; }
  return self;
}
- (instancetype)initWithLocation:(id<NSTextLocation>)a { return [self initWithLocation:a endLocation:nil]; }
- (BOOL)isEmpty { return [_location compare:_endLocation] == NSOrderedSame; }
- (BOOL)isEqualToTextRange:(NSTextRange *)r { return [_location compare:r.location] == NSOrderedSame && [_endLocation compare:r.endLocation] == NSOrderedSame; }
- (BOOL)isEqual:(id)o { return [o isKindOfClass:NSTextRange.class] && [self isEqualToTextRange:o]; }
- (NSUInteger)hash { return [(id)_location hash] * 31 + [(id)_endLocation hash]; }
- (BOOL)containsLocation:(id<NSTextLocation>)l { return [_location compare:l] != NSOrderedDescending && [l compare:_endLocation] == NSOrderedAscending; }
- (BOOL)containsRange:(NSTextRange *)r { return [_location compare:r.location] != NSOrderedDescending && [r.endLocation compare:_endLocation] != NSOrderedDescending; }
- (BOOL)intersectsWithTextRange:(NSTextRange *)r { return [_location compare:r.endLocation] == NSOrderedAscending && [r.location compare:_endLocation] == NSOrderedAscending; }
- (instancetype)textRangeByIntersectingWithTextRange:(NSTextRange *)r {
  if (![self intersectsWithTextRange:r]) return nil;
  return [[NSTextRange alloc] initWithLocation:[_location compare:r.location] == NSOrderedAscending ? r.location : _location
                                   endLocation:[_endLocation compare:r.endLocation] == NSOrderedAscending ? _endLocation : r.endLocation];
}
- (instancetype)textRangeByFormingUnionWithTextRange:(NSTextRange *)r {
  return [[NSTextRange alloc] initWithLocation:[_location compare:r.location] == NSOrderedAscending ? _location : r.location
                                   endLocation:[_endLocation compare:r.endLocation] == NSOrderedAscending ? r.endLocation : _endLocation];
}
- (NSString *)description { return [NSString stringWithFormat:@"%@...%@", _location, _endLocation]; }
@end

#pragma mark Elements
@implementation NSTextElement
- (instancetype)initWithTextContentManager:(NSTextContentManager *)m { if ((self = [super init])) _textContentManager = m; return self; }
@end
@implementation NSTextParagraph
- (instancetype)initWithAttributedString:(NSAttributedString *)s { if ((self = [super initWithTextContentManager:nil])) _attributedString = [s copy] ?: [[NSAttributedString alloc] initWithString:@""]; return self; }
- (NSUInteger)simBreak {
  NSUInteger end = 0, all = 0;
  [_attributedString.string getParagraphStart:NULL end:&all contentsEnd:&end forRange:NSMakeRange(0, 0)];
  return all == _attributedString.length ? all - end : 0;
}
- (NSTextRange *)paragraphContentRange { if (!self.elementRange) return nil; NSRange r = Plain(self.elementRange); r.length -= MIN(r.length, [self simBreak]); return Wrap(r); }
- (NSTextRange *)paragraphSeparatorRange { if (!self.elementRange) return nil; NSRange r = Plain(self.elementRange); NSUInteger n = MIN(r.length, [self simBreak]); return Wrap(NSMakeRange(NSMaxRange(r) - n, n)); }
@end

#pragma mark Content
@interface NSTextLayoutManager ()
@property(nullable, nonatomic, weak) NSTextContentManager *textContentManager;
- (void)simContentChanged;
@end
@implementation NSTextContentManager { NSMutableArray<NSTextLayoutManager *> *_managers; int _transactions; }
- (instancetype)init { if ((self = [super init])) { _managers = [NSMutableArray new]; _automaticallySynchronizesTextLayoutManagers = _automaticallySynchronizesToBackingStore = YES; } return self; }
- (NSArray *)textLayoutManagers { return [_managers copy]; }
- (void)addTextLayoutManager:(NSTextLayoutManager *)m {
  if ([_managers containsObject:m]) return;
  [m.textContentManager removeTextLayoutManager:m];
  [_managers addObject:m];
  m.textContentManager = self;
  if (!_primaryTextLayoutManager) _primaryTextLayoutManager = m;
  [m simContentChanged];
}
- (void)removeTextLayoutManager:(NSTextLayoutManager *)m {
  if (![_managers containsObject:m]) return;
  [_managers removeObject:m];
  m.textContentManager = nil;
  if (_primaryTextLayoutManager == m) _primaryTextLayoutManager = _managers.firstObject;
  [m simContentChanged];
}
- (NSTextRange *)documentRange { return Wrap(NSMakeRange(0, 0)); }
- (id<NSTextLocation>)locationFromLocation:(id<NSTextLocation>)l withOffset:(NSInteger)d {
  NSInteger i = (NSInteger)At(l) + d;
  return i < 0 || (NSUInteger)i > At(self.documentRange.endLocation) ? nil : Place((NSUInteger)i);
}
- (NSInteger)offsetFromLocation:(id<NSTextLocation>)a toLocation:(id<NSTextLocation>)b { return (NSInteger)At(b) - (NSInteger)At(a); }
- (id<NSTextLocation>)enumerateTextElementsFromLocation:(id<NSTextLocation>)l options:(NSTextContentManagerEnumerationOptions)o usingBlock:(BOOL (NS_NOESCAPE ^)(NSTextElement *))block { return nil; }
- (void)replaceContentsInRange:(NSTextRange *)r withTextElements:(NSArray<NSTextElement *> *)elements {}
- (void)synchronizeToBackingStore:(void (^)(NSError *))done { if (done) done(nil); }
- (NSArray *)textElementsForRange:(NSTextRange *)r {
  NSMutableArray *a = [NSMutableArray new];
  [self enumerateTextElementsFromLocation:r.location options:0 usingBlock:^(NSTextElement *e) {
    if ([e.elementRange.location compare:r.endLocation] != NSOrderedAscending && !(r.isEmpty && !a.count)) return NO;
    [a addObject:e];
    return YES;
  }];
  return a;
}
- (BOOL)hasEditingTransaction { return _transactions > 0; }
- (void)performEditingTransactionUsingBlock:(void (NS_NOESCAPE ^)(void))block {
  _transactions++;
  [self simBegin];
  @try { block(); } @finally { [self simEnd]; _transactions--; }
}
- (void)simBegin {}
- (void)simEnd {}
@end

// Hears of edits to the text storage.
@interface SIMTextWatcher : NSLayoutManager
@property(nonatomic, weak) NSTextContentStorage *owner;
@end
@implementation SIMTextWatcher
- (void)simStorageChanged { [super simStorageChanged]; for (NSTextLayoutManager *m in _owner.textLayoutManagers) [m simContentChanged]; }
@end
@implementation NSTextContentStorage { NSTextStorage *_text; SIMTextWatcher *_watcher; }
@dynamic delegate;
- (instancetype)init {
  if ((self = [super init])) { _watcher = [SIMTextWatcher new]; _watcher.owner = self; self.textStorage = [NSTextStorage new]; }
  return self;
}
- (void)dealloc { [_text removeLayoutManager:_watcher]; }
- (NSTextStorage *)textStorage { return _text; }
- (void)setTextStorage:(NSTextStorage *)s {
  if (s == _text) return;
  [_text removeLayoutManager:_watcher];
  _text = s;
  [s addLayoutManager:_watcher];
}
- (NSAttributedString *)attributedString { return _text ? [[NSAttributedString alloc] initWithAttributedString:_text] : nil; }
- (void)setAttributedString:(NSAttributedString *)s { if (!_text) self.textStorage = [NSTextStorage new]; [_text setAttributedString:s ?: [[NSAttributedString alloc] initWithString:@""]]; }
- (void)replaceContentsInRange:(NSTextRange *)r withTextElements:(NSArray<NSTextElement *> *)elements {
  NSMutableAttributedString *s = [NSMutableAttributedString new];
  for (NSTextElement *e in elements) if ([e isKindOfClass:[NSTextParagraph class]]) [s appendAttributedString:[(NSTextParagraph *)e attributedString]];
  NSUInteger from = At(r.location);
  [_text replaceCharactersInRange:NSMakeRange(from, At(r.endLocation) - from) withAttributedString:s];
}
- (void)simBegin { [_text beginEditing]; }
- (void)simEnd { [_text endEditing]; }
- (NSTextRange *)documentRange { return Wrap(NSMakeRange(0, _text.length)); }
- (NSTextParagraph *)simParagraph:(NSRange)r {
  NSTextParagraph *p = nil;
  if ([self.delegate respondsToSelector:@selector(textContentStorage:textParagraphWithRange:)]) p = [self.delegate textContentStorage:self textParagraphWithRange:r];
  if (p && p.attributedString.length != r.length) {
    NSLog(@"[UIKit] A paragraph of %lu characters can't stand for one of %lu here, so the text itself is shown.", (unsigned long)p.attributedString.length, (unsigned long)r.length);
    p = nil;
  }
  if (!p) p = [[NSTextParagraph alloc] initWithAttributedString:[_text attributedSubstringFromRange:r]];
  p.textContentManager = self;
  p.elementRange = Wrap(r);
  return p;
}
- (id<NSTextLocation>)enumerateTextElementsFromLocation:(id<NSTextLocation>)l options:(NSTextContentManagerEnumerationOptions)o usingBlock:(BOOL (NS_NOESCAPE ^)(NSTextElement *))block {
  BOOL back = o & NSTextContentManagerEnumerationOptionsReverse, asks = [self.delegate respondsToSelector:@selector(textContentManager:shouldEnumerateTextElement:options:)];
  NSUInteger n = _text.length, at = l ? MIN(At(l), n) : back ? n : 0;
  if (!back && at < n) at = [_text.string paragraphRangeForRange:NSMakeRange(at, 0)].location;
  while (back ? at > 0 : at < n) {
    NSRange r = [_text.string paragraphRangeForRange:NSMakeRange(back ? at - 1 : at, 0)];
    NSTextParagraph *p = [self simParagraph:r];
    at = back ? r.location : NSMaxRange(r);
    if (asks && ![self.delegate textContentManager:self shouldEnumerateTextElement:p options:o]) continue;
    if (!block(p)) break;
    n = _text.length;
  }
  return Place(MIN(at, n));
}
- (NSAttributedString *)attributedStringForTextElement:(NSTextElement *)e { return [e isKindOfClass:NSTextParagraph.class] ? [(NSTextParagraph *)e attributedString] : nil; }
- (NSTextRange *)adjustedRangeFromRange:(NSTextRange *)r forEditingTextSelection:(BOOL)f { return nil; }
@end

#pragma mark Lines and fragments
@interface NSTextLineFragment () {
 @public
  NSLayoutManager *_layout;
  NSTextContainer *_container;
  NSUInteger _start;     // of the paragraph, in the layout's text
  CGPoint _corner;       // of the typographic bounds, in the container
}
@property(nonatomic) CGRect typographicBounds;
@property(nonatomic) CGPoint glyphOrigin;
@end
@implementation NSTextLineFragment
- (instancetype)initWithAttributedString:(NSAttributedString *)s range:(NSRange)r {
  if ((self = [super init])) {
    _attributedString = [s copy]; _characterRange = r;
    // A line of its own, outside any document.
    NSTextStorage *t = [[NSTextStorage alloc] initWithAttributedString:[s attributedSubstringFromRange:r]];
    _layout = [NSLayoutManager new];
    _container = [[NSTextContainer alloc] initWithSize:CGSizeZero];
    _container.lineFragmentPadding = 0; _container.maximumNumberOfLines = 1;
    [_layout addTextContainer:_container];
    [t addLayoutManager:_layout];
    objc_setAssociatedObject(self, _cmd, t, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _start = (NSUInteger)-(NSInteger)r.location;
    _typographicBounds = [_layout usedRectForTextContainer:_container];
    _glyphOrigin = CGPointMake(0, r.length ? [_layout locationForGlyphAtIndex:0].y : 0);
  }
  return self;
}
- (instancetype)initShared:(NSAttributedString *)s range:(NSRange)r { if ((self = [super init])) { _attributedString = s; _characterRange = r; } return self; }
- (void)drawAtPoint:(CGPoint)p inContext:(CGContextRef)c {
  UIGraphicsPushContext(c);
  [_layout drawGlyphsForGlyphRange:NSMakeRange(_start + _characterRange.location, _characterRange.length) atPoint:CGPointMake(p.x - _corner.x, p.y - _corner.y - _glyphOrigin.y)];
  UIGraphicsPopContext();
}
- (CGPoint)locationForCharacterAtIndex:(NSInteger)i {
  NSInteger k = MAX((NSInteger)_characterRange.location, MIN(i, (NSInteger)NSMaxRange(_characterRange)));
  if (!_characterRange.length) return _glyphOrigin;
  CGFloat x;
  if (k == (NSInteger)NSMaxRange(_characterRange)) {
    CGRect last = [_layout boundingRectForGlyphRange:NSMakeRange(_start + (NSUInteger)k - 1, 1) inTextContainer:_container];
    x = CGRectIsEmpty(last) ? [_layout simCaretAt:_start + (NSUInteger)k - 1].origin.x : CGRectGetMaxX(last);
  } else x = [_layout simCaretAt:_start + (NSUInteger)k].origin.x;
  return CGPointMake(x - _corner.x, _glyphOrigin.y);
}
- (NSInteger)characterIndexForPoint:(CGPoint)p {
  if (!_characterRange.length) return (NSInteger)_characterRange.location;
  NSUInteger i = [_layout characterIndexForPoint:CGPointMake(p.x + _corner.x, _corner.y + _typographicBounds.size.height / 2) inTextContainer:_container fractionOfDistanceBetweenInsertionPoints:NULL] - _start;
  return (NSInteger)MAX(_characterRange.location, MIN(i, NSMaxRange(_characterRange) - 1));
}
- (CGFloat)fractionOfDistanceThroughGlyphForPoint:(CGPoint)p { return _characterRange.length ? [_layout fractionOfDistanceThroughGlyphForPoint:CGPointMake(p.x + _corner.x, _corner.y + _typographicBounds.size.height / 2) inTextContainer:_container] : 0; }
@end

@interface NSTextLayoutFragment ()
@property(nullable, nonatomic, weak) NSTextLayoutManager *textLayoutManager;
@property(nonatomic, copy) NSArray<NSTextLineFragment *> *textLineFragments;
@property(nonatomic) CGRect layoutFragmentFrame;
@end
@implementation NSTextLayoutFragment { NSArray *_providers; }
- (instancetype)initWithTextElement:(NSTextElement *)e range:(NSTextRange *)r {
  if ((self = [super init])) { _textElement = e; _rangeInElement = r ?: e.elementRange; _textLineFragments = @[]; }
  return self;
}
- (NSTextLayoutFragmentState)state { return _textLayoutManager ? NSTextLayoutFragmentStateLayoutAvailable : NSTextLayoutFragmentStateNone; }
- (CGRect)renderingSurfaceBounds {
  // Letters may reach a little out of their line.
  return CGRectInset((CGRect){CGPointZero, self.layoutFragmentFrame.size}, -2, -2);
}
- (CGFloat)leadingPadding { return 0; }
- (CGFloat)trailingPadding { return 0; }
- (CGFloat)topMargin { return 0; }
- (CGFloat)bottomMargin { return 0; }
- (void)invalidateLayout { [_textLayoutManager invalidateLayoutForRange:_rangeInElement]; }
- (NSTextLineFragment *)textLineFragmentForVerticalOffset:(CGFloat)y requiresExactMatch:(BOOL)exact {
  for (NSTextLineFragment *l in _textLineFragments) if (y >= CGRectGetMinY(l.typographicBounds) && y < CGRectGetMaxY(l.typographicBounds)) return l;
  return exact ? nil : y < 0 ? _textLineFragments.firstObject : _textLineFragments.lastObject;
}
- (NSTextLineFragment *)textLineFragmentForTextLocation:(id<NSTextLocation>)l isUpstreamAffinity:(BOOL)up {
  NSUInteger from = At(_rangeInElement.location);
  if (At(l) < from) return nil;
  NSUInteger i = At(l) - from;
  for (NSTextLineFragment *f in _textLineFragments) if (NSLocationInRange(i, f.characterRange) || (i == NSMaxRange(f.characterRange) && (up || f == _textLineFragments.lastObject))) return f;
  return nil;
}
- (void)drawAtPoint:(CGPoint)p inContext:(CGContextRef)c {
  for (NSTextLineFragment *l in _textLineFragments)
    [l drawAtPoint:CGPointMake(p.x + l.typographicBounds.origin.x + l.glyphOrigin.x, p.y + l.typographicBounds.origin.y + l.glyphOrigin.y) inContext:c];
}
- (CGRect)frameForTextAttachmentAtLocation:(id<NSTextLocation>)where {
  NSTextLineFragment *l = [self textLineFragmentForTextLocation:where isUpstreamAffinity:NO];
  NSUInteger i = At(where) - At(_rangeInElement.location);
  if (!l || i >= l.attributedString.length || ![l.attributedString attribute:NSAttachmentAttributeName atIndex:i effectiveRange:NULL]) return CGRectZero;
  CGRect r = [l->_layout boundingRectForGlyphRange:NSMakeRange(l->_start + i, 1) inTextContainer:l->_container];
  NSTextAttachment *a = [l.attributedString attribute:NSAttachmentAttributeName atIndex:i effectiveRange:NULL];
  CGSize s = CGRectIsEmpty(a.bounds) ? a.image.size : a.bounds.size;
  CGPoint base = CGPointMake(r.origin.x - l->_corner.x + l.typographicBounds.origin.x, l.typographicBounds.origin.y + l.glyphOrigin.y);
  return s.height > 0 ? CGRectMake(base.x, base.y - a.bounds.origin.y - s.height, s.width, s.height) : CGRectMake(base.x, l.typographicBounds.origin.y, r.size.width, r.size.height);
}
- (NSArray *)textAttachmentViewProviders {
  if (_providers) return _providers;
  NSMutableArray *found = [NSMutableArray new];
  NSAttributedString *s = _textLineFragments.firstObject.attributedString;
  NSUInteger from = At(_rangeInElement.location);
  for (NSUInteger i = 0; i < s.length; i++) {
    if ([s.string characterAtIndex:i] != NSAttachmentCharacter) continue;
    NSTextAttachmentViewProvider *p = [_textLayoutManager simProviderAt:from + i];
    if (p) [found addObject:p];
  }
  return _providers = found;
}
@end

#pragma mark Attachments with views
static NSMutableDictionary<NSString *, Class> *gProviders;
@implementation NSTextAttachment (NSTextAttachmentViewProvider)
+ (void)registerTextAttachmentViewProviderClass:(Class)c forFileType:(NSString *)t { if (!gProviders) gProviders = [NSMutableDictionary new]; gProviders[t] = c; }
+ (Class)textAttachmentViewProviderClassForFileType:(NSString *)t { return t ? gProviders[t] : nil; }
- (CGRect)attachmentBoundsForAttributes:(NSDictionary *)a location:(id<NSTextLocation>)l textContainer:(NSTextContainer *)c proposedLineFragment:(CGRect)r position:(CGPoint)p {
  return [self attachmentBoundsForTextContainer:c proposedLineFragment:r glyphPosition:p characterIndex:0];
}
- (UIImage *)imageForBounds:(CGRect)b attributes:(NSDictionary *)a location:(id<NSTextLocation>)l textContainer:(NSTextContainer *)c { return [self imageForBounds:b textContainer:c characterIndex:0]; }
- (BOOL)allowsTextAttachmentView { NSNumber *n = objc_getAssociatedObject(self, @selector(allowsTextAttachmentView)); return n ? n.boolValue : YES; }
- (void)setAllowsTextAttachmentView:(BOOL)a { objc_setAssociatedObject(self, @selector(allowsTextAttachmentView), @(a), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (BOOL)usesTextAttachmentView { return self.allowsTextAttachmentView && [NSTextAttachment textAttachmentViewProviderClassForFileType:self.fileType]; }
- (NSTextAttachmentViewProvider *)viewProviderForParentView:(UIView *)v location:(id<NSTextLocation>)l textContainer:(NSTextContainer *)c {
  if (!self.usesTextAttachmentView) return nil;
  return [[[NSTextAttachment textAttachmentViewProviderClassForFileType:self.fileType] alloc] initWithTextAttachment:self parentView:v textLayoutManager:c.textLayoutManager location:l];
}
@end
@implementation NSTextAttachmentViewProvider { UIView *_view; BOOL _loaded; }
- (instancetype)initWithTextAttachment:(NSTextAttachment *)a parentView:(UIView *)v textLayoutManager:(NSTextLayoutManager *)m location:(id<NSTextLocation>)l {
  if ((self = [super init])) { _textAttachment = a; _textLayoutManager = m; _location = l; }
  return self;
}
- (UIView *)view { if (!_loaded) { _loaded = YES; [self loadView]; } return _view; }
- (void)setView:(UIView *)v { _view = v; _loaded = YES; }
- (void)loadView {}
- (CGRect)attachmentBoundsForAttributes:(NSDictionary *)a location:(id<NSTextLocation>)l textContainer:(NSTextContainer *)c proposedLineFragment:(CGRect)r position:(CGPoint)p {
  if (!_tracksTextAttachmentViewBounds && !CGRectIsEmpty(_textAttachment.bounds)) return _textAttachment.bounds;
  CGSize s = self.view.bounds.size;
  if (s.width <= 0 || s.height <= 0) s = [self.view systemLayoutSizeFittingSize:UILayoutFittingCompressedSize];
  return CGRectMake(0, 0, s.width, s.height);
}
@end

NSTextAttachment *SIMRoomForView(NSTextAttachmentViewProvider *p, NSDictionary *a, NSTextContainer *c) {
  NSTextAttachment *room = [NSTextAttachment new];
  room.bounds = [p attachmentBoundsForAttributes:a location:p.location textContainer:c proposedLineFragment:(CGRect){CGPointZero, c.size} position:CGPointZero];
  room.image = [UIImage new];
  return room;
}

#pragma mark Layout manager
@interface SIMTextLayout : NSLayoutManager
@property(nonatomic, weak) NSTextLayoutManager *owner;
@end
@implementation SIMTextLayout
- (void)simStorageChanged { [super simStorageChanged]; [_owner simDropFragments]; }
@end
@implementation NSTextContainer (NSTextLayoutManager)
- (NSTextLayoutManager *)textLayoutManager { NSLayoutManager *l = self.layoutManager; return [l isKindOfClass:SIMTextLayout.class] ? [(SIMTextLayout *)l owner] : nil; }
@end
@implementation NSTextLayoutManager {
  SIMTextLayout *_layout;
  NSTextStorage *_shown;      // nil: to be made
  NSMutableArray<NSTextLayoutFragment *> *_fragments;  // nil: to be made
  NSMutableArray<NSArray *> *_rendering;               // range, attributes
  NSMutableDictionary<NSNumber *, NSTextAttachmentViewProvider *> *_views;
  BOOL _busy, _extra;
}
- (id<NSTextLocation>)locationFromLocation:(id<NSTextLocation>)l withOffset:(NSInteger)d { return [_textContentManager locationFromLocation:l withOffset:d]; }
- (NSInteger)offsetFromLocation:(id<NSTextLocation>)a toLocation:(id<NSTextLocation>)b { return (NSInteger)At(b) - (NSInteger)At(a); }
- (instancetype)init {
  if ((self = [super init])) {
    _layout = [SIMTextLayout new]; _layout.owner = self;
    _rendering = [NSMutableArray new]; _views = [NSMutableDictionary new];
    _usesFontLeading = YES; _textSelections = @[];
    _textViewportLayoutController = [[NSTextViewportLayoutController alloc] initWithTextLayoutManager:self];
    _textSelectionNavigation = [[NSTextSelectionNavigation alloc] initWithDataSource:self];
  }
  return self;
}
- (void)replaceTextContentManager:(NSTextContentManager *)m { [_textContentManager removeTextLayoutManager:self]; [m addTextLayoutManager:self]; }
- (void)setTextContainer:(NSTextContainer *)c {
  if (c == _textContainer) return;
  if (_textContainer) [_layout removeTextContainerAtIndex:0];
  _textContainer = c;
  if (c) [_layout addTextContainer:c];
}
- (void)simContentChanged { if (_busy) return; _shown = nil; [_views removeAllObjects]; [self simDropFragments]; }
- (void)simDropFragments { if (!_busy) _fragments = nil; }
- (NSLayoutManager *)simLayout { [self make]; return _layout; }
- (NSTextRange *)documentRange { return _textContentManager.documentRange ?: Wrap(NSMakeRange(0, 0)); }
- (NSTextAttachmentViewProvider *)simProviderAt:(NSUInteger)i { return _views[@(i)]; }
- (void)make {
  if (_fragments || _busy) return;
  _busy = YES;
  NSMutableArray<NSTextElement *> *elements = [NSMutableArray new];
  NSTextContentStorage *content = [_textContentManager isKindOfClass:NSTextContentStorage.class] ? (NSTextContentStorage *)_textContentManager : nil;
  NSUInteger n = content.textStorage.length;
  for (NSUInteger at = 0; at < n;) {
    NSRange r = [content.textStorage.string paragraphRangeForRange:NSMakeRange(at, 0)];
    [elements addObject:[content simParagraph:r]];
    at = NSMaxRange(r);
  }
  if (!_shown) {
    NSMutableAttributedString *all = [[NSMutableAttributedString alloc] initWithString:@""];
    for (NSTextParagraph *p in elements) [all appendAttributedString:p.attributedString];
    for (NSArray *one in _rendering) {
      NSRange r = NSIntersectionRange([one[0] rangeValue], NSMakeRange(0, all.length));
      if (r.length) [all addAttributes:one[1] range:r];
    }
    [self placeViews:all];
    _shown = [[NSTextStorage alloc] initWithAttributedString:all];
    [_layout.textStorage removeLayoutManager:_layout];
    [_shown addLayoutManager:_layout];
  }
  NSMutableArray *made = [NSMutableArray new];
  CGFloat pad = _textContainer.lineFragmentPadding;
  BOOL asks = [_delegate respondsToSelector:@selector(textLayoutManager:textLayoutFragmentForLocation:inTextElement:)];
  for (NSTextParagraph *p in elements) {
    NSRange r = Plain(p.elementRange);
    NSMutableArray<NSTextLineFragment *> *lines = [NSMutableArray new];
    __block CGRect frame = CGRectNull;
    void (^add)(NSRange, CGRect, CGFloat, CGFloat) = ^(NSRange in, CGRect used, CGFloat base, CGFloat height) {
      NSTextLineFragment *l = [[NSTextLineFragment alloc] initShared:p.attributedString range:NSMakeRange(in.location - r.location, in.length)];
      l->_layout = self->_layout; l->_container = self->_textContainer; l->_start = r.location;
      l->_corner = CGPointMake(used.origin.x + pad, used.origin.y);
      l.glyphOrigin = CGPointMake(0, base);
      l.typographicBounds = CGRectMake(l->_corner.x, used.origin.y, MAX(0, used.size.width - 2 * pad), used.size.height);
      frame = CGRectUnion(frame, CGRectMake(l->_corner.x, used.origin.y, l.typographicBounds.size.width, height));
      [lines addObject:l];
    };
    [_layout enumerateLineFragmentsForGlyphRange:r usingBlock:^(CGRect fragment, CGRect used, NSTextContainer *c, NSRange in, BOOL *stop) {
      add(in, used, [self->_layout locationForGlyphAtIndex:in.location].y, fragment.size.height);
    }];
    if (_extra && p == elements.lastObject && lines.count && _layout.extraLineFragmentTextContainer) {
      CGRect e = _layout.extraLineFragmentRect;
      add(NSMakeRange(NSMaxRange(r), 0), CGRectMake(e.origin.x, e.origin.y, 2 * pad, e.size.height), lines.lastObject.glyphOrigin.y, e.size.height);
    }
    // Text that has no room in the container has no fragment.
    if (!lines.count) continue;
    for (NSTextLineFragment *l in lines) l.typographicBounds = CGRectOffset(l.typographicBounds, -frame.origin.x, -frame.origin.y);
    NSTextLayoutFragment *f = asks ? [_delegate textLayoutManager:self textLayoutFragmentForLocation:p.elementRange.location inTextElement:p] : nil;
    if (!f) f = [[NSTextLayoutFragment alloc] initWithTextElement:p range:p.elementRange];
    f.textLayoutManager = self; f.textLineFragments = lines; f.layoutFragmentFrame = frame;
    [made addObject:f];
  }
  _fragments = made;
  _busy = NO;
}
// Room for attachments that are shown by a view: an empty picture of the view's size stands in the text.
- (void)placeViews:(NSMutableAttributedString *)s {
  for (NSUInteger i = 0; i < s.length; i++) {
    if ([s.string characterAtIndex:i] != NSAttachmentCharacter) continue;
    NSTextAttachment *a = [s attribute:NSAttachmentAttributeName atIndex:i effectiveRange:NULL];
    if (!a.usesTextAttachmentView) continue;
    NSTextAttachmentViewProvider *p = _views[@(i)] ?: [a viewProviderForParentView:nil location:Place(i) textContainer:_textContainer];
    if (!p) continue;
    _views[@(i)] = p;
    [s addAttribute:NSAttachmentAttributeName value:SIMRoomForView(p, [s attributesAtIndex:i effectiveRange:NULL], _textContainer) range:NSMakeRange(i, 1)];
  }
}
- (CGRect)usageBoundsForTextContainer {
  [self make];
  CGRect all = CGRectNull;
  for (NSTextLayoutFragment *f in _fragments) all = CGRectUnion(all, f.layoutFragmentFrame);
  return CGRectIsNull(all) ? CGRectZero : all;
}
- (void)ensureLayoutForRange:(NSTextRange *)r { [self make]; }
- (void)ensureLayoutForBounds:(CGRect)b { [self make]; }
- (void)invalidateLayoutForRange:(NSTextRange *)r { [self simContentChanged]; }
- (NSTextLayoutFragment *)textLayoutFragmentForPosition:(CGPoint)p {
  [self make];
  for (NSTextLayoutFragment *f in _fragments) if (p.y >= CGRectGetMinY(f.layoutFragmentFrame) && p.y < CGRectGetMaxY(f.layoutFragmentFrame)) return f;
  return nil;
}
- (NSTextLayoutFragment *)textLayoutFragmentForLocation:(id<NSTextLocation>)l {
  [self make];
  for (NSTextLayoutFragment *f in _fragments) if ([f.rangeInElement containsLocation:l]) return f;
  return nil;
}
- (id<NSTextLocation>)enumerateTextLayoutFragmentsFromLocation:(id<NSTextLocation>)l options:(NSTextLayoutFragmentEnumerationOptions)o usingBlock:(BOOL (NS_NOESCAPE ^)(NSTextLayoutFragment *))block {
  if (o & NSTextLayoutFragmentEnumerationOptionsEnsuresExtraLineFragment && !_extra) { _extra = YES; _fragments = nil; }
  [self make];
  BOOL back = o & NSTextLayoutFragmentEnumerationOptionsReverse;
  id<NSTextLocation> end = l;
  for (NSTextLayoutFragment *f in back ? _fragments.reverseObjectEnumerator.allObjects : [_fragments copy]) {
    NSRange r = Plain(f.rangeInElement);
    if (l && (back ? r.location >= At(l) : NSMaxRange(r) <= At(l))) continue;
    end = back ? f.rangeInElement.location : f.rangeInElement.endLocation;
    if (!block(f)) break;
  }
  return end;
}

#pragma mark Rendering attributes
- (void)render:(NSRange)r change:(NSDictionary *(^)(NSDictionary *))change {
  // Pieces that lie partly in the range are cut at its ends.
  NSMutableArray *now = [NSMutableArray new];
  NSMutableIndexSet *rest = [NSMutableIndexSet indexSetWithIndexesInRange:r];
  for (NSArray *one in _rendering) {
    NSRange o = [one[0] rangeValue], in = NSIntersectionRange(o, r);
    if (!in.length) { [now addObject:one]; continue; }
    if (o.location < in.location) [now addObject:@[ [NSValue valueWithRange:NSMakeRange(o.location, in.location - o.location)], one[1] ]];
    if (NSMaxRange(in) < NSMaxRange(o)) [now addObject:@[ [NSValue valueWithRange:NSMakeRange(NSMaxRange(in), NSMaxRange(o) - NSMaxRange(in))], one[1] ]];
    NSDictionary *a = change(one[1]);
    if (a.count) [now addObject:@[ [NSValue valueWithRange:in], a ]];
    [rest removeIndexesInRange:in];
  }
  NSDictionary *a = change(@{});
  if (a.count) [rest enumerateRangesUsingBlock:^(NSRange p, BOOL *stop) { [now addObject:@[ [NSValue valueWithRange:p], a ]]; }];
  _rendering = now;
  _shown = nil; _fragments = nil;
}
- (void)setRenderingAttributes:(NSDictionary *)a forTextRange:(NSTextRange *)r { [self render:Plain(r) change:^(NSDictionary *old) { return a; }]; }
- (void)addRenderingAttribute:(NSAttributedStringKey)k value:(id)v forTextRange:(NSTextRange *)r {
  [self render:Plain(r) change:^(NSDictionary *old) { NSMutableDictionary *d = [old mutableCopy]; if (v) d[k] = v; else [d removeObjectForKey:k]; return (NSDictionary *)d; }];
}
- (void)removeRenderingAttribute:(NSAttributedStringKey)k forTextRange:(NSTextRange *)r { [self addRenderingAttribute:k value:nil forTextRange:r]; }
- (void)invalidateRenderingAttributesForTextRange:(NSTextRange *)r { [self render:Plain(r) change:^(NSDictionary *old) { return @{}; }]; }

#pragma mark Segments and edits
- (void)enumerateTextSegmentsInRange:(NSTextRange *)tr type:(NSTextLayoutManagerSegmentType)type options:(NSTextLayoutManagerSegmentOptions)o usingBlock:(BOOL (NS_NOESCAPE ^)(NSTextRange *, CGRect, CGFloat, NSTextContainer *))block {
  [self make];
  NSRange r = Plain(tr);
  if (!_textContainer) return;
  if (!r.length) {
    CGRect c = [_layout simCaretAt:r.location];
    c.size.width = 0;
    NSUInteger n = _shown.length;
    block(tr, c, n ? [_layout locationForGlyphAtIndex:MIN(r.location, n - 1)].y : 0, _textContainer);
    return;
  }
  __block BOOL go = YES;
  CGFloat pad = _textContainer.lineFragmentPadding;
  NSMutableArray *found = [NSMutableArray new];
  [_layout enumerateLineFragmentsForGlyphRange:r usingBlock:^(CGRect fragment, CGRect used, NSTextContainer *c, NSRange line, BOOL *stop) {
    NSRange in = NSIntersectionRange(line, r);
    if (!in.length) return;
    CGRect box = [self->_layout boundingRectForGlyphRange:in inTextContainer:c];
    if (CGRectIsEmpty(box)) box = CGRectMake([self->_layout simCaretAt:in.location].origin.x, used.origin.y, 0, used.size.height);
    // A selection that goes on in the next line is filled to the edge.
    if (type == NSTextLayoutManagerSegmentTypeSelection && NSMaxRange(r) > NSMaxRange(line)) box.size.width = MAX(box.size.width, CGRectGetMaxX(fragment) - pad - box.origin.x);
    if (type == NSTextLayoutManagerSegmentTypeSelection) { box.origin.y = fragment.origin.y; box.size.height = fragment.size.height; }
    [found addObject:@[ [NSValue valueWithRange:in], [NSValue valueWithCGRect:box], @(used.origin.y + [self->_layout locationForGlyphAtIndex:in.location].y - box.origin.y) ]];
  }];
  for (NSUInteger i = 0; i < found.count && go; i++) {
    if (o & NSTextLayoutManagerSegmentOptionsMiddleFragmentsExcluded && i && i + 1 < found.count) continue;
    go = block(o & NSTextLayoutManagerSegmentOptionsRangeNotRequired ? nil : Wrap([found[i][0] rangeValue]), [found[i][1] CGRectValue], [found[i][2] doubleValue], _textContainer);
  }
}
- (void)replaceContentsInRange:(NSTextRange *)r withAttributedString:(NSAttributedString *)s {
  if ([_textContentManager isKindOfClass:NSTextContentStorage.class]) [[(NSTextContentStorage *)_textContentManager textStorage] replaceCharactersInRange:Plain(r) withAttributedString:s];
}
- (void)replaceContentsInRange:(NSTextRange *)r withTextElements:(NSArray *)elements {
  NSMutableAttributedString *s = [[NSMutableAttributedString alloc] initWithString:@""];
  for (NSTextElement *e in elements) if ([e isKindOfClass:NSTextParagraph.class]) [s appendAttributedString:[(NSTextParagraph *)e attributedString]];
  [self replaceContentsInRange:r withAttributedString:s];
}
@end

#pragma mark Viewport
@implementation NSTextViewportLayoutController { CGFloat _moved; }
- (instancetype)initWithTextLayoutManager:(NSTextLayoutManager *)m { if ((self = [super init])) _textLayoutManager = m; return self; }
- (void)layoutViewport {
  id<NSTextViewportLayoutControllerDelegate> d = _delegate;
  if (!d) return;
  if ([d respondsToSelector:@selector(textViewportLayoutControllerWillLayout:)]) [d textViewportLayoutControllerWillLayout:self];
  _viewportBounds = CGRectOffset([d viewportBoundsForTextViewportLayoutController:self], 0, _moved);
  _moved = 0;
  __block NSTextRange *seen = nil;
  CGRect port = _viewportBounds;
  [_textLayoutManager enumerateTextLayoutFragmentsFromLocation:nil options:NSTextLayoutFragmentEnumerationOptionsEnsuresLayout usingBlock:^(NSTextLayoutFragment *f) {
    CGRect r = f.layoutFragmentFrame;
    if (CGRectGetMaxY(r) <= CGRectGetMinY(port)) return YES;
    if (CGRectGetMinY(r) >= CGRectGetMaxY(port)) return NO;
    seen = seen ? [seen textRangeByFormingUnionWithTextRange:f.rangeInElement] : f.rangeInElement;
    [d textViewportLayoutController:self configureRenderingSurfaceForTextLayoutFragment:f];
    return YES;
  }];
  _viewportRange = seen;
  if ([d respondsToSelector:@selector(textViewportLayoutControllerDidLayout:)]) [d textViewportLayoutControllerDidLayout:self];
}
- (CGFloat)relocateViewportToTextLocation:(id<NSTextLocation>)l {
  NSTextLayoutFragment *f = [_textLayoutManager textLayoutFragmentForLocation:l];
  return f ? f.layoutFragmentFrame.origin.y : CGRectGetMaxY(_textLayoutManager.usageBoundsForTextContainer);
}
- (void)adjustViewportByVerticalOffset:(CGFloat)y { _moved += y; }
@end

#pragma mark Selections
@implementation NSTextSelection
- (instancetype)initWithRanges:(NSArray *)r affinity:(NSTextSelectionAffinity)a granularity:(NSTextSelectionGranularity)g {
  if ((self = [super init])) { _textRanges = [r copy]; _affinity = a; _granularity = g; _typingAttributes = @{}; _logical = YES; }
  return self;
}
- (instancetype)initWithRange:(NSTextRange *)r affinity:(NSTextSelectionAffinity)a granularity:(NSTextSelectionGranularity)g { return [self initWithRanges:@[ r ] affinity:a granularity:g]; }
- (instancetype)initWithLocation:(id<NSTextLocation>)l affinity:(NSTextSelectionAffinity)a { return [self initWithRange:[[NSTextRange alloc] initWithLocation:l] affinity:a granularity:NSTextSelectionGranularityCharacter]; }
- (NSTextSelection *)textSelectionWithTextRanges:(NSArray *)r {
  NSTextSelection *s = [[NSTextSelection alloc] initWithRanges:r affinity:_affinity granularity:_granularity];
  s.anchorPositionOffset = _anchorPositionOffset; s.logical = _logical; s.typingAttributes = _typingAttributes; s.secondarySelectionLocation = _secondarySelectionLocation;
  return s;
}
@end
@implementation NSTextSelectionNavigation { __weak NSTextLayoutManager *_source; }
- (instancetype)initWithDataSource:(id<NSTextSelectionDataSource>)s { if ((self = [super init]) && [(id)s isKindOfClass:NSTextLayoutManager.class]) _source = (id)s; return self; }
- (id<NSTextSelectionDataSource>)textSelectionDataSource { return _source; }
- (void)flushLayoutCache {}
- (NSString *)text { return [_source simLayout].textStorage.string ?: @""; }
static BOOL Letter(NSString *s, NSUInteger i) { return [NSCharacterSet.alphanumericCharacterSet characterIsMember:[s characterAtIndex:i]]; }
- (NSRange)unit:(NSTextSelectionGranularity)g at:(NSUInteger)i {
  NSLayoutManager *l = [_source simLayout];
  NSString *s = [self text];
  NSUInteger n = s.length;
  if (!n) return NSMakeRange(0, 0);
  switch (g) {
    case NSTextSelectionGranularityWord: return [l simWordAt:MIN(i, n - 1)];
    case NSTextSelectionGranularityParagraph: return [s paragraphRangeForRange:NSMakeRange(MIN(i, n), 0)];
    case NSTextSelectionGranularityLine: { NSRange r; [l lineFragmentRectForGlyphAtIndex:MIN(i, n - 1) effectiveRange:&r]; return r; }
    case NSTextSelectionGranularitySentence: {
      NSRange p = [s paragraphRangeForRange:NSMakeRange(MIN(i, n), 0)];
      NSUInteger a = p.location;
      for (NSUInteger k = a; k < NSMaxRange(p); k++) {
        BOOL stop = [@".!?" rangeOfString:[s substringWithRange:NSMakeRange(k, 1)]].length && k + 1 < NSMaxRange(p) && [NSCharacterSet.whitespaceAndNewlineCharacterSet characterIsMember:[s characterAtIndex:k + 1]];
        if (!stop) continue;
        NSUInteger next = k + 1;
        while (next < NSMaxRange(p) && [NSCharacterSet.whitespaceAndNewlineCharacterSet characterIsMember:[s characterAtIndex:next]]) next++;
        if (i < next) return NSMakeRange(a, next - a);
        a = next; k = next - 1;
      }
      return NSMakeRange(a, NSMaxRange(p) - a);
    }
    default: return NSMakeRange(MIN(i, n), 0);
  }
}
// Where a move from `i` ends. `x` is the column that moves up and down keep to.
- (NSUInteger)from:(NSUInteger)i forward:(BOOL)f vertical:(BOOL)v to:(NSTextSelectionNavigationDestination)d column:(CGFloat *)x {
  NSString *s = [self text];
  NSUInteger n = s.length;
  if (d == NSTextSelectionNavigationDestinationDocument || d == NSTextSelectionNavigationDestinationContainer) return f ? n : 0;
  if (v && d != NSTextSelectionNavigationDestinationParagraph) {
    NSLayoutManager *l = [_source simLayout];
    CGRect c = [l simCaretAt:i];
    if (*x <= 0) *x = c.origin.x;
    CGFloat y = f ? CGRectGetMaxY(c) + c.size.height / 2 : c.origin.y - c.size.height / 2;
    if (y < 0) return 0;
    if (y > CGRectGetMaxY([l usedRectForTextContainer:_source.textContainer])) return n;
    return [l simIndexAt:CGPointMake(*x, y) in:_source.textContainer];
  }
  switch (d) {
    case NSTextSelectionNavigationDestinationWord:
      if (f) { while (i < n && !Letter(s, i)) i++; while (i < n && Letter(s, i)) i++; }
      else { while (i > 0 && !Letter(s, i - 1)) i--; while (i > 0 && Letter(s, i - 1)) i--; }
      return i;
    case NSTextSelectionNavigationDestinationLine: {
      NSRange r = [self unit:NSTextSelectionGranularityLine at:i];
      if (!f) return r.location;
      NSUInteger end = NSMaxRange(r);
      return end > r.location && end <= n && [NSCharacterSet.newlineCharacterSet characterIsMember:[s characterAtIndex:end - 1]] ? end - 1 : end;
    }
    case NSTextSelectionNavigationDestinationSentence:
    case NSTextSelectionNavigationDestinationParagraph: {
      NSTextSelectionGranularity g = d == NSTextSelectionNavigationDestinationSentence ? NSTextSelectionGranularitySentence : NSTextSelectionGranularityParagraph;
      return f ? NSMaxRange([self unit:g at:i]) : [self unit:g at:i ? i - 1 : 0].location;
    }
    default: return f ? (i < n ? NSMaxRange([s rangeOfComposedCharacterSequenceAtIndex:i]) : n) : (i ? [s rangeOfComposedCharacterSequenceAtIndex:i - 1].location : 0);
  }
}
static BOOL Forward(NSTextSelectionNavigationDirection d) { return d == NSTextSelectionNavigationDirectionForward || d == NSTextSelectionNavigationDirectionRight || d == NSTextSelectionNavigationDirectionDown; }
static BOOL Vertical(NSTextSelectionNavigationDirection d) { return d == NSTextSelectionNavigationDirectionUp || d == NSTextSelectionNavigationDirectionDown; }
- (NSTextSelection *)destinationSelectionForTextSelection:(NSTextSelection *)s direction:(NSTextSelectionNavigationDirection)d destination:(NSTextSelectionNavigationDestination)to extending:(BOOL)e confined:(BOOL)confined {
  if (!s.textRanges.count) return nil;
  BOOL f = Forward(d);
  NSRange r = Plain(s.textRanges.firstObject);
  CGFloat x = s.anchorPositionOffset;
  // The upstream affinity marks a selection that grew towards the start: its start moves and its end stays.
  BOOL startMoves = r.length ? s.affinity == NSTextSelectionAffinityUpstream : !f;
  NSUInteger moving = startMoves ? r.location : NSMaxRange(r), fixed = startMoves ? NSMaxRange(r) : r.location, end;
  if (!e && r.length && !Vertical(d) && to == NSTextSelectionNavigationDestinationCharacter) end = f ? NSMaxRange(r) : r.location;
  else end = [self from:e ? moving : f ? NSMaxRange(r) : r.location forward:f vertical:Vertical(d) to:to column:&x];
  NSRange now = e ? NSMakeRange(MIN(end, fixed), MAX(end, fixed) - MIN(end, fixed)) : NSMakeRange(end, 0);
  NSTextSelection *next = [[NSTextSelection alloc] initWithRange:Wrap(now) affinity:e && end < fixed ? NSTextSelectionAffinityUpstream : NSTextSelectionAffinityDownstream granularity:NSTextSelectionGranularityCharacter];
  next.anchorPositionOffset = Vertical(d) ? x : 0;
  next.typingAttributes = s.typingAttributes;
  return next;
}
- (NSArray *)textSelectionsInteractingAtPoint:(CGPoint)p inContainerAtLocation:(id<NSTextLocation>)l anchors:(NSArray<NSTextSelection *> *)anchors modifiers:(NSTextSelectionNavigationModifier)m selecting:(BOOL)selecting bounds:(CGRect)b {
  NSUInteger i = [[_source simLayout] simIndexAt:p in:_source.textContainer];
  NSRange from = Plain(anchors.firstObject.textRanges.firstObject);
  if (anchors.count && (selecting || m & NSTextSelectionNavigationModifierExtend)) {
    BOOL up = i < from.location;
    NSUInteger fixed = up ? NSMaxRange(from) : from.location, a = MIN(i, fixed), z = MAX(i, fixed);
    return @[ [[NSTextSelection alloc] initWithRange:Wrap(NSMakeRange(a, z - a)) affinity:up ? NSTextSelectionAffinityUpstream : NSTextSelectionAffinityDownstream granularity:anchors.firstObject.granularity] ];
  }
  return @[ [[NSTextSelection alloc] initWithLocation:Place(i) affinity:NSTextSelectionAffinityDownstream] ];
}
- (NSTextSelection *)textSelectionForSelectionGranularity:(NSTextSelectionGranularity)g enclosingTextSelection:(NSTextSelection *)s {
  NSRange r = Plain(s.textRanges.firstObject), a = [self unit:g at:r.location], b = r.length ? [self unit:g at:NSMaxRange(r) - 1] : a;
  return [[NSTextSelection alloc] initWithRange:Wrap(NSUnionRange(a, b)) affinity:NSTextSelectionAffinityDownstream granularity:g];
}
- (NSTextSelection *)textSelectionForSelectionGranularity:(NSTextSelectionGranularity)g enclosingPoint:(CGPoint)p inContainerAtLocation:(id<NSTextLocation>)l {
  if (!_source.textContainer) return nil;
  NSUInteger i = [[_source simLayout] simIndexAt:p in:_source.textContainer];
  return [[NSTextSelection alloc] initWithRange:Wrap([self unit:g at:i]) affinity:NSTextSelectionAffinityDownstream granularity:g];
}
- (NSArray *)deletionRangesForTextSelection:(NSTextSelection *)s direction:(NSTextSelectionNavigationDirection)d destination:(NSTextSelectionNavigationDestination)to allowsDecomposition:(BOOL)a {
  if (!s.textRanges.count) return @[];
  if (!s.textRanges.firstObject.isEmpty) return s.textRanges;
  NSTextRange *r = [self destinationSelectionForTextSelection:s direction:d destination:to extending:YES confined:NO].textRanges.firstObject;
  return !r || r.isEmpty ? @[] : @[ r ];
}
@end

@interface NSTextSelectionNavigation (SIMUnits)
- (NSRange)unit:(NSTextSelectionGranularity)g at:(NSUInteger)i;
@end
@implementation NSTextLayoutManager (NSTextSelectionDataSource)
- (void)enumerateSubstringsFromLocation:(id<NSTextLocation>)l options:(NSStringEnumerationOptions)o usingBlock:(void (NS_NOESCAPE ^)(NSString *, NSTextRange *, NSTextRange *, BOOL *))block {
  NSString *s = [self simLayout].textStorage.string ?: @"";
  NSUInteger i = MIN(At(l), s.length);
  NSRange in = o & NSStringEnumerationReverse ? NSMakeRange(0, i) : NSMakeRange(i, s.length - i);
  [s enumerateSubstringsInRange:in options:o usingBlock:^(NSString *part, NSRange r, NSRange around, BOOL *stop) { block(part, Wrap(r), Wrap(around), stop); }];
}
- (NSTextRange *)textRangeForSelectionGranularity:(NSTextSelectionGranularity)g enclosingLocation:(id<NSTextLocation>)l {
  NSString *s = [self simLayout].textStorage.string ?: @"";
  if (g == NSTextSelectionGranularityCharacter) return At(l) < s.length ? Wrap([s rangeOfComposedCharacterSequenceAtIndex:At(l)]) : nil;
  return s.length ? Wrap([self.textSelectionNavigation unit:g at:At(l)]) : nil;
}
- (NSTextSelectionNavigationWritingDirection)baseWritingDirectionAtLocation:(id<NSTextLocation>)l {
  NSTextStorage *s = [self simLayout].textStorage;
  if (!s.length) return NSTextSelectionNavigationWritingDirectionLeftToRight;
  NSUInteger i = MIN(At(l), s.length - 1);
  NSParagraphStyle *style = [s attribute:NSParagraphStyleAttributeName atIndex:i effectiveRange:NULL];
  if (style && style.baseWritingDirection != NSWritingDirectionNatural) return style.baseWritingDirection == NSWritingDirectionRightToLeft ? NSTextSelectionNavigationWritingDirectionRightToLeft : NSTextSelectionNavigationWritingDirectionLeftToRight;
  // The first letter with a direction decides, as Unicode has it.
  NSString *text = s.string;
  NSRange p = [text paragraphRangeForRange:NSMakeRange(i, 0)];
  for (NSUInteger k = p.location; k < NSMaxRange(p); k++) {
    unichar c = [text characterAtIndex:k];
    if ((c >= 0x590 && c < 0x900) || (c >= 0xFB1D && c < 0xFDFE) || (c >= 0xFE70 && c < 0xFEFF)) return NSTextSelectionNavigationWritingDirectionRightToLeft;
    if ([NSCharacterSet.letterCharacterSet characterIsMember:c]) break;
  }
  return NSTextSelectionNavigationWritingDirectionLeftToRight;
}
- (void)enumerateCaretOffsetsInLineFragmentAtLocation:(id<NSTextLocation>)l usingBlock:(void (NS_NOESCAPE ^)(CGFloat, id<NSTextLocation>, BOOL, BOOL *))block {
  NSLayoutManager *layout = [self simLayout];
  NSString *s = layout.textStorage.string ?: @"";
  if (!s.length) return;
  NSRange line;
  [layout lineFragmentRectForGlyphAtIndex:MIN(At(l), s.length - 1) effectiveRange:&line];
  BOOL stop = NO;
  for (NSUInteger i = line.location; i < NSMaxRange(line) && !stop;) {
    NSRange c = [s rangeOfComposedCharacterSequenceAtIndex:i];
    CGFloat from = [layout simCaretAt:c.location].origin.x, to = from;
    if ([NSCharacterSet.newlineCharacterSet characterIsMember:[s characterAtIndex:i]]) to = from;
    else if (NSMaxRange(c) < NSMaxRange(line)) to = [layout simCaretAt:NSMaxRange(c)].origin.x;
    else { CGRect box = [layout boundingRectForGlyphRange:c inTextContainer:self.textContainer]; to = CGRectIsEmpty(box) ? from : CGRectGetMaxX(box); }
    block(from, Place(c.location), YES, &stop);
    if (!stop) block(to, Place(c.location), NO, &stop);
    i = MAX(NSMaxRange(c), i + 1);
  }
}
- (NSTextRange *)lineFragmentRangeForPoint:(CGPoint)p inContainerAtLocation:(id<NSTextLocation>)l {
  NSLayoutManager *layout = [self simLayout];
  NSUInteger n = layout.textStorage.length;
  if (!n || !self.textContainer) return nil;
  NSRange line;
  [layout lineFragmentRectForGlyphAtIndex:MIN([layout simIndexAt:p in:self.textContainer], n - 1) effectiveRange:&line];
  return Wrap(line);
}
@end
