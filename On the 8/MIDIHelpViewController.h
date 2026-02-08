//
//  MIDIHelpViewController.h
//  On the 8
//
//  Created by Justin Rhoades on 12/19/14.
//  Copyright (c) 2014 Justin Rhoades. All rights reserved.
//

#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>

@interface MIDIHelpViewController : UIViewController <WKNavigationDelegate>

@property (strong, nonatomic) WKWebView *webView;

@end
