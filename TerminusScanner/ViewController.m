#import <UIKit/UIKit.h>
#import "Credential/terminus_credential.h"
#import "RootFS/rootfs.h"

@interface ViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITextField *bundleField;
@property (nonatomic, strong) UIButton *searchButton;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSMutableArray<NSDictionary *> *results;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];
    self.results = [NSMutableArray array];

    self.bundleField = [[UITextField alloc] initWithFrame:CGRectMake(20, 100, self.view.bounds.size.width-40, 40)];
    self.bundleField.placeholder = @"أدخل Bundle ID (مثال: com.apple.mobilesafari)";
    self.bundleField.borderStyle = UITextBorderStyleRoundedRect;
    [self.view addSubview:self.bundleField];

    self.searchButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.searchButton.frame = CGRectMake(20, 150, self.view.bounds.size.width-40, 40);
    [self.searchButton setTitle:@"بحث عن المسارات والآثار" forState:UIControlStateNormal];
    [self.searchButton addTarget:self action:@selector(searchTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.searchButton];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectMake(0, 200, self.view.bounds.size.width, self.view.bounds.size.height-200)];
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    [self.view addSubview:self.tableView];
}

- (void)searchTapped {
    [self.results removeAllObjects];
    [self.tableView reloadData];

    NSString *bundleID = self.bundleField.text.length ? self.bundleField.text : @"com.apple.mobilesafari";

    // 1. رفع الصلاحيات
    if (!terminus_is_root()) {
        if (!terminus_elevate_to_root()) {
            [self showAlert:@"فشل رفع الصلاحيات" message:@"تأكد من توافق جهازك/إصدارك مع Terminus."];
            return;
        }
    }

    // 2. المسارات الأساسية
    NSArray *basePaths = @[
        @"/var/mobile/Containers/Data/Application",
        @"/var/containers/Bundle/Application",
        @"/var/mobile/Library/Preferences",
        @"/var/mobile/Library/Caches"
    ];

    for (NSString *base in basePaths) {
        NSArray *items = rootfs_list_directory(base);
        for (NSString *item in items) {
            NSString *fullPath = [base stringByAppendingPathComponent:item];
            NSString *foundBundle = [self extractBundleIDFromPath:fullPath base:base];
            if (foundBundle && [foundBundle isEqualToString:bundleID]) {
                [self.results addObject:@{@"path": fullPath, @"type": [self typeForBase:base]}];
            }
        }
    }

    if (self.results.count == 0) {
        [self.results addObject:@{@"path": @"لم يتم العثور على مسارات مباشرة. قد يكون التطبيق محذوفًا ولكن آثاره باقية في هذه المسارات.", @"type": @"معلومة"}];
    }

    [self.tableView reloadData];
}

- (NSString *)extractBundleIDFromPath:(NSString *)path base:(NSString *)base {
    if ([base containsString:@"Preferences"] || [base containsString:@"Caches"]) {
        return [path.lastPathComponent stringByDeletingPathExtension];
    }
    NSString *metadataPath = [path stringByAppendingPathComponent:@".com.apple.mobile_container_manager.metadata.plist"];
    NSDictionary *meta = [NSDictionary dictionaryWithContentsOfFile:metadataPath];
    return meta[@"MCMMetadataIdentifier"];
}

- (NSString *)typeForBase:(NSString *)base {
    if ([base containsString:@"Data/Application"]) return @"Data Container";
    if ([base containsString:@"Bundle/Application"]) return @"Bundle Container";
    if ([base containsString:@"Preferences"]) return @"Preferences";
    if ([base containsString:@"Caches"]) return @"Cache";
    return @"Unknown";
}

- (void)showAlert:(NSString *)title message:(NSString *)msg {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:msg preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"حسنًا" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

#pragma mark - UITableView
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.results.count; }
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"cell"];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"cell"];
    NSDictionary *item = self.results[indexPath.row];
    cell.textLabel.text = item[@"path"];
    cell.detailTextLabel.text = item[@"type"];
    return cell;
}
@end
