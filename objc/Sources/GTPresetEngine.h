#import <UIKit/UIKit.h>

/// 一个预设包
@interface GTPreset : NSObject
@property (nonatomic, copy) NSString *file;       // 单广角.imazingapp
@property (nonatomic, copy) NSString *title;      // 显示名
@property (nonatomic, copy) NSString *subtitle;   // 描述
@property (nonatomic, assign) long long bytes;    // 包大小
@property (nonatomic, assign) NSInteger fileCount;// 包内文件数
@end

/// 解包 / 备份 / 写入 / 恢复 / 导出
@interface GTPresetEngine : NSObject

/// 扫描 App Bundle 里的 Presets 目录
+ (NSArray<GTPreset *> *)scanBundledPresets;

/// 列出某个包内的所有文件（相对 Container 的路径 + 字节数）
+ (NSArray<NSDictionary *> *)listFilesOfPreset:(NSString *)fileName;

/// 应用预设到指定游戏容器
+ (BOOL)applyPreset:(NSString *)fileName
           bundleID:(NSString *)bundleID
       writtenCount:(NSInteger *)outCount
              error:(NSError **)error;

/// 恢复原始配置
+ (BOOL)restoreBundleID:(NSString *)bundleID
           restoredCount:(NSInteger *)outCount
                  error:(NSError **)error;

/// 导出包到「文件」App 可见的 Documents
+ (NSString *)exportPreset:(NSString *)fileName error:(NSError **)error;

/// 游戏容器的本地路径（无配对时落到沙盒，仅做文件导出）
+ (NSString *)containerPathForBundleID:(NSString *)bundleID;

+ (NSString *)documentsPath;

@end
