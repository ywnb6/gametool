#import <UIKit/UIKit.h>

/// 配色 / 圆角 / 通用控件工厂（对齐原版白底蓝主色）
@interface GTTheme : NSObject

+ (UIColor *)primaryColor;
+ (UIColor *)primaryDarkColor;
+ (UIColor *)pageTopColor;
+ (UIColor *)pageBottomColor;
+ (UIColor *)borderColor;
+ (UIColor *)okColor;
+ (UIColor *)dangerColor;
+ (UIColor *)subtitleColor;

/// 圆角卡片容器
+ (UIView *)cardView;
/// 蓝色渐变主按钮
+ (UIButton *)prominentButtonWithTitle:(NSString *)title target:(id)t action:(SEL)a;
/// 描边次按钮
+ (UIButton *)outlinedButtonWithTitle:(NSString *)title target:(id)t action:(SEL)a;
/// 小胶囊标签
+ (UILabel *)capsuleLabelWithText:(NSString *)text color:(UIColor *)color;

@end
