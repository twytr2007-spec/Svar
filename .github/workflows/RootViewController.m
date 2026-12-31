#import "RootViewController.h"
#import "TerminusBridge.h"

@interface RootViewController ()
@property (nonatomic, strong) UITextField *bundleField;
@property (nonatomic, strong) UITextView *logView;
@end

@implementation RootViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];

    UIButton *initBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    initBtn.frame = CGRectMake(16, 60, self.view.bounds.size.width - 32, 44);
    [initBtn setTitle:@"1. تشغيل ثغرة Terminus" forState:UIControlStateNormal];
    [initBtn addTarget:self action:@selector(runExploit) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:initBtn];

    UIButton *allBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    allBtn.frame = CGRectMake(16, 110, self.view.bounds.size.width - 32, 44);
    [allBtn setTitle:@"2. عرض مسارات كل التطبيقات (Data & Bundle)" forState:UIControlStateNormal];
    [allBtn addTarget:self action:@selector(listAllApps) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:allBtn];

    self.bundleField = [[UITextField alloc] initWithFrame:CGRectMake(16, 160, self.view.bounds.size.width - 32, 44)];
    self.bundleField.placeholder = @"أدخل Bundle ID للتطبيق المحذوف";
    self.bundleField.borderStyle = UITextBorderStyleRoundedRect;
    self.bundleField.autocapitalizationType = UITextAutocapitalizationTypeNone;
    [self.view addSubview:self.bundleField];

    UIButton *scanBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    scanBtn.frame = CGRectMake(16, 210, self.view.bounds.size.width - 32, 44);
    [scanBtn setTitle:@"3. البحث عن بقايا التطبيق في /var" forState:UIControlStateNormal];
    [scanBtn addTarget:self action:@selector(scanRemnants) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:scanBtn];

    self.logView = [[UITextView alloc] initWithFrame:CGRectMake(16, 264, self.view.bounds.size.width - 32, self.view.bounds.size.height - 284)];
    self.logView.editable = NO;
    self.logView.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightRegular];
    self.logView.backgroundColor = [UIColor secondarySystemBackgroundColor];
    [self.view addSubview:self.logView];
}

- (void)appendLog:(NSString *)text {
    dispatch_async(dispatch_get_main_queue(), ^{
        self.logView.text = [self.logView.text stringByAppendingFormat:@"%@\n", text];
    });
}

- (void)runExploit {
    BOOL ok = [[TerminusBridge shared] initializeExploit];
    [self appendLog:[NSString stringWithFormat:@"Terminus: %@ (OK=%d)", [[TerminusBridge shared] exploitStatus], ok]];
}

- (void)listAllApps {
    [self appendLog:@"\n=== مسارات التطبيقات ==="];
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        NSFileManager *fm = [NSFileManager defaultManager];
        NSMutableDictionary *apps = [NSMutableDictionary dictionary];

        NSString *dataBase = @"/var/mobile/Containers/Data/Application";
        for (NSString *uuid in [fm contentsOfDirectoryAtPath:dataBase error:nil]) {
            NSString *dir = [dataBase stringByAppendingPathComponent:uuid];
            NSString *metaPath = [dir stringByAppendingPathComponent:@".com.apple.mobile_container_manager.metadata.plist"];
            NSDictionary *meta = [NSDictionary dictionaryWithContentsOfFile:metaPath];
            NSString *bid = meta[@"MCMMetadataIdentifier"];
            if (bid) apps[bid] = @{@"data": dir};
        }

        NSString *bundleBase = @"/var/containers/Bundle/Application";
        for (NSString *uuid in [fm contentsOfDirectoryAtPath:bundleBase error:nil]) {
            NSString *dir = [bundleBase stringByAppendingPathComponent:uuid];
            for (NSString *sub in [fm contentsOfDirectoryAtPath:dir error:nil]) {
                if ([sub hasSuffix:@".app"]) {
                    NSString *appDir = [dir stringByAppendingPathComponent:sub];
                    NSDictionary *info = [NSDictionary dictionaryWithContentsOfFile:[appDir stringByAppendingPathComponent:@"Info.plist"]];
                    NSString *bid = info[@"CFBundleIdentifier"];
                    if (bid) {
                        NSMutableDictionary *e = [apps[bid] mutableCopy] ?: [NSMutableDictionary dictionary];
                        e[@"bundle"] = appDir;
                        apps[bid] = e;
                    }
                }
            }
        }

        for (NSString *bid in apps.allKeys) {
            NSDictionary *e = apps[bid];
            [self appendLog:[NSString stringWithFormat:@"\nBundleID: %@\nData: %@\nBundle: %@", bid, e[@"data"] ?: @"-", e[@"bundle"] ?: @"-"]];
        }
    });
}

- (void)scanRemnants {
    NSString *bid = self.bundleField.text;
    if (bid.length == 0) return;
    [self appendLog:[NSString stringWithFormat:@"\n=== البحث عن بقايا %@ ===", bid]];

    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        NSFileManager *fm = [NSFileManager defaultManager];
        NSMutableArray *hits = [NSMutableArray array];

        NSArray *roots = @[
            @"/var/mobile/Containers/Data/Application",
            @"/var/containers/Bundle/Application",
            @"/var/mobile/Containers/Shared/AppGroup",
            @"/var/mobile/Library/Preferences",
            @"/var/mobile/Library/Caches",
            @"/var/mobile/Library/SplashBoard/Snapshots"
        ];

        for (NSString *root in roots) {
            for (NSString *item in [fm contentsOfDirectoryAtPath:root error:nil]) {
                NSString *full = [root stringByAppendingPathComponent:item];
                if ([item localizedCaseInsensitiveContainsString:bid]) {
                    [hits addObject:full];
                } else {
                    NSString *metaPath = [full stringByAppendingPathComponent:@".com.apple.mobile_container_manager.metadata.plist"];
                    NSDictionary *meta = [NSDictionary dictionaryWithContentsOfFile:metaPath];
                    if ([meta[@"MCMMetadataIdentifier"] isEqualToString:bid]) {
                        [hits addObject:full];
                    }
                }
            }
        }

        if (hits.count == 0) {
            [self appendLog:@"لم يتم العثور على شيء (أو الثغرة لم تتجاوز الحماية)."];
        } else {
            for (NSString *h in hits) {
                [self appendLog:h];
            }
        }
    });
}

@end
