#import "rootfs.h"
#import <dirent.h>
#import <sys/stat.h>

NSArray<NSString *> *rootfs_list_directory(NSString *path) {
    NSMutableArray *items = [NSMutableArray array];
    DIR *dir = opendir(path.UTF8String);
    if (!dir) return items;
    struct dirent *entry;
    while ((entry = readdir(dir)) != NULL) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0) continue;
        [items addObject:[NSString stringWithUTF8String:entry->d_name]];
    }
    closedir(dir);
    return items;
}

NSData *rootfs_read_file(NSString *path) {
    int fd = open(path.UTF8String, O_RDONLY);
    if (fd < 0) return nil;
    NSMutableData *data = [NSMutableData data];
    uint8_t buf[4096];
    ssize_t n;
    while ((n = read(fd, buf, sizeof(buf))) > 0) [data appendBytes:buf length:n];
    close(fd);
    return data;
}

BOOL rootfs_write_file(NSString *path, NSData *data) {
    int fd = open(path.UTF8String, O_WRONLY | O_CREAT | O_TRUNC, 0644);
    if (fd < 0) return NO;
    ssize_t written = write(fd, data.bytes, data.length);
    close(fd);
    return written == (ssize_t)data.length;
}
