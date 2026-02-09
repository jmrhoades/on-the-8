//
//  SceneDelegate.m
//  On the 8
//
//  Created as part of modernization to support multi-scene lifecycle on iOS 15+.
//

#import "SceneDelegate.h"
#import "AppDelegate.h"

@implementation SceneDelegate

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    // The window and root view controller are created automatically by UIKit
    // because UISceneStoryboardFile is set in Info.plist. We just need to
    // keep the app delegate reference in sync for legacy code.

    // Force dark interface style so the home indicator and status bar render
    // as light elements against the app's dark background.
    self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;

    AppDelegate *appDelegate = (AppDelegate *)UIApplication.sharedApplication.delegate;
    appDelegate.window = self.window;
}

- (void)sceneDidBecomeActive:(UIScene *)scene {
}

- (void)sceneWillResignActive:(UIScene *)scene {
}

- (void)sceneWillEnterForeground:(UIScene *)scene {
}

- (void)sceneDidEnterBackground:(UIScene *)scene {
}

@end
