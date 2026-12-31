#import "TerminusBridge.h"
#import "krw.h"   // تضمين الرأس الصحيح
#import <dlfcn.h>

// إعلانات weak لأسماء دوال KASLR المحتملة
extern int kaslr_init(void) __attribute__((weak));
extern int resolve_kaslr(void) __attribute__((weak));
extern int kernel_slide_init(void) __attribute__((weak));

// إعلانات weak لأسماء دوال Terminus الشائعة (للاحتياط)
extern int krw_init(void) __attribute__((weak));
extern int terminus_init(void) __attribute__((weak));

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

    // الخطوة 1: تجاوز KASLR أولاً
    if (kaslr_init) {
        int r = kaslr_init();
        if (r != 0) {
            _status = [NSString stringWithFormat:@"kaslr_init() -> %d (فشل)", r];
            return NO;
        }
    } else if (resolve_kaslr) {
        int r = resolve_kaslr();
        if (r != 0) {
            _status = [NSString stringWithFormat:@"resolve_kaslr() -> %d (فشل)", r];
            return NO;
        }
    } else if (kernel_slide_init) {
        int r = kernel_slide_init();
        if (r != 0) {
            _status = [NSString stringWithFormat:@"kernel_slide_init() -> %d (فشل)", r];
            return NO;
        }
    } else {
        // محاولة البحث الديناميكي عن دوال KASLR
        NSArray<NSString *> *kaslrSyms = @[@"kaslr_init", @"resolve_kaslr", @"kernel_slide_init"];
        for (NSString *s in kaslrSyms) {
            void *h = dlsym(RTLD_DEFAULT, s.UTF8String);
            if (h) {
                int (*fn)(void) = (int (*)(void))h;
                int res = fn();
                if (res != 0) {
                    _status = [NSString stringWithFormat:@"dlsym(%@) -> %d (فشل)", s, res];
                    return NO;
                }
                break;
            }
        }
    }

    // الخطوة 2: تهيئة krw_init بعد نجاح KASLR
    int r = krw_init();
    if (r == 0) {
        _status = @"krw_init() -> 0 (نجاح)";
        _initialized = YES;
        return YES;
    } else {
        _status = [NSString stringWithFormat:@"krw_init() -> %d (فشل)", r];
    }

    return NO;
}

- (BOOL)escapeSandbox {
    return _initialized;
}

- (NSString *)exploitStatus {
    return _status ?: @"Not initialized";
}

@end
