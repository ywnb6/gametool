//
//  main.m
//  GameTool ObjC 版
//  纯 Objective-C + UIKit，可用 theos / clang 交叉编译到 iOS
//

#import <UIKit/UIKit.h>
#import "GTAppDelegate.h"

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil,
                                 NSStringFromClass([GTAppDelegate class]));
    }
}
