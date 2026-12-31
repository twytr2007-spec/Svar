#import "TerminusBridge.h"
#import <dlfcn.h>

@implementation TerminusBridge {
    BOOL _initialized;
    NSString *_status;
}

+ (instancetype)shared {
    static TerminusBridge *inst;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ inst = [TerminusBridge new]; });
    return inst;
}

- (BOOL)initializeExploit {
    if (_initialized) return YES;
    NSArray *syms = @[@"krw_init", @"terminus_init", @"exploit_init", @"kexploit_init"];
    for (NSString *s in syms) {
        void *h = dlsym(RTLD_DEFAULT, s.UTF8String);
        if (h) {
            int (*fn)(void) = (int (*)(void))h;
            int r = fn();
            _status = [NSString stringWithFormat:@"%@() -> %d", s, r];
            _initialized = (r == 0);
            return _initialized;
        }
    }
    _status = @"لم يتم العثور على دالة تهيئة Terminus";
    return NO;
}

- (NSString *)exploitStatus {
    return _status ?: @"Not initialized";
}

@end
