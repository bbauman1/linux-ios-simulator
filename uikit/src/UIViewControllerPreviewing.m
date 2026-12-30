#import "UIKitPrivate.h"
#import <objc/runtime.h>

@implementation UIPreviewAction { @package UIPreviewActionStyle _style; }
@synthesize title = _title;
+ (instancetype)actionWithTitle:(NSString *)t style:(UIPreviewActionStyle)s handler:(void (^)(UIPreviewAction *, UIViewController *))h {
  UIPreviewAction *a = [self new];
  a->_title = [t copy]; a->_style = s; a->_handler = (id)[h copy];
  return a;
}
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation UIPreviewActionGroup { @package NSArray *_actions; UIPreviewActionStyle _style; }
@synthesize title = _title;
+ (instancetype)actionGroupWithTitle:(NSString *)t style:(UIPreviewActionStyle)s actions:(NSArray *)a { UIPreviewActionGroup *g = [self new]; g->_title = [t copy]; g->_style = s; g->_actions = [a copy]; return g; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end

static UIMenuElement *Element(id item, UIViewController *page) {
  if ([item isKindOfClass:[UIPreviewActionGroup class]]) {
    UIPreviewActionGroup *g = item;
    NSMutableArray *all = [NSMutableArray new];
    for (id a in g->_actions) [all addObject:Element(a, page)];
    return [UIMenu menuWithTitle:g.title image:nil identifier:nil options:g->_style == UIPreviewActionStyleDestructive ? UIMenuOptionsDestructive : 0 children:all];
  }
  UIPreviewAction *a = item;
  UIAction *e = [UIAction actionWithTitle:a.title image:nil identifier:nil handler:^(UIAction *x) { if (a.handler) a.handler(a, page); }];
  if (a->_style == UIPreviewActionStyleDestructive) e.attributes = UIMenuElementAttributesDestructive;
  if (a->_style == UIPreviewActionStyleSelected) e.state = UIMenuElementStateOn;
  return e;
}

// One registration: a menu interaction whose preview is the page.
@interface _UIViewControllerPreviewingContext : NSObject <UIViewControllerPreviewing, UIContextMenuInteractionDelegate>
@end
@implementation _UIViewControllerPreviewingContext {
  @package
  UIContextMenuInteraction *_interaction;
  UIGestureRecognizer *_failure;
  __weak UIView *_view; __weak id<UIViewControllerPreviewingDelegate> _delegate;
  UIViewController *_page;
}
@synthesize sourceRect = _sourceRect;
- (UIView *)sourceView { return _view; }
- (id<UIViewControllerPreviewingDelegate>)delegate { return _delegate; }
- (UIGestureRecognizer *)previewingGestureRecognizerForFailureRelationship { return _failure ?: (_failure = [UIGestureRecognizer new]); }
- (UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)i configurationForMenuAtLocation:(CGPoint)p {
  _sourceRect = _view.bounds;
  UIViewController *page = _page = [_delegate previewingContext:self viewControllerForLocation:p];
  if (!page) return nil;
  return [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:^UIViewController *{ return page; } actionProvider:^UIMenu *(NSArray *suggested) {
    NSMutableArray *all = [NSMutableArray new];
    for (id item in page.previewActionItems) [all addObject:Element(item, page)];
    return [UIMenu menuWithTitle:@"" children:all];
  }];
}
// The part of the view that the app named, such as a row of a table.
static UIView *PartAt(UIView *v, UIView *top, CGRect r) {
  for (UIView *s in v.subviews) {
    CGRect f = [s convertRect:s.bounds toView:top];
    if (!s.hidden && fabs(f.origin.x - r.origin.x) + fabs(f.origin.y - r.origin.y) + fabs(f.size.width - r.size.width) + fabs(f.size.height - r.size.height) < 2) return s;
    UIView *found = PartAt(s, top, r);
    if (found) return found;
  }
  return nil;
}
- (UITargetedPreview *)contextMenuInteraction:(UIContextMenuInteraction *)i configuration:(UIContextMenuConfiguration *)c highlightPreviewForItemWithIdentifier:(id<NSCopying>)n {
  UIView *part = CGRectEqualToRect(_sourceRect, _view.bounds) ? nil : PartAt(_view, _view, _sourceRect) ?: [_view hitTest:CGPointMake(CGRectGetMidX(_sourceRect), CGRectGetMidY(_sourceRect)) withEvent:nil];
  return part ? [[UITargetedPreview alloc] initWithView:part] : nil;
}
- (void)contextMenuInteraction:(UIContextMenuInteraction *)i willPerformPreviewActionForMenuWithConfiguration:(UIContextMenuConfiguration *)c animator:(id<UIContextMenuInteractionCommitAnimating>)a {
  UIViewController *page = _page;
  [a addCompletion:^{ if (page) [self->_delegate previewingContext:self commitViewController:page]; }];
}
- (void)contextMenuInteraction:(UIContextMenuInteraction *)i willEndForConfiguration:(UIContextMenuConfiguration *)c animator:(id<UIContextMenuInteractionAnimating>)a { _page = nil; }
@end

@implementation UIViewController (UIViewControllerPreviewingRegistration)
- (NSArray *)previewActionItems { return @[]; }
- (NSMutableArray *)simPreviewing {
  NSMutableArray *a = objc_getAssociatedObject(self, @selector(simPreviewing));
  if (!a) objc_setAssociatedObject(self, @selector(simPreviewing), a = [NSMutableArray new], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  return a;
}
- (id<UIViewControllerPreviewing>)registerForPreviewingWithDelegate:(id<UIViewControllerPreviewingDelegate>)d sourceView:(UIView *)v {
  _UIViewControllerPreviewingContext *c = [_UIViewControllerPreviewingContext new];
  c->_view = v; c->_delegate = d;
  [v addInteraction:c->_interaction = [[UIContextMenuInteraction alloc] initWithDelegate:c]];
  [self.simPreviewing addObject:c];
  return c;
}
- (void)unregisterForPreviewingWithContext:(id<UIViewControllerPreviewing>)p {
  _UIViewControllerPreviewingContext *c = (id)p;
  if (![self.simPreviewing containsObject:c]) return;
  [c->_view removeInteraction:c->_interaction];
  [self.simPreviewing removeObject:c];
}
@end
