#import <Foundation/Foundation.h>

@interface TerminusBridge : NSObject
+ (instancetype)shared;
- (BOOL)initializeExploit;
- (NSString *)exploitStatus;
@end
