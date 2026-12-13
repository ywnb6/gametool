#import "GTMainViewController.h"
#import "GTTheme.h"
#import "GTPresetEngine.h"

static NSString *const kBundlePUBG = @"com.tencent.tmgp.pubgmhd";
static NSString *const kBundleDFM  = @"com.tencent.tmgp.dfm";

@interface GTMainViewController () <UITableViewDataSource, UITableViewDelegate>

@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UIStackView *stack;

// 顶部状态卡
@property (nonatomic, strong) UIView *statusCard;
@property (nonatomic, strong) UILabel *statusTitle;
@property (nonatomic, strong) UILabel *statusSub;

// 配置区
@property (nonatomic, strong) UILabel *versionLabel;
@property (nonatomic, strong) UIStackView *presetStack;
@property (nonatomic, strong) NSArray<GTPreset *> *presets;
@property (nonatomic, strong) NSMutableArray<UIButton *> *presetButtons;
@property (nonatomic, assign) NSInteger selectedIndex;

// 动作区
@property (nonatomic, strong) UIButton *applyButton;
@property (nonatomic, strong) UIButton *restoreButton;
@property (nonatomic, strong) UIButton *exportButton;
@property (nonatomic, strong) UILabel *resultLabel;

@property (nonatomic, copy) NSString *bundleID;

@end

@implementation GTMainViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"和平精英";
    self.bundleID = kBundlePUBG;
    self.selectedIndex = 0;
    self.presetButtons = [NSMutableArray array];

    self.view.backgroundColor = [UIColor whiteColor];

    self.navigationItem.leftBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"切换三角洲"
                                         style:UIBarButtonItemStylePlain
                                        target:self
                                        action:@selector(switchGame)];
    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemRefresh
                                                      target:self
                                                      action:@selector(reloadPresets)];

    [self buildUI];
    [self reloadPresets];
}

#pragma mark - 界面搭建

- (void)buildUI {
    self.scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    self.scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.scroll.alwaysBounceVertical = YES;
    [self.view addSubview:self.scroll];

    self.stack = [[UIStackView alloc] init];
    self.stack.axis = UILayoutConstraintAxisVertical;
    self.stack.spacing = 14;
    self.stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.scroll addSubview:self.stack];

    [NSLayoutConstraint activateConstraints:@[
        [self.stack.topAnchor constraintEqualToAnchor:self.scroll.topAnchor constant:16],
        [self.stack.leadingAnchor constraintEqualToAnchor:self.scroll.leadingAnchor constant:16],
        [self.stack.trailingAnchor constraintEqualToAnchor:self.scroll.trailingAnchor constant:-16],
        [self.stack.bottomAnchor constraintEqualToAnchor:self.scroll.bottomAnchor constant:-24],
        [self.stack.widthAnchor constraintEqualToAnchor:self.scroll.widthAnchor constant:-32],
    ]];

    [self.stack addArrangedSubview:[self makeStatusCard]];
    [self.stack addArrangedSubview:[self makeContactRow]];
    [self.stack addArrangedSubview:[self makePresetSection]];
    [self.stack addArrangedSubview:[self makeImportRow]];
    [self.stack addArrangedSubview:[self makeActionSection]];

    UILabel *ver = [[UILabel alloc] init];
    ver.text = @"App 版本 2.0 (1) · ObjC";
    ver.font = [UIFont systemFontOfSize:11];
    ver.textColor = [GTTheme subtitleColor];
    ver.textAlignment = NSTextAlignmentCenter;
    [self.stack addArrangedSubview:ver];
}

- (UIView *)makeStatusCard {
    UIView *card = [GTTheme cardView];

    UIImageView *icon = [[UIImageView alloc] initWithImage:
        [UIImage systemImageNamed:@"checkmark.seal.fill"]];
    icon.tintColor = [GTTheme okColor];
    icon.translatesAutoresizingMaskIntoConstraints = NO;

    self.statusTitle = [[UILabel alloc] init];
    self.statusTitle.text = @"本地工具";
    self.statusTitle.font = [UIFont boldSystemFontOfSize:17];

    self.statusSub = [[UILabel alloc] init];
    self.statusSub.text = @"无需卡密 · 无需联网";
    self.statusSub.font = [UIFont systemFontOfSize:12];
    self.statusSub.textColor = [GTTheme subtitleColor];

    UILabel *badge = [GTTheme capsuleLabelWithText:@"无需卡密" color:[GTTheme okColor]];

    UIStackView *textCol = [[UIStackView alloc] initWithArrangedSubviews:@[self.statusTitle, self.statusSub]];
    textCol.axis = UILayoutConstraintAxisVertical;
    textCol.spacing = 3;
    textCol.translatesAutoresizingMaskIntoConstraints = NO;

    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[icon, textCol, badge]];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentCenter;
    row.spacing = 12;
    row.translatesAutoresizingMaskIntoConstraints = NO;

    [card addSubview:row];
    [NSLayoutConstraint activateConstraints:@[
        [row.topAnchor constraintEqualToAnchor:card.topAnchor constant:16],
        [row.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-16],
        [row.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16],
        [row.trailingAnchor constraintLessThanOrEqualToAnchor:card.trailingAnchor constant:-16],
        [icon.widthAnchor constraintEqualToConstant:26],
        [icon.heightAnchor constraintEqualToConstant:26],
        [badge.heightAnchor constraintEqualToConstant:18],
        [badge.widthAnchor constraintEqualToConstant:62],
    ]];
    return card;
}

- (UIView *)makeContactRow {
    UIButton *qq = [UIButton buttonWithType:UIButtonTypeSystem];
    [qq setTitle:@"QQ 群" forState:UIControlStateNormal];
    qq.backgroundColor = [UIColor colorWithRed:0.91 green:0.93 blue:0.99 alpha:1];
    qq.layer.cornerRadius = 12;
    qq.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];

    UIButton *wx = [UIButton buttonWithType:UIButtonTypeSystem];
    [wx setTitle:@"微信客服" forState:UIControlStateNormal];
    wx.backgroundColor = [UIColor colorWithRed:0.92 green:0.97 blue:0.92 alpha:1];
    wx.layer.cornerRadius = 12;
    wx.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];

    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[qq, wx]];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.distribution = UIStackViewDistributionFillEqually;
    row.spacing = 12;
    [row.heightAnchor constraintEqualToConstant:44].active = YES;
    return row;
}

- (UIView *)makePresetSection {
    UIView *wrap = [[UIView alloc] init];
    UIStackView *col = [[UIStackView alloc] init];
    col.axis = UILayoutConstraintAxisVertical;
    col.spacing = 10;
    col.translatesAutoresizingMaskIntoConstraints = NO;
    [wrap addSubview:col];
    [NSLayoutConstraint activateConstraints:@[
        [col.topAnchor constraintEqualToAnchor:wrap.topAnchor],
        [col.bottomAnchor constraintEqualToAnchor:wrap.bottomAnchor],
        [col.leadingAnchor constraintEqualToAnchor:wrap.leadingAnchor],
        [col.trailingAnchor constraintEqualToAnchor:wrap.trailingAnchor],
    ]];

    UILabel *head = [[UILabel alloc] init];
    head.text = @"📦 选择配置";
    head.font = [UIFont boldSystemFontOfSize:17];
    [col addArrangedSubview:head];

    self.versionLabel = [[UILabel alloc] init];
    self.versionLabel.text = @"当前配置文件版本：冰雪阿勒泰 11.11";
    self.versionLabel.font = [UIFont systemFontOfSize:12];
    self.versionLabel.textColor = [GTTheme subtitleColor];
    [col addArrangedSubview:self.versionLabel];

    self.presetStack = [[UIStackView alloc] init];
    self.presetStack.axis = UILayoutConstraintAxisVertical;
    self.presetStack.spacing = 8;
    [col addArrangedSubview:self.presetStack];

    return wrap;
}

- (UIView *)makeImportRow {
    UIView *card = [GTTheme cardView];
    UILabel *l = [[UILabel alloc] init];
    l.text = @"📂 从「文件」选择配置文件";
    l.font = [UIFont systemFontOfSize:15];
    l.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *r = [[UILabel alloc] init];
    r.text = @".imazingapp";
    r.font = [UIFont systemFontOfSize:11];
    r.textColor = [GTTheme subtitleColor];
    r.textAlignment = NSTextAlignmentRight;
    r.translatesAutoresizingMaskIntoConstraints = NO;

    [card addSubview:l];
    [card addSubview:r];
    [NSLayoutConstraint activateConstraints:@[
        [l.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:14],
        [l.centerYAnchor constraintEqualToAnchor:card.centerYAnchor],
        [l.topAnchor constraintEqualToAnchor:card.topAnchor constant:14],
        [r.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-14],
        [r.centerYAnchor constraintEqualToAnchor:card.centerYAnchor],
        [r.leadingAnchor constraintGreaterThanOrEqualToAnchor:l.trailingAnchor constant:8],
    ]];
    return card;
}

- (UIView *)makeActionSection {
    UIView *wrap = [[UIView alloc] init];
    UIStackView *col = [[UIStackView alloc] init];
    col.axis = UILayoutConstraintAxisVertical;
    col.spacing = 10;
    col.translatesAutoresizingMaskIntoConstraints = NO;
    [wrap addSubview:col];
    [NSLayoutConstraint activateConstraints:@[
        [col.topAnchor constraintEqualToAnchor:wrap.topAnchor],
        [col.bottomAnchor constraintEqualToAnchor:wrap.bottomAnchor],
        [col.leadingAnchor constraintEqualToAnchor:wrap.leadingAnchor],
        [col.trailingAnchor constraintEqualToAnchor:wrap.trailingAnchor],
    ]];

    self.applyButton = [GTTheme prominentButtonWithTitle:@"立即应用"
                                                  target:self
                                                  action:@selector(doApply)];
    self.restoreButton = [GTTheme outlinedButtonWithTitle:@"恢复原始配置"
                                                   target:self
                                                   action:@selector(doRestore)];
    self.exportButton = [GTTheme outlinedButtonWithTitle:@"导出这个 .imazingapp"
                                                  target:self
                                                  action:@selector(doExport)];

    self.resultLabel = [[UILabel alloc] init];
    self.resultLabel.font = [UIFont systemFontOfSize:12];
    self.resultLabel.textColor = [GTTheme subtitleColor];
    self.resultLabel.numberOfLines = 0;
    self.resultLabel.text = @"";

    [col addArrangedSubview:self.applyButton];
    [col addArrangedSubview:self.restoreButton];
    [col addArrangedSubview:self.exportButton];
    [col addArrangedSubview:self.resultLabel];
    return wrap;
}

#pragma mark - 数据

- (void)reloadPresets {
    self.presets = [GTPresetEngine scanBundledPresets];
    for (UIView *v in self.presetStack.arrangedSubviews) {
        [self.presetStack removeArrangedSubview:v];
        [v removeFromSuperview];
    }
    [self.presetButtons removeAllObjects];

    if (self.presets.count == 0) {
        UILabel *empty = [[UILabel alloc] init];
        empty.text = @"没有找到内置预设，请检查 Bundle 内 Presets 目录";
        empty.font = [UIFont systemFontOfSize:13];
        empty.textColor = [GTTheme subtitleColor];
        [self.presetStack addArrangedSubview:empty];
        return;
    }

    for (NSUInteger i = 0; i < self.presets.count; i++) {
        GTPreset *p = self.presets[i];
        UIButton *b = [self makePresetRow:p index:(NSInteger)i];
        [self.presetStack addArrangedSubview:b];
        [self.presetButtons addObject:b];
    }
    if (self.selectedIndex >= (NSInteger)self.presets.count) self.selectedIndex = 0;
    [self updateSelection];
    self.statusSub.text = [NSString stringWithFormat:@"内置 %lu 个配置 · 无需卡密",
                           (unsigned long)self.presets.count];
}

- (UIButton *)makePresetRow:(GTPreset *)p index:(NSInteger)idx {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
    b.tag = idx;
    b.backgroundColor = [UIColor whiteColor];
    b.layer.cornerRadius = 14;
    b.layer.borderWidth = 1;
    b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentFill;
    [b addTarget:self action:@selector(selectPreset:) forControlEvents:UIControlEventTouchUpInside];
    b.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *title = [[UILabel alloc] init];
    title.text = p.title;
    title.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    title.textColor = [UIColor blackColor];
    title.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *sub = [[UILabel alloc] init];
    sub.text = p.subtitle;
    sub.font = [UIFont systemFontOfSize:11];
    sub.textColor = [GTTheme subtitleColor];
    sub.numberOfLines = 0;
    sub.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *info = [[UILabel alloc] init];
    info.text = [NSString stringWithFormat:@"%ld 个文件 · %.1f KB",
                 (long)p.fileCount, p.bytes / 1024.0];
    info.font = [UIFont systemFontOfSize:10];
    info.textColor = [[GTTheme subtitleColor] colorWithAlphaComponent:0.8];
    info.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *check = [[UILabel alloc] init];
    check.text = @"已选择";
    check.font = [UIFont systemFontOfSize:11];
    check.textColor = [GTTheme okColor];
    check.tag = 900;
    check.translatesAutoresizingMaskIntoConstraints = NO;

    UIStackView *col = [[UIStackView alloc] initWithArrangedSubviews:@[title, sub, info]];
    col.axis = UILayoutConstraintAxisVertical;
    col.spacing = 3;
    col.translatesAutoresizingMaskIntoConstraints = NO;

    [b addSubview:col];
    [b addSubview:check];
    [NSLayoutConstraint activateConstraints:@[
        [col.topAnchor constraintEqualToAnchor:b.topAnchor constant:13],
        [col.bottomAnchor constraintEqualToAnchor:b.bottomAnchor constant:-13],
        [col.leadingAnchor constraintEqualToAnchor:b.leadingAnchor constant:14],
        [col.trailingAnchor constraintEqualToAnchor:b.trailingAnchor constant:-70],
        [check.centerYAnchor constraintEqualToAnchor:b.centerYAnchor],
        [check.trailingAnchor constraintEqualToAnchor:b.trailingAnchor constant:-14],
    ]];
    return b;
}

- (void)selectPreset:(UIButton *)sender {
    self.selectedIndex = sender.tag;
    [self updateSelection];
}

- (void)updateSelection {
    [self.presetButtons enumerateObjectsUsingBlock:^(UIButton *b, NSUInteger i, BOOL *stop) {
        BOOL on = ((NSInteger)i == self.selectedIndex);
        b.layer.borderColor = (on ? [GTTheme okColor] : [GTTheme borderColor]).CGColor;
        UILabel *check = [b viewWithTag:900];
        check.hidden = !on;
    }];
}

- (GTPreset *)currentPreset {
    if (self.selectedIndex < 0 || self.selectedIndex >= (NSInteger)self.presets.count) return nil;
    return self.presets[self.selectedIndex];
}

#pragma mark - 动作

- (void)switchGame {
    BOOL isPubg = [self.bundleID isEqualToString:kBundlePUBG];
    self.bundleID = isPubg ? kBundleDFM : kBundlePUBG;
    self.title = isPubg ? @"三角洲行动" : @"和平精英";
    self.navigationItem.leftBarButtonItem.title =
        isPubg ? @"切换和平精英" : @"切换三角洲";
    [self showResult:isPubg ? @"已切到三角洲行动（dfm）" : @"已切到和平精英（pubg）" ok:YES];
}

- (void)doApply {
    GTPreset *p = [self currentPreset];
    if (!p) { [self showResult:@"请先选择一个配置" ok:NO]; return; }

    self.applyButton.enabled = NO;
    [self.applyButton setTitle:@"正在应用…" forState:UIControlStateNormal];
    [self showResult:[NSString stringWithFormat:@"正在应用「%@」…", p.title] ok:YES];

    NSString *fileName = p.file;
    NSString *bundleID = self.bundleID;

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSDate *t0 = [NSDate date];
        NSError *err = nil;
        NSInteger n = 0;
        BOOL ok = [GTPresetEngine applyPreset:fileName
                                     bundleID:bundleID
                                 writtenCount:&n
                                        error:&err];
        NSTimeInterval dt = -[t0 timeIntervalSinceNow];

        dispatch_async(dispatch_get_main_queue(), ^{
            self.applyButton.enabled = YES;
            [self.applyButton setTitle:@"立即应用" forState:UIControlStateNormal];
            if (ok) {
                [self showResult:[NSString stringWithFormat:
                    @"✅ 配置应用成功 · 写入 %ld 个文件 · %.2f 秒 · 重启游戏生效", (long)n, dt]
                              ok:YES];
            } else {
                [self showResult:[NSString stringWithFormat:@"❌ 应用失败：%@",
                    err.localizedDescription ?: @"未知错误"] ok:NO];
            }
        });
    });
}

- (void)doRestore {
    self.restoreButton.enabled = NO;
    NSString *bundleID = self.bundleID;
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSError *err = nil;
        NSInteger n = 0;
        BOOL ok = [GTPresetEngine restoreBundleID:bundleID restoredCount:&n error:&err];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.restoreButton.enabled = YES;
            if (ok) {
                [self showResult:[NSString stringWithFormat:@"✅ 已恢复原始配置（%ld 个文件）", (long)n] ok:YES];
            } else {
                [self showResult:[NSString stringWithFormat:@"❌ 恢复失败：%@",
                    err.localizedDescription ?: @"没有可用备份"] ok:NO];
            }
        });
    });
}

- (void)doExport {
    GTPreset *p = [self currentPreset];
    if (!p) { [self showResult:@"请先选择一个配置" ok:NO]; return; }
    NSError *err = nil;
    NSString *path = [GTPresetEngine exportPreset:p.file error:&err];
    if (path) {
        [self showResult:[NSString stringWithFormat:@"✅ 已导出到「文件 → 我的 iPhone → GameTool」\n%@",
                          p.file] ok:YES];
        [self sharePath:path];
    } else {
        [self showResult:[NSString stringWithFormat:@"❌ 导出失败：%@",
                          err.localizedDescription ?: @"未知错误"] ok:NO];
    }
}

- (void)sharePath:(NSString *)path {
    UIActivityViewController *vc =
        [[UIActivityViewController alloc] initWithActivityItems:@[[NSURL fileURLWithPath:path]]
                                           applicationActivities:nil];
    if (vc.popoverPresentationController) {
        vc.popoverPresentationController.sourceView = self.exportButton;
        vc.popoverPresentationController.sourceRect = self.exportButton.bounds;
    }
    [self presentViewController:vc animated:YES completion:nil];
}

- (void)showResult:(NSString *)text ok:(BOOL)ok {
    self.resultLabel.text = text;
    self.resultLabel.textColor = ok ? [GTTheme subtitleColor] : [GTTheme dangerColor];
}

@end
