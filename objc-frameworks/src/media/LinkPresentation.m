#import <LinkPresentation/LinkPresentation.h>
#import <dispatch/dispatch.h>
NSErrorDomain const LPErrorDomain = @"LPErrorDomain";
@implementation LPLinkMetadata
- (id)copyWithZone:(NSZone *)zone {
    LPLinkMetadata *c = [LPLinkMetadata new];
    c.originalURL = _originalURL; c.URL = _URL; c.title = _title; c.iconProvider = _iconProvider; c.imageProvider = _imageProvider; c.videoProvider = _videoProvider; c.remoteVideoURL = _remoteVideoURL;
    return c;
}
@end
@implementation LPMetadataProvider { BOOL _started, _cancelled; }
- (instancetype)init { if ((self = [super init])) { _shouldFetchSubresources = YES; _timeout = 30; } return self; }
- (void)startFetchingMetadataForURL:(NSURL *)url completionHandler:(void (^)(LPLinkMetadata *, NSError *))handler {
    if (_started) [NSException raise:NSInternalInconsistencyException format:@"Trying to start fetching on an LPMetadataProvider that has already started."];
    _started = YES;
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        handler(nil, [NSError errorWithDomain:LPErrorDomain code:self->_cancelled ? LPErrorMetadataFetchCancelled : LPErrorMetadataFetchFailed userInfo:nil]);
    });
}
- (void)startFetchingMetadataForRequest:(NSURLRequest *)request completionHandler:(void (^)(LPLinkMetadata *, NSError *))handler { [self startFetchingMetadataForURL:request.URL completionHandler:handler]; }
- (void)cancel { _cancelled = YES; }
@end
@implementation LPLinkView { UILabel *_title, *_host; }
- (instancetype)initWithMetadata:(LPLinkMetadata *)metadata {
    if ((self = [super initWithFrame:CGRectZero])) {
        self.backgroundColor = UIColor.secondarySystemBackgroundColor;
        self.layer.cornerRadius = 12; self.clipsToBounds = YES;
        _title = [UILabel new]; _title.font = [UIFont boldSystemFontOfSize:15]; _title.numberOfLines = 2;
        _host = [UILabel new]; _host.font = [UIFont systemFontOfSize:13]; _host.textColor = UIColor.secondaryLabelColor;
        [self addSubview:_title]; [self addSubview:_host];
        self.metadata = metadata;
    }
    return self;
}
- (instancetype)initWithURL:(NSURL *)url { LPLinkMetadata *m = [LPLinkMetadata new]; m.originalURL = m.URL = url; return [self initWithMetadata:m]; }
- (void)setMetadata:(LPLinkMetadata *)metadata {
    _metadata = [metadata copy];
    _host.text = (metadata.URL ?: metadata.originalURL).host;
    _title.text = metadata.title ?: _host.text;
    [self setNeedsLayout];
}
- (CGSize)sizeThatFits:(CGSize)size {
    CGFloat width = size.width > 24 ? size.width - 24 : 276;
    CGSize title = [_title sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)], host = [_host sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)];
    return CGSizeMake(MIN(width, MAX(title.width, host.width)) + 24, title.height + host.height + 22);
}
- (CGSize)intrinsicContentSize { return [self sizeThatFits:CGSizeZero]; }
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = MAX(0, self.bounds.size.width - 24);
    CGFloat title = [_title sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height;
    _title.frame = CGRectMake(12, 10, width, title);
    _host.frame = CGRectMake(12, 12 + title, width, [_host sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height);
}
@end
