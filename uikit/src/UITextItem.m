#import "UIKitPrivate.h"
#import <UIKit/UITextItem.h>
#import <UIKit/UIActivityViewController.h>
#import "SIMTextItems.h"

NSAttributedStringKey const UITextItemTagAttributeName = @"UITextItemTag";
@interface UITextItem ()
@property(nonatomic) UITextItemContentType contentType;
@property(nonatomic) NSRange range;
@property(nonatomic) NSURL *link;
@property(nonatomic) NSTextAttachment *textAttachment;
@property(nonatomic) NSString *tagIdentifier;
@end
// What a delegate from before iOS 17 says about a tap on a link or a picture, or about holding it.
static BOOL Allows(id<UITextViewDelegate> d, UITextView *v, UITextItem *t, UITextItemInteraction how, BOOL *asked) {
  BOOL yes = YES, unused; if (!asked) asked = &unused;
  *asked = YES;
  if (t.link) {
    if ([d respondsToSelector:@selector(textView:shouldInteractWithURL:inRange:interaction:)]) yes = [d textView:v shouldInteractWithURL:t.link inRange:t.range interaction:how];
    else if ([d respondsToSelector:@selector(textView:shouldInteractWithURL:inRange:)]) yes = [d textView:v shouldInteractWithURL:t.link inRange:t.range];
    else *asked = NO;
  } else if ([d respondsToSelector:@selector(textView:shouldInteractWithTextAttachment:inRange:interaction:)]) yes = [d textView:v shouldInteractWithTextAttachment:t.textAttachment inRange:t.range interaction:how];
  else if ([d respondsToSelector:@selector(textView:shouldInteractWithTextAttachment:inRange:)]) yes = [d textView:v shouldInteractWithTextAttachment:t.textAttachment inRange:t.range];
  else *asked = NO;
  return yes;
}
@implementation UITextItem
@end
@interface UITextItemMenuPreview () { @public UIView *view; }
@end
@implementation UITextItemMenuPreview
+ (instancetype)defaultPreview { return [self new]; }
- (instancetype)initWithView:(UIView *)v { if ((self = [super init])) view = v; return self; }
@end
@interface UITextItemMenuConfiguration () { @public UITextItemMenuPreview *preview; UIMenu *menu; }
@end
@implementation UITextItemMenuConfiguration
+ (instancetype)configurationWithMenu:(UIMenu *)m { return [self configurationWithPreview:UITextItemMenuPreview.defaultPreview menu:m]; }
+ (instancetype)configurationWithPreview:(UITextItemMenuPreview *)p menu:(UIMenu *)m { UITextItemMenuConfiguration *c = [self new]; c->preview = p; c->menu = m; return c; }
@end

@implementation SIMTextItems { __weak UITextView *_view; UIContextMenuInteraction *_menu; UITextItem *_held; UIView *_shown; UITextItemMenuConfiguration *_config; }
- (instancetype)initWithView:(UITextView *)v { if ((self = [super init])) _view = v; return self; }
+ (BOOL)anyIn:(NSAttributedString *)s {
  for (NSUInteger i = 0; i < s.length;) {
    NSRange r;
    NSDictionary *d = [s attributesAtIndex:i effectiveRange:&r];
    if (d[NSLinkAttributeName] || d[NSAttachmentAttributeName] || d[UITextItemTagAttributeName]) return YES;
    i = NSMaxRange(r);
  }
  return NO;
}
- (void)update {
  UITextView *v = _view;
  BOOL want = v.selectable && !v.editable && [SIMTextItems anyIn:v.textStorage];
  if (want == (_menu != nil)) return;
  if (want) [v addInteraction:_menu = [[UIContextMenuInteraction alloc] initWithDelegate:self]]; else { [v removeInteraction:_menu]; _menu = nil; }
}
static UITextItem *ItemAt(NSAttributedString *s, NSUInteger i) {
  UITextItem *t = [UITextItem new];
  NSRange r, all = NSMakeRange(0, s.length);
  id x = [s attribute:UITextItemTagAttributeName atIndex:i longestEffectiveRange:&r inRange:all];
  if (x) { t.contentType = UITextItemContentTypeTag; t.tagIdentifier = [x description]; t.range = r; return t; }
  x = [s attribute:NSLinkAttributeName atIndex:i longestEffectiveRange:&r inRange:all];
  NSURL *u = [x isKindOfClass:[NSURL class]] ? x : x ? [NSURL URLWithString:[x description]] : nil;
  if (u) { t.contentType = UITextItemContentTypeLink; t.link = u; t.range = r; return t; }
  x = [s attribute:NSAttachmentAttributeName atIndex:i effectiveRange:&r];
  if (x) { t.contentType = UITextItemContentTypeTextAttachment; t.textAttachment = x; t.range = r; return t; }
  return nil;
}
- (UITextItem *)itemAt:(CGPoint)p {
  UITextView *v = _view;
  if (!v.textStorage.length || !v.selectable) return nil;
  CGPoint q = CGPointMake(p.x - v.textContainerInset.left, p.y - v.textContainerInset.top);
  NSUInteger i = [v.layoutManager characterIndexForPoint:q inTextContainer:v.textContainer fractionOfDistanceBetweenInsertionPoints:NULL];
  if (!CGRectContainsPoint(CGRectInset([v.layoutManager boundingRectForGlyphRange:NSMakeRange(i, 1) inTextContainer:v.textContainer], -4, -4), q)) return nil;
  return ItemAt(v.textStorage, i);
}
static BOOL Open(NSURL *u) { [UIApplication.sharedApplication openURL:u options:@{} completionHandler:nil]; return YES; }
#pragma mark Taps
- (BOOL)tap:(CGPoint)p {
  UITextView *v = _view;
  UITextItem *t = [self itemAt:p];
  if (!t) return NO;
  id<UITextViewDelegate> d = v.delegate;
  NSURL *u = t.link;
  if ([d respondsToSelector:@selector(textView:primaryActionForTextItem:defaultAction:)]) {
    UIAction *usual = [UIAction actionWithTitle:@"" image:nil identifier:nil handler:^(UIAction *a) { if (u) Open(u); }];
    [[d textView:v primaryActionForTextItem:t defaultAction:usual] simPerformFrom:v];
    return YES;
  }
  // The delegate methods from before iOS 17.
  if (u) {
    if (Allows(d, v, t, UITextItemInteractionInvokeDefaultAction, NULL)) Open(u);
    return YES;
  }
  BOOL asked = NO;
  if (!t.textAttachment) return NO;
  Allows(d, v, t, UITextItemInteractionInvokeDefaultAction, &asked);
  return asked;
}
#pragma mark Menus
- (UIMenu *)usualMenuFor:(UITextItem *)t {
  __weak UITextView *v = _view;
  NSURL *u = t.link;
  if (u) return [UIMenu menuWithTitle:u.absoluteString children:@[
    [UIAction actionWithTitle:@"Open Link" image:[UIImage systemImageNamed:@"safari"] identifier:nil handler:^(UIAction *a) { Open(u); }],
    [UIAction actionWithTitle:@"Copy Link" image:[UIImage systemImageNamed:@"doc.on.doc"] identifier:nil handler:^(UIAction *a) { UIPasteboard.generalPasteboard.URL = u; }],
    [UIAction actionWithTitle:@"Share…" image:[UIImage systemImageNamed:@"square.and.arrow.up"] identifier:nil handler:^(UIAction *a) {
      UIResponder *r = v;
      while (r && ![r isKindOfClass:[UIViewController class]]) r = r.nextResponder;
      [(UIViewController *)r presentViewController:[[UIActivityViewController alloc] initWithActivityItems:@[ u ] applicationActivities:nil] animated:YES completion:nil];
    }] ]];
  UIImage *i = t.textAttachment.image;
  if (i) return [UIMenu menuWithTitle:@"" children:@[ [UIAction actionWithTitle:@"Copy Image" image:[UIImage systemImageNamed:@"doc.on.doc"] identifier:nil handler:^(UIAction *a) { UIPasteboard.generalPasteboard.image = i; }] ]];
  return [UIMenu menuWithTitle:@"" children:@[]];
}
- (UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)x configurationForMenuAtLocation:(CGPoint)p {
  UITextView *v = _view;
  UITextItem *t = [self itemAt:p];
  if (!t) return nil;
  id<UITextViewDelegate> d = v.delegate;
  UIMenu *usual = [self usualMenuFor:t];
  UITextItemMenuConfiguration *c;
  if ([d respondsToSelector:@selector(textView:menuConfigurationForTextItem:defaultMenu:)]) c = [d textView:v menuConfigurationForTextItem:t defaultMenu:usual];
  else if (t.link && !Allows(d, v, t, UITextItemInteractionPresentActions, NULL)) c = nil;
  else if (usual.children.count) c = [UITextItemMenuConfiguration configurationWithMenu:usual];
  if (!c || !c->menu.children.count) return nil;
  _held = t; _config = c;
  UIMenu *m = c->menu;
  return [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:nil actionProvider:^(NSArray *s) { return m; }];
}
// The item's text lifts, not the whole view: a copy of it is laid over it for that time.
- (UITargetedPreview *)contextMenuInteraction:(UIContextMenuInteraction *)x previewForHighlightingMenuWithConfiguration:(UIContextMenuConfiguration *)c {
  UITextView *v = _view;
  [_shown removeFromSuperview];
  CGRect r = [v.layoutManager boundingRectForGlyphRange:_held.range inTextContainer:v.textContainer];
  r = CGRectOffset(r, v.textContainerInset.left, v.textContainerInset.top);
  UIView *s = _config->preview ? _config->preview->view : nil;
  if (s) {
    if (CGRectIsEmpty(s.bounds)) [s sizeToFit];
    s.center = CGPointMake(CGRectGetMidX(r), CGRectGetMidY(r));
  } else {
    s = [[UIView alloc] initWithFrame:CGRectInset(r, -6, -4)];
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectInset(s.bounds, 6, 3)];
    NSMutableAttributedString *a = [[v.textStorage attributedSubstringFromRange:_held.range] mutableCopy];
    if (_held.link) [a addAttributes:v.linkTextAttributes range:NSMakeRange(0, a.length)];
    l.attributedText = a; l.numberOfLines = 0;
    s.backgroundColor = v.backgroundColor ?: UIColor.systemBackgroundColor;
    [s addSubview:l];
  }
  s.accessibilityElementsHidden = YES;
  [UIView performWithoutAnimation:^{ [v addSubview:s]; [s layoutIfNeeded]; }];
  _shown = s;
  UIPreviewParameters *p = [UIPreviewParameters new];
  p.visiblePath = [UIBezierPath bezierPathWithRoundedRect:s.bounds cornerRadius:6];
  __weak UIView *old = s;
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{ if (self->_menu.menuAppearance == UIContextMenuInteractionAppearanceUnknown) [old removeFromSuperview]; });  // let go too early
  return [[UITargetedPreview alloc] initWithView:s parameters:p];
}
- (void)contextMenuInteraction:(UIContextMenuInteraction *)x willDisplayMenuForConfiguration:(UIContextMenuConfiguration *)c animator:(id<UIContextMenuInteractionAnimating>)a {
  id<UITextViewDelegate> d = _view.delegate;
  if ([d respondsToSelector:@selector(textView:textItemMenuWillDisplayForTextItem:animator:)]) [d textView:_view textItemMenuWillDisplayForTextItem:_held animator:a];
}
- (void)contextMenuInteraction:(UIContextMenuInteraction *)x willEndForConfiguration:(UIContextMenuConfiguration *)c animator:(id<UIContextMenuInteractionAnimating>)a {
  id<UITextViewDelegate> d = _view.delegate;
  UIView *s = _shown;
  if (a) [a addCompletion:^{ [s removeFromSuperview]; }]; else [s removeFromSuperview];
  if ([d respondsToSelector:@selector(textView:textItemMenuWillEndForTextItem:animator:)]) [d textView:_view textItemMenuWillEndForTextItem:_held animator:a];
}
@end
