//
//  MIDIHelpViewController.m
//  On the 8
//
//  Created by Justin Rhoades on 12/19/14.
//  Copyright (c) 2014 Justin Rhoades. All rights reserved.
//

#import "MIDIHelpViewController.h"

@interface MIDIHelpViewController ()

@end

@implementation MIDIHelpViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    // Create WKWebView programmatically (replaces old UIWebView from storyboard)
    WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];
    _webView = [[WKWebView alloc] initWithFrame:self.view.bounds configuration:config];
    _webView.navigationDelegate = self;
    _webView.backgroundColor = [UIColor clearColor];
    _webView.opaque = NO;
    _webView.translatesAutoresizingMaskIntoConstraints = NO;

    [self.view addSubview:_webView];

    // Pin below navigation bar and to superview edges
    // The old storyboard had the web view below a navigation bar (44pt),
    // but with Auto Layout we pin to safe area top to account for nav bar
    [NSLayoutConstraint activateConstraints:@[
        [_webView.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [_webView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [_webView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [_webView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor]
    ]];

    [self loadHelpURL];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.modalPresentationStyle = UIModalPresentationFormSheet;
}

- (void)didReceiveMemoryWarning {
    [super didReceiveMemoryWarning];
}

- (void)loadHelpURL {
    NSURL *requestURL = [NSURL URLWithString:@"http://nojesus.net/onthe8/midihelp/"];
    NSURLRequest *request = [NSURLRequest requestWithURL:requestURL];
    [_webView loadRequest:request];
}

#pragma mark - WKNavigationDelegate

- (void)webView:(WKWebView *)webView didStartProvisionalNavigation:(WKNavigation *)navigation {
    // networkActivityIndicatorVisible is deprecated on iOS 13+, no replacement needed
}

- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation {
    // Loading complete
}

- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    // Report the error inside the web view.
    NSString *localizedErrorMessage = NSLocalizedString(@"An error occured:", nil);
    NSString *errorFormatString = @"<!doctype html><html><body><div style=\"width: 100%%; text-align: center; font-size: 36pt;\">%@%@</div></body></html>";
    NSString *errorHTML = [NSString stringWithFormat:errorFormatString, localizedErrorMessage, error.localizedDescription];
    [_webView loadHTMLString:errorHTML baseURL:nil];
}

- (BOOL)prefersStatusBarHidden {
    return YES;
}

@end
