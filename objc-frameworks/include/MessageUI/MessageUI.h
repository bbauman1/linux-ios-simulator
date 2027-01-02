#pragma once
// Writing mail and messages. There is no account here, as on a new simulator, so both kinds of page say that they can't be sent.
#import <UIKit/UIKit.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, MFMailComposeResult) { MFMailComposeResultCancelled, MFMailComposeResultSaved, MFMailComposeResultSent, MFMailComposeResultFailed };
typedef NS_ENUM(NSInteger, MessageComposeResult) { MessageComposeResultCancelled, MessageComposeResultSent, MessageComposeResultFailed };
FOUNDATION_EXPORT NSString *const MFMailComposeErrorDomain;
enum { MFMailComposeErrorCodeSaveFailed, MFMailComposeErrorCodeSendFailed };
@class MFMailComposeViewController, MFMessageComposeViewController;

@protocol MFMailComposeViewControllerDelegate <NSObject>
@optional
- (void)mailComposeController:(MFMailComposeViewController *)controller didFinishWithResult:(MFMailComposeResult)result error:(nullable NSError *)error;
@end
@protocol MFMessageComposeViewControllerDelegate <NSObject>
- (void)messageComposeViewController:(MFMessageComposeViewController *)controller didFinishWithResult:(MessageComposeResult)result;
@end

/// Shown anyway, it is an empty page that can be cancelled.
@interface MFMailComposeViewController : UINavigationController
@property(nonatomic, weak, nullable) id<MFMailComposeViewControllerDelegate> mailComposeDelegate;
+ (BOOL)canSendMail;
- (void)setSubject:(NSString *)subject;
- (void)setToRecipients:(nullable NSArray<NSString *> *)recipients;
- (void)setCcRecipients:(nullable NSArray<NSString *> *)recipients;
- (void)setBccRecipients:(nullable NSArray<NSString *> *)recipients;
- (void)setMessageBody:(NSString *)body isHTML:(BOOL)isHTML;
- (void)addAttachmentData:(NSData *)attachment mimeType:(NSString *)mimeType fileName:(NSString *)filename;
- (void)setPreferredSendingEmailAddress:(NSString *)address;
@end
@interface MFMessageComposeViewController : UINavigationController
@property(nonatomic, weak, nullable) id<MFMessageComposeViewControllerDelegate> messageComposeDelegate;
@property(nonatomic, copy, nullable) NSArray<NSString *> *recipients;
@property(nonatomic, copy, nullable) NSString *subject, *body;
+ (BOOL)canSendText;
+ (BOOL)canSendSubject;
+ (BOOL)canSendAttachments;
+ (BOOL)isSupportedAttachmentUTI:(NSString *)uti;
- (BOOL)addAttachmentURL:(NSURL *)url withAlternateFilename:(nullable NSString *)name;
- (BOOL)addAttachmentData:(NSData *)data typeIdentifier:(NSString *)uti filename:(NSString *)filename;
@end
NS_ASSUME_NONNULL_END
