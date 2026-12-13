#import "GTAppDelegate.h"
#import "GTMainViewController.h"
#import "GTTheme.h"

@implementation GTAppDelegate

- (BOOL)application:(UIApplication *)application
didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {

    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];

    GTMainViewController *root = [[GTMainViewController alloc] init];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:root];

    // 导航栏样式对齐原版
    if (@available(iOS 15.0, *)) {
        UINavigationBarAppearance *ap = [[UINavigationBarAppearance alloc] init];
        [ap configureWithOpaqueBackground];
        ap.backgroundColor = [UIColor whiteColor];
        ap.shadowColor = [UIColor clearColor];
        nav.navigationBar.standardAppearance = ap;
        nav.navigationBar.scrollEdgeAppearance = ap;
    }
    nav.navigationBar.tintColor = [GTTheme primaryColor];

    self.window.rootViewController = nav;
    [self.window makeKeyAndVisible];
    return YES;
}

@end
