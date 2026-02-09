//
//  MainNavigationController.m
//  On the 8
//

#import "MainNavigationController.h"

@implementation MainNavigationController

- (UIViewController *)childViewControllerForStatusBarStyle {
    return self.topViewController;
}

- (UIViewController *)childViewControllerForStatusBarHidden {
    return self.topViewController;
}

- (BOOL)prefersHomeIndicatorAutoHidden {
    return NO;
}

@end
