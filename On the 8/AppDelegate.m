//
//  AppDelegate.m
//  On the 8
//
//  Created by Justin Rhoades on 9/19/14.
//  Copyright (c) 2014 Justin Rhoades. All rights reserved.
//

#import "AppDelegate.h"
#import "StyleKit.h"
#import "Song.h"
#import "SceneDelegate.h"
#import "On_the_8-Swift.h"

@interface AppDelegate ()

@end

@implementation AppDelegate


- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    UIFont *font = [UIFont fontWithName:@"Bryant-RegularCondensed" size:21.f];
    [[UINavigationBar appearance] setTitleTextAttributes:@{ NSFontAttributeName : font,
                                                           NSForegroundColorAttributeName : StyleKit.navBarTitleColor }];
    [[UINavigationBar appearance] setBarTintColor:StyleKit.navBarBgColor];

    NSDictionary *textAttributes = @{ NSFontAttributeName : font,
                                      NSForegroundColorAttributeName : StyleKit.yellow1 };
    [[UIBarButtonItem appearance] setTitleTextAttributes:textAttributes forState:UIControlStateNormal];
    [[UIBarButtonItem appearance] setBackButtonTitlePositionAdjustment:UIOffsetMake(-1000, -1000)
                                                         forBarMetrics:UIBarMetricsDefault];

    SongsDataStore *dataStore = [SongsDataStore shared];
    [dataStore bootstrapDefaults];
    [dataStore migrateLegacyLibraryIfNeeded];

    [[UIApplication sharedApplication] setIdleTimerDisabled:YES];
    
    // For iOS 12 and earlier (pre-scene support), create window here
    if (@available(iOS 13.0, *)) {
        // Window will be created by SceneDelegate
    } else {
        self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
        self.window.backgroundColor = UIColor.blackColor;
        UIStoryboard *storyboard = [UIStoryboard storyboardWithName:@"Main" bundle:nil];
        self.window.rootViewController = [storyboard instantiateInitialViewController];
        [self.window makeKeyAndVisible];
    }

    return YES;
}

#pragma mark - UISceneSession lifecycle

- (UISceneConfiguration *)application:(UIApplication *)application configurationForConnectingSceneSession:(UISceneSession *)connectingSceneSession options:(UISceneConnectionOptions *)options API_AVAILABLE(ios(13.0)) {
    UISceneConfiguration *configuration = [UISceneConfiguration configurationWithName:@"Default Configuration" sessionRole:connectingSceneSession.role];
    configuration.delegateClass = [SceneDelegate class];
    configuration.storyboard = [UIStoryboard storyboardWithName:@"Main" bundle:nil];
    return configuration;
}

- (void)application:(UIApplication *)application didDiscardSceneSessions:(NSSet<UISceneSession *> *)sceneSessions API_AVAILABLE(ios(13.0)) {
    // Clean up any resources specific to the discarded scenes as needed.
}

- (void)applicationWillResignActive:(UIApplication *)application {
    // Sent when the application is about to move from active to inactive state. This can occur for certain types of temporary interruptions (such as an incoming phone call or SMS message) or when the user quits the application and it begins the transition to the background state.
    // Use this method to pause ongoing tasks, disable timers, and throttle down OpenGL ES frame rates. Games should use this method to pause the game.
}

- (void)applicationDidEnterBackground:(UIApplication *)application {
    // Use this method to release shared resources, save user data, invalidate timers, and store enough application state information to restore your application to its current state in case it is terminated later.
    // If your application supports background execution, this method is called instead of applicationWillTerminate: when the user quits.
}

- (void)applicationWillEnterForeground:(UIApplication *)application {
    // Called as part of the transition from the background to the inactive state; here you can undo many of the changes made on entering the background.
}

- (void)applicationDidBecomeActive:(UIApplication *)application {
    // Restart any tasks that were paused (or not yet started) while the application was inactive. If the application was previously in the background, optionally refresh the user interface.
}

- (void)applicationWillTerminate:(UIApplication *)application {
    // Called when the application is about to terminate. Save data if appropriate. See also applicationDidEnterBackground:.
}

@end
