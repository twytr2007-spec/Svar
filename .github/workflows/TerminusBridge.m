#import "TerminusBridge.h"
#import "krw.h"   // هذا هو الإصلاح الأساسي: تضمين الرأس مباشرة
#import <dlfcn.h>

// إعلانات weak لأسماء دوال Terminus الشائعة (للاحتياط)
extern int krw_init(void) __attribute__((weak));
extern int terminus_init(void) __attribute__((weak));
extern int kexploit_init(void) __attribute__((weak));
extern int exploit_init(void) __attribute__((weak));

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

    // 1. محاولة استدعاء الدالة مباشرة (الطريقة الأضمن)
    int r = krw_init();
    if (r == 0) {
        _status = @"krw_init() -> 0 (نجاح)";
        _initialized = YES;
        return YES;
    } else {
        _status = [NSString stringWithFormat:@"krw_init() -> %d (فشل)", r];
    }

    // 2. إذا فشلت الطريقة المباشرة، نجرب البحث الديناميكي
    NSArray<NSString *> *syms = @[@"terminus_init", @"exploit_init", @"kexploit_init"];
    for (NSString *s in syms) {
        void *h = dlsym(RTLD_DEFAULT, s.UTF8String);
        if (h) {
            int (*fn)(void) = (int (*)(void))h;
            int res = fn();
            _status = [NSString stringWithFormat:@"dlsym(%@) -> %d", s, res];
            _initialized = (res == 0);
            return _initialized;
        }
    }

    return NO;
}

// ... باقي الكود كما هو (escapeSandbox و exploitStatus) ...
- (BOOL)escapeSandbox {
    // يمكن إضافة استدعاء لدالة تجاوز الساندبوكس إن وجدت
    return _initialized;
}

- (NSString *)exploitStatus {
    return _status ?: @"Not initialized";
}

@end
