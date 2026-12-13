#import "GTTheme.h"

@implementation GTTheme

+ (UIColor *)primaryColor     { return [UIColor colorWithRed:0.22 green:0.45 blue:0.93 alpha:1]; }
+ (UIColor *)primaryDarkColor { return [UIColor colorWithRed:0.16 green:0.36 blue:0.86 alpha:1]; }
+ (UIColor *)pageTopColor     { return [UIColor colorWithRed:0.93 green:0.96 blue:1.00 alpha:1]; }
+ (UIColor *)pageBottomColor  { return [UIColor colorWithRed:0.98 green:0.99 blue:1.00 alpha:1]; }
+ (UIColor *)borderColor      { return [UIColor colorWithRed:0.88 green:0.91 blue:0.96 alpha:1]; }
+ (UIColor *)okColor          { return [UIColor colorWithRed:0.18 green:0.72 blue:0.38 alpha:1]; }
+ (UIColor *)dangerColor      { return [UIColor colorWithRed:0.90 green:0.26 blue:0.26 alpha:1]; }
+ (UIColor *)subtitleColor    { return [UIColor colorWithWhite:0 alpha:0.45]; }

+ (UIView *)cardView {
    UIView *v = [[UIView alloc] init];
    v.backgroundColor = [UIColor whiteColor];
    v.layer.cornerRadius = 16;
    v.layer.borderWidth = 1;
    v.layer.borderColor = [self borderColor].CGColor;
    v.translatesAutoresizingMaskIntoConstraints = NO;
    return v;
}

+ (UIButton *)prominentButtonWithTitle:(NSString *)title target:(id)t action:(SEL)a {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
    [b setTitle:title forState:UIControlStateNormal];
    [b setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];

    CAGradientLayer *g = [CAGradientLayer layer];
    g.colors = @[(id)[self primaryColor].CGColor, (id)[self primaryDarkColor].CGColor];
    g.startPoint = CGPointMake(0, 0.5);
    g.endPoint   = CGPointMake(1, 0.5);
    g.cornerRadius = 12;
    [b.layer insertSublayer:g atIndex:0];
    b.layer.cornerRadius = 12;
    b.layer.masksToBounds = YES;
    [b addTarget:t action:a forControlEvents:UIControlEventTouchUpInside];

    b.translatesAutoresizingMaskIntoConstraints = NO;
    [b.heightAnchor constraintEqualToConstant:50].active = YES;

    // 渐变层尺寸跟随按钮
    dispatch_async(dispatch_get_main_queue(), ^{
        g.frame = b.bounds;
    });
    return b;
}

+ (UIButton *)outlinedButtonWithTitle:(NSString *)title target:(id)t action:(SEL)a {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
    [b setTitle:title forState:UIControlStateNormal];
    [b setTitleColor:[self primaryColor] forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    b.backgroundColor = [UIColor colorWithRed:0.95 green:0.97 blue:1.00 alpha:1];
    b.layer.cornerRadius = 12;
    b.layer.borderWidth = 1;
    b.layer.borderColor = [[self primaryColor] colorWithAlphaComponent:0.4].CGColor;
    [b addTarget:t action:a forControlEvents:UIControlEventTouchUpInside];
    b.translatesAutoresizingMaskIntoConstraints = NO;
    [b.heightAnchor constraintEqualToConstant:50].active = YES;
    return b;
}

+ (UILabel *)capsuleLabelWithText:(NSString *)text color:(UIColor *)color {
    UILabel *l = [[UILabel alloc] init];
    l.text = text;
    l.font = [UIFont systemFontOfSize:10 weight:UIFontWeightBold];
    l.textColor = [UIColor whiteColor];
    l.textAlignment = NSTextAlignmentCenter;
    l.backgroundColor = color;
    l.layer.cornerRadius = 9;
    l.layer.masksToBounds = YES;
    l.translatesAutoresizingMaskIntoConstraints = NO;
    return l;
}

@end
