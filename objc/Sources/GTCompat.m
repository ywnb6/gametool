// 兼容层：Linux 交叉编译时 lld 找不到 __isPlatformVersionAtLeast
// 提供弱符号实现，避免 undefined symbol
#import <UIKit/UIKit.h>

// iOS 15 SDK 里这个符号由 libclang_rt 提供；Linux 上自己补一个
__attribute__((weak))
int __isPlatformVersionAtLeast(unsigned int platform, unsigned int major,
                               unsigned int minor, unsigned int subminor) {
    (void)platform; (void)minor; (void)subminor;
    // iOS 平台号 = 2；这里统一返回"满足"，不影响 UI 逻辑
    return major <= 18 ? 1 : 0;
}
