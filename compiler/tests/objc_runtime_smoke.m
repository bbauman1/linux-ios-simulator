#import <Foundation/Foundation.h>
@interface Control : NSObject { __weak id _t; SEL _a; }
@property(nonatomic,copy) NSString *title;
- (void)addTarget:(id)t action:(SEL)a; - (void)fire;
@end
@implementation Control
- (void)addTarget:(id)t action:(SEL)a { _t=t; _a=a; }
- (void)fire { id t=_t; ((void(*)(id,SEL,id))[t methodForSelector:_a])(t,_a,self); }
@end
@interface VC : NSObject @property int taps; @end
@implementation VC
- (void)tapped:(Control*)c { self.taps++; c.title=@"tapped"; }
- (void)observeValueForKeyPath:(NSString*)k ofObject:(id)o change:(NSDictionary*)c context:(void*)x { printf("KVO %s -> %s\n",k.UTF8String,[[o title] UTF8String]); }
@end
int main(){ @autoreleasepool {
 Control*c=[Control new]; VC*v=[VC new];
 [c addObserver:v forKeyPath:@"title" options:NSKeyValueObservingOptionNew context:0];
 [c addTarget:v action:@selector(tapped:)]; [c fire];
 printf("taps=%d\n",v.taps); [c removeObserver:v forKeyPath:@"title"];
 void(^b)(void)=^{ printf("block %d\n",v.taps); }; b(); } }
