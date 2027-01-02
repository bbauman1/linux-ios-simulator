#import <MessageUI/MessageUI.h>

NSString *const MFMailComposeErrorDomain = @"MFMailComposeErrorDomain";

/// An empty page with a button to leave it.
static void fill(UINavigationController *page) {
  UIViewController *root = [UIViewController new];
  root.title = @"New Message";
  root.view.backgroundColor = UIColor.systemBackgroundColor;
  root.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel target:page action:@selector(simCancel)];
  page.viewControllers = @[ root ];
}
@implementation MFMailComposeViewController
+ (BOOL)canSendMail { return NO; }
- (instancetype)init {
  if ((self = [super initWithNibName:nil bundle:nil])) fill(self);
  return self;
}
- (void)simCancel {
  id<MFMailComposeViewControllerDelegate> delegate = self.mailComposeDelegate;
  if ([delegate respondsToSelector:@selector(mailComposeController:didFinishWithResult:error:)]) [delegate mailComposeController:self didFinishWithResult:MFMailComposeResultCancelled error:nil];
}
- (void)setSubject:(NSString *)subject {}
- (void)setToRecipients:(NSArray *)recipients {}
- (void)setCcRecipients:(NSArray *)recipients {}
- (void)setBccRecipients:(NSArray *)recipients {}
- (void)setMessageBody:(NSString *)body isHTML:(BOOL)isHTML {}
- (void)addAttachmentData:(NSData *)attachment mimeType:(NSString *)mimeType fileName:(NSString *)filename {}
- (void)setPreferredSendingEmailAddress:(NSString *)address {}
@end
@implementation MFMessageComposeViewController
+ (BOOL)canSendText { return NO; }
+ (BOOL)canSendSubject { return NO; }
+ (BOOL)canSendAttachments { return NO; }
+ (BOOL)isSupportedAttachmentUTI:(NSString *)uti { return NO; }
- (instancetype)init {
  if ((self = [super initWithNibName:nil bundle:nil])) fill(self);
  return self;
}
- (void)simCancel { [self.messageComposeDelegate messageComposeViewController:self didFinishWithResult:MessageComposeResultCancelled]; }
- (BOOL)addAttachmentURL:(NSURL *)url withAlternateFilename:(NSString *)name { return NO; }
- (BOOL)addAttachmentData:(NSData *)data typeIdentifier:(NSString *)uti filename:(NSString *)filename { return NO; }
@end
