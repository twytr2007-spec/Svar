#ifndef rootfs_h
#define rootfs_h
#import <Foundation/Foundation.h>

NSArray<NSString *> *rootfs_list_directory(NSString *path);
NSData *rootfs_read_file(NSString *path);
BOOL rootfs_write_file(NSString *path, NSData *data);
#endif
