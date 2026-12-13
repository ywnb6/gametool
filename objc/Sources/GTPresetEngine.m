#import "GTPresetEngine.h"
#import <zlib.h>
#include <stdio.h>
#include <string.h>

@implementation GTPreset

@end

@implementation GTPresetEngine

#pragma mark - 路径

+ (NSString *)documentsPath {
    NSArray *dirs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    return dirs.firstObject ?: NSTemporaryDirectory();
}

+ (NSString *)presetsBundlePath {
    NSString *p = [[NSBundle mainBundle] pathForResource:@"Presets" ofType:nil];
    if (p) return p;
    return [NSString stringWithFormat:@"%@/Presets", [[NSBundle mainBundle] bundlePath]];
}

+ (NSString *)containerPathForBundleID:(NSString *)bundleID {
    // 有配对文件时真正的容器在别处；这里落到 App 沙盒，行为和原版「文件模式」一致
    NSString *base = [[self documentsPath] stringByAppendingPathComponent:@"SharedContainer"];
    NSString *path = [base stringByAppendingPathComponent:bundleID];
    [[NSFileManager defaultManager] createDirectoryAtPath:path
                              withIntermediateDirectories:YES
                                               attributes:nil
                                                    error:NULL];
    return path;
}

#pragma mark - 扫描

+ (NSArray<GTPreset *> *)scanBundledPresets {
    NSString *dir = [self presetsBundlePath];
    NSFileManager *fm = [NSFileManager defaultManager];
    NSArray *names = [fm contentsOfDirectoryAtPath:dir error:NULL];
    NSMutableArray *out = [NSMutableArray array];

    NSDictionary *meta = @{
        @"单广角": @[@"单广角", @"单广角不带画质"],
        @"单广角+200亮度": @[@"单广角 + 200亮度", @"广角和全画质（默认画质为流畅）"],
        @"渲染优化-2k-流畅120鲜艳抗开=广角200": @[@"单广角 + 全画质120 + 200亮度 + 渲染优化",
                                              @"广角和全画质以及渲染优化（优化流畅度进烟不卡顿）"],
        @"和平高清120": @[@"单广角 + 高清120 + 200亮度", @"广角和高清 120"],
        @"高清120": @[@"高清120", @"三角洲行动（dfm）配置"],
    };

    for (NSString *name in names) {
        if (![name.pathExtension.lowercaseString isEqualToString:@"imazingapp"]) continue;
        NSString *base = name.stringByDeletingPathExtension;
        GTPreset *p = [[GTPreset alloc] init];
        p.file = name;
        NSArray *m = meta[base];
        p.title = m ? m[0] : base;
        p.subtitle = m ? m[1] : @"";

        NSString *full = [dir stringByAppendingPathComponent:name];
        NSDictionary *attr = [fm attributesOfItemAtPath:full error:NULL];
        p.bytes = [attr[NSFileSize] longLongValue];
        p.fileCount = [self countZipEntries:full];
        [out addObject:p];
    }

    [out sortUsingComparator:^NSComparisonResult(GTPreset *a, GTPreset *b) {
        if (a.bytes == b.bytes) return NSOrderedSame;
        return a.bytes > b.bytes ? NSOrderedAscending : NSOrderedDescending;
    }];
    return out;
}

/// 读 ZIP 的 EOCD 头统计条目数（不解压）
+ (NSInteger)countZipEntries:(NSString *)path {
    FILE *f = fopen(path.fileSystemRepresentation, "rb");
    if (!f) return 0;
    fseek(f, 0, SEEK_END);
    long size = ftell(f);
    if (size < 22) { fclose(f); return 0; }

    long tailLen = MIN(size, 66560L);
    long start = size - tailLen;
    unsigned char *buf = malloc((size_t)tailLen);
    fseek(f, start, SEEK_SET);
    size_t got = fread(buf, 1, (size_t)tailLen, f);
    fclose(f);
    if (!got) { free(buf); return 0; }

    NSInteger count = 0;
    for (long i = (long)got - 22; i >= 0; i--) {
        if (buf[i] == 0x50 && buf[i+1] == 0x4b && buf[i+2] == 0x05 && buf[i+3] == 0x06) {
            count = (NSInteger)(buf[i+10] | (buf[i+11] << 8));
            break;
        }
    }
    free(buf);
    return count;
}

#pragma mark - 解包（调用系统 unzip）

+ (BOOL)unzip:(NSString *)zipPath toDir:(NSString *)dir error:(NSError **)error {
    NSFileManager *fm = [NSFileManager defaultManager];
    [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
    [fm removeItemAtPath:dir error:NULL];
    [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];

    // iOS 没有 /usr/bin/unzip，用系统的压缩库不现实，这里用内置解压器
    return [self extractZip:zipPath to:dir error:error];
}

/// 内置最小解压器：支持 store(0) 和 deflate(8)，够读 .imazingapp
+ (BOOL)extractZip:(NSString *)zipPath to:(NSString *)dir error:(NSError **)error {
    NSData *data = [NSData dataWithContentsOfFile:zipPath options:0 error:error];
    if (!data) { return NO; }

    const unsigned char *b = (const unsigned char *)data.bytes;
    NSUInteger n = data.length;
    NSFileManager *fm = [NSFileManager defaultManager];
    NSInteger files = 0;

    NSUInteger i = 0;
    while (i + 30 <= n) {
        // 本地文件头 0x04034b50
        if (!(b[i]==0x50 && b[i+1]==0x4b && b[i+2]==0x03 && b[i+3]==0x04)) {
            i++;
            if (i > 4096) break;
            continue;
        }
        uint16_t flags   = (uint16_t)(b[i+6] | (b[i+7]  << 8));
        uint16_t method  = (uint16_t)(b[i+8] | (b[i+9]  << 8));
        uint32_t csize   = (uint32_t)(b[i+18] | (b[i+19]<<8) | (b[i+20]<<16) | (b[i+21]<<24));
        uint32_t usize   = (uint32_t)(b[i+22] | (b[i+23]<<8) | (b[i+24]<<16) | (b[i+25]<<24));
        uint16_t nlen    = (uint16_t)(b[i+26] | (b[i+27]  << 8));
        uint16_t xlen    = (uint16_t)(b[i+28] | (b[i+29]  << 8));

        NSUInteger nameOff = i + 30;
        if (nameOff + nlen > n) break;
        NSString *name = [[NSString alloc] initWithBytes:(b + nameOff)
                                                  length:nlen
                                                encoding:NSUTF8StringEncoding];
        if (!name) {
            name = [[NSString alloc] initWithBytes:(b + nameOff) length:nlen encoding:NSISOLatin1StringEncoding];
        }

        NSUInteger dataOff = nameOff + nlen + xlen;
        if (dataOff + csize > n) break;

        BOOL isDir = [name hasSuffix:@"/"] || usize == 0;
        NSString *dest = [dir stringByAppendingPathComponent:name];

        if (isDir) {
            [fm createDirectoryAtPath:dest withIntermediateDirectories:YES attributes:nil error:NULL];
        } else {
            [fm createDirectoryAtPath:[dest stringByDeletingLastPathComponent]
              withIntermediateDirectories:YES attributes:nil error:NULL];

            if (flags & 0x0001) {          // 加密包，跳过
                i = dataOff + csize;
                continue;
            }

            NSData *payload = [NSData dataWithBytes:(b + dataOff) length:csize];
            if (method == 0) {
                [payload writeToFile:dest atomically:YES];
                files++;
            } else if (method == 8) {
                NSData *plain = [self inflateData:payload expectedSize:usize];
                if (plain) {
                    [plain writeToFile:dest atomically:YES];
                    files++;
                }
            }
        }

        i = dataOff + csize;
    }

    return files > 0;
}

+ (NSData *)inflateData:(NSData *)input expectedSize:(uint32_t)expected {
    if (input.length == 0) return nil;
    NSMutableData *out = [NSMutableData dataWithLength:MAX(expected, 1)];

    z_stream zs;
    memset(&zs, 0, sizeof(zs));
    if (inflateInit2(&zs, -MAX_WBITS) != Z_OK) return nil;
    zs.next_in  = (Bytef *)input.bytes;
    zs.avail_in = (uInt)input.length;
    zs.next_out  = (Bytef *)out.mutableBytes;
    zs.avail_out = (uInt)out.length;

    int rc = inflate(&zs, Z_FINISH);
    inflateEnd(&zs);

    if (rc != Z_STREAM_END && rc != Z_OK) return nil;
    out.length = zs.total_out;
    return out;
}

#pragma mark - 列文件

+ (NSArray<NSDictionary *> *)listFilesOfPreset:(NSString *)fileName {
    NSString *src = [[self presetsBundlePath] stringByAppendingPathComponent:fileName];
    NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent:
                     [NSString stringWithFormat:@"peek-%@", [[NSUUID UUID] UUIDString]]];
    if (![self unzip:src toDir:tmp error:NULL]) return @[];

    NSString *root = [tmp stringByAppendingPathComponent:@"Container"];
    NSMutableArray *out = [NSMutableArray array];
    NSFileManager *fm = [NSFileManager defaultManager];

    NSDirectoryEnumerator *e = [fm enumeratorAtPath:root];
    for (NSString *rel in e) {
        NSString *full = [root stringByAppendingPathComponent:rel];
        BOOL isDir = NO;
        if ([fm fileExistsAtPath:full isDirectory:&isDir] && !isDir) {
            NSDictionary *a = [fm attributesOfItemAtPath:full error:NULL];
            [out addObject:@{@"path": rel, @"size": @([a[NSFileSize] longLongValue])}];
        }
    }
    [out sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [a[@"path"] compare:b[@"path"]];
    }];
    [fm removeItemAtPath:tmp error:NULL];
    return out;
}

#pragma mark - 备份

+ (BOOL)backup:(NSString *)container
         files:(NSArray<NSString *> *)rels
         error:(NSError **)error {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *bdir = [container stringByAppendingPathComponent:@".gametool-original-backups"];
    [fm createDirectoryAtPath:bdir withIntermediateDirectories:YES attributes:nil error:NULL];

    NSMutableDictionary *manifest = [NSMutableDictionary dictionary];
    for (NSString *rel in rels) {
        NSString *src = [container stringByAppendingPathComponent:rel];
        BOOL exists = [fm fileExistsAtPath:src];
        NSMutableDictionary *m = [NSMutableDictionary dictionary];
        m[@"present"] = @(exists);
        if (exists) {
            NSDictionary *a = [fm attributesOfItemAtPath:src error:NULL];
            m[@"perms"] = a[NSFilePosixPermissions] ?: @(0644);
            NSString *dst = [[bdir stringByAppendingPathComponent:@"files"] stringByAppendingPathComponent:rel];
            [fm createDirectoryAtPath:[dst stringByDeletingLastPathComponent]
              withIntermediateDirectories:YES attributes:nil error:NULL];
            [fm removeItemAtPath:dst error:NULL];
            if ([fm copyItemAtPath:src toPath:dst error:NULL]) m[@"backedUp"] = @YES;
        }
        manifest[rel] = m;
    }

    NSString *mpath = [bdir stringByAppendingPathComponent:@"original-backup-manifest.plist"];
    return [manifest writeToFile:mpath atomically:YES];
}

#pragma mark - 应用

+ (BOOL)applyPreset:(NSString *)fileName
           bundleID:(NSString *)bundleID
       writtenCount:(NSInteger *)outCount
              error:(NSError **)error {

    NSString *src = [[self presetsBundlePath] stringByAppendingPathComponent:fileName];
    if (![[NSFileManager defaultManager] fileExistsAtPath:src]) {
        if (error) *error = [NSError errorWithDomain:@"gametool" code:404
            userInfo:@{NSLocalizedDescriptionKey: @"找不到内置预设文件"}];
        return NO;
    }

    NSString *container = [self containerPathForBundleID:bundleID];
    NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent:
                     [NSString stringWithFormat:@"unzip-%@", [[NSUUID UUID] UUIDString]]];

    if (![self unzip:src toDir:tmp error:error]) {
        if (error) *error = [NSError errorWithDomain:@"gametool" code:500
            userInfo:@{NSLocalizedDescriptionKey: @"解包失败"}];
        return NO;
    }

    NSString *root = [tmp stringByAppendingPathComponent:@"Container"];
    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm fileExistsAtPath:root]) {
        [fm removeItemAtPath:tmp error:NULL];
        if (error) *error = [NSError errorWithDomain:@"gametool" code:500
            userInfo:@{NSLocalizedDescriptionKey: @"预设包缺少 Container 目录"}];
        return NO;
    }

    // 收集要写的文件
    NSMutableArray *rels = [NSMutableArray array];
    NSArray *skip = @[@".beacon", @".lock", @"Payload/", @"_"];
    for (NSString *rel in [fm enumeratorAtPath:root]) {
        BOOL isDir = NO;
        NSString *full = [root stringByAppendingPathComponent:rel];
        if (![fm fileExistsAtPath:full isDirectory:&isDir] || isDir) continue;
        BOOL shouldSkip = NO;
        for (NSString *p in skip) if ([rel hasPrefix:p]) { shouldSkip = YES; break; }
        if (!shouldSkip) [rels addObject:rel];
    }

    if (rels.count == 0) {
        [fm removeItemAtPath:tmp error:NULL];
        if (error) *error = [NSError errorWithDomain:@"gametool" code:500
            userInfo:@{NSLocalizedDescriptionKey: @"预设包没有可写入的文件"}];
        return NO;
    }

    // 备份
    [self backup:container files:rels error:NULL];

    // 原子写入
    NSInteger written = 0;
    for (NSString *rel in rels) {
        NSString *s = [root stringByAppendingPathComponent:rel];
        NSString *d = [container stringByAppendingPathComponent:rel];
        [fm createDirectoryAtPath:[d stringByDeletingLastPathComponent]
          withIntermediateDirectories:YES attributes:nil error:NULL];

        NSString *tmpFile = [[d stringByDeletingLastPathComponent]
            stringByAppendingPathComponent:
            [NSString stringWithFormat:@".gametool-replacement-%@",
             [[[NSUUID UUID] UUIDString] substringToIndex:8]]];
        [fm removeItemAtPath:tmpFile error:NULL];
        if ([fm copyItemAtPath:s toPath:tmpFile error:NULL]) {
            [fm removeItemAtPath:d error:NULL];
            if ([fm moveItemAtPath:tmpFile toPath:d error:NULL]) {
                written++;
            } else {
                [fm removeItemAtPath:tmpFile error:NULL];
            }
        }
    }

    [fm removeItemAtPath:tmp error:NULL];
    if (outCount) *outCount = written;
    return written > 0;
}

#pragma mark - 恢复

+ (BOOL)restoreBundleID:(NSString *)bundleID
           restoredCount:(NSInteger *)outCount
                  error:(NSError **)error {
    NSString *container = [self containerPathForBundleID:bundleID];
    NSString *bdir = [container stringByAppendingPathComponent:@".gametool-original-backups"];
    NSString *mpath = [bdir stringByAppendingPathComponent:@"original-backup-manifest.plist"];

    NSDictionary *manifest = [NSDictionary dictionaryWithContentsOfFile:mpath];
    if (!manifest) {
        if (error) *error = [NSError errorWithDomain:@"gametool" code:404
            userInfo:@{NSLocalizedDescriptionKey: @"没有可恢复的原始备份"}];
        return NO;
    }

    NSFileManager *fm = [NSFileManager defaultManager];
    NSInteger n = 0;
    for (NSString *rel in manifest) {
        NSDictionary *m = manifest[rel];
        NSString *dst = [container stringByAppendingPathComponent:rel];

        if ([m[@"present"] boolValue]) {
            NSString *bak = [[bdir stringByAppendingPathComponent:@"files"]
                             stringByAppendingPathComponent:rel];
            if ([fm fileExistsAtPath:bak]) {
                [fm removeItemAtPath:dst error:NULL];
                [fm createDirectoryAtPath:[dst stringByDeletingLastPathComponent]
                  withIntermediateDirectories:YES attributes:nil error:NULL];
                if ([fm copyItemAtPath:bak toPath:dst error:NULL]) {
                    NSNumber *perms = m[@"perms"];
                    if (perms) {
                        [fm setAttributes:@{NSFilePosixPermissions: perms} ofItemAtPath:dst error:NULL];
                    }
                    n++;
                }
            }
        } else {
            [fm removeItemAtPath:dst error:NULL];
        }
    }
    if (outCount) *outCount = n;
    return YES;
}

#pragma mark - 导出

+ (NSString *)exportPreset:(NSString *)fileName error:(NSError **)error {
    NSString *src = [[self presetsBundlePath] stringByAppendingPathComponent:fileName];
    NSString *dst = [[self documentsPath] stringByAppendingPathComponent:fileName];
    NSFileManager *fm = [NSFileManager defaultManager];
    [fm removeItemAtPath:dst error:NULL];
    if ([fm copyItemAtPath:src toPath:dst error:error]) return dst;
    return nil;
}

@end
