// The parts of UITextInput that text fields and text views share. Included inside both implementations.
// Text runs left to right here, so left is backward.
@synthesize inputDelegate = _inputDelegate, tokenizer = _tokenizer, selectionAffinity = _selectionAffinity;
- (id<UITextInputTokenizer>)tokenizer { return _tokenizer ?: (_tokenizer = [[UITextInputStringTokenizer alloc] initWithTextInput:self]); }
- (UITextPosition *)closestPositionToPoint:(CGPoint)p withinRange:(UITextRange *)r {
  NSInteger at = [self closestPositionToPoint:p]->_at;
  return SIMPosition(MAX((NSInteger)r.simRange.location, MIN(at, (NSInteger)NSMaxRange(r.simRange))));
}
- (UITextRange *)characterRangeAtPoint:(CGPoint)p {
  NSString *all = [self textInRange:[self textRangeFromPosition:self.beginningOfDocument toPosition:self.endOfDocument]];
  NSUInteger at = (NSUInteger)[self closestPositionToPoint:p]->_at;
  if (at && p.x < [self caretRectForPosition:SIMPosition((NSInteger)at)].origin.x) at--;
  return at < all.length ? SIMTextRange([all rangeOfComposedCharacterSequenceAtIndex:at]) : nil;
}
- (UITextPosition *)positionFromPosition:(UITextPosition *)p inDirection:(UITextLayoutDirection)d offset:(NSInteger)n {
  if (d == UITextLayoutDirectionLeft || d == UITextLayoutDirectionRight) return [self positionFromPosition:p offset:d == UITextLayoutDirectionLeft ? -n : n];
  for (; n > 0; n--) {
    CGRect c = [self caretRectForPosition:p];
    UITextPosition *q = [self closestPositionToPoint:CGPointMake(c.origin.x, d == UITextLayoutDirectionUp ? c.origin.y - 2 : CGRectGetMaxY(c) + 2)];
    CGFloat y = [self caretRectForPosition:q].origin.y;
    if (d == UITextLayoutDirectionUp ? y >= c.origin.y : y <= c.origin.y) return nil;  // no such line
    p = q;
  }
  return p;
}
- (UITextPosition *)positionWithinRange:(UITextRange *)r farthestInDirection:(UITextLayoutDirection)d { return d == UITextLayoutDirectionLeft || d == UITextLayoutDirectionUp ? r.start : r.end; }
- (UITextRange *)characterRangeByExtendingPosition:(UITextPosition *)p inDirection:(UITextLayoutDirection)d {
  UITextPosition *q = [self positionFromPosition:p inDirection:d offset:1];
  return q ? [self textRangeFromPosition:p toPosition:q] : nil;
}
- (NSWritingDirection)baseWritingDirectionForPosition:(UITextPosition *)p inDirection:(UITextStorageDirection)d { return NSWritingDirectionLeftToRight; }
- (void)setBaseWritingDirection:(NSWritingDirection)w forRange:(UITextRange *)r {}
- (void)beginFloatingCursorAtPoint:(CGPoint)p { [self updateFloatingCursorAtPoint:p]; }
- (void)updateFloatingCursorAtPoint:(CGPoint)p {
  UITextPosition *at = self.isFirstResponder ? [self closestPositionToPoint:p] : nil;
  if (at) self.selectedTextRange = [self textRangeFromPosition:at toPosition:at];
}
- (void)endFloatingCursor {}
