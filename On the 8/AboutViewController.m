//
//  AboutViewController.m
//  on the 8
//
//  Created by Justin Rhoades on 4/24/15.
//  Copyright (c) 2015 Justin Rhoades. All rights reserved.
//

#import "AboutViewController.h"
#import "On_the_8-Swift.h"

@interface AboutViewController ()
@property (weak, nonatomic) IBOutlet UIButton *closeButton;
@property (weak, nonatomic) IBOutlet UILabel *aboutLabel;
@property (weak, nonatomic) IBOutlet UILabel *contactLabel;

@end

@implementation AboutViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    // Set Up Close Button (SF Symbol)
    UIImageSymbolConfiguration *closeConfig = [UIImageSymbolConfiguration configurationWithPointSize:16 weight:UIImageSymbolWeightMedium];
    UIImage *closeNormal = [[UIImage systemImageNamed:@"xmark" withConfiguration:closeConfig] imageWithTintColor:DesignTokens.gray0 renderingMode:UIImageRenderingModeAlwaysOriginal];
    UIImage *closeHighlighted = [[UIImage systemImageNamed:@"xmark" withConfiguration:closeConfig] imageWithTintColor:DesignTokens.yellow1 renderingMode:UIImageRenderingModeAlwaysOriginal];
    [_closeButton setImage:closeNormal forState:UIControlStateNormal];
    [_closeButton setImage:closeHighlighted forState:UIControlStateHighlighted];

    // Reposition close button to clear Dynamic Island / notch with comfortable padding
    // Remove storyboard top and leading constraints on the close button
    NSMutableArray *toRemove = [NSMutableArray array];
    for (NSLayoutConstraint *constraint in self.view.constraints) {
        if (constraint.firstItem == _closeButton &&
            (constraint.firstAttribute == NSLayoutAttributeTop ||
             constraint.firstAttribute == NSLayoutAttributeLeading)) {
            [toRemove addObject:constraint];
        }
    }
    [self.view removeConstraints:toRemove];

    // Pin to safe area with 12pt padding
    [NSLayoutConstraint activateConstraints:@[
        [_closeButton.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:12],
        [_closeButton.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor constant:12]
    ]];

    /*
     Set line height for about text
    */
    NSMutableParagraphStyle *paragraphStyle = [[NSParagraphStyle defaultParagraphStyle] mutableCopy];
    [paragraphStyle setLineSpacing:6.0];
    NSDictionary *attributes = @{ NSFontAttributeName:_aboutLabel.font, NSParagraphStyleAttributeName:paragraphStyle};
    NSAttributedString *attributedString = [[NSAttributedString alloc] initWithString:_aboutLabel.text attributes:attributes];
    [_aboutLabel setAttributedText: attributedString];

    /*
     Color "justin rhoades' portion of contact label
    */
    attributes = @{NSParagraphStyleAttributeName:paragraphStyle};
    NSMutableAttributedString *string = [[NSMutableAttributedString alloc] initWithString:_contactLabel.text attributes:attributes];
    NSRange range = [_contactLabel.text rangeOfString:@"Justin Rhoades"];
    if (range.location != NSNotFound) {
        UIColor *color = DesignTokens.yellow1;
        [string beginEditing];
        [string addAttribute:NSForegroundColorAttributeName value:color range:range];
        [string endEditing];
    }
    _contactLabel.attributedText = string;

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleSingleTap:)];
    [_contactLabel addGestureRecognizer:tap];
    _contactLabel.userInteractionEnabled = YES;


    // Set up WKWebView programmatically (replaces old UIWebView from storyboard)
    WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];
    _webView = [[WKWebView alloc] initWithFrame:self.view.bounds configuration:config];
    _webView.navigationDelegate = self;
    _webView.opaque = NO;
    _webView.backgroundColor = [UIColor clearColor];
    _webView.scrollView.backgroundColor = [UIColor clearColor];
    _webView.alpha = 0;
    _webView.translatesAutoresizingMaskIntoConstraints = NO;

    // Insert behind the scroll view, button bg, and close button
    [self.view insertSubview:_webView atIndex:0];

    // Pin to superview edges
    [NSLayoutConstraint activateConstraints:@[
        [_webView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [_webView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [_webView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [_webView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor]
    ]];

    NSBundle *mainBundle = [NSBundle mainBundle];
    NSURL *url = [mainBundle URLForResource:@"info_view" withExtension:@"html"];
    [_webView loadFileURL:url allowingReadAccessToURL:[url URLByDeletingLastPathComponent]];
}

- (void)handleSingleTap:(UITapGestureRecognizer *)recognizer {
    //NSLog(@"HI");
}

- (IBAction)Close:(id)sender {
    [self.delegate didClose];
}

- (void)didReceiveMemoryWarning {
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
}


#pragma mark - WKNavigationDelegate

- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation {
    [UIView animateWithDuration:0.33f animations:^{
        self->_webView.alpha = 1.0f;
    }];
}

- (void)webView:(WKWebView *)webView decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler {
    NSURL *url = navigationAction.request.URL;
    if (navigationAction.navigationType == WKNavigationTypeLinkActivated) {
        // Allow local file URLs and fragment-only anchors to navigate within the web view
        if (url.isFileURL || (url.fragment && [url.path isEqualToString:webView.URL.path])) {
            decisionHandler(WKNavigationActionPolicyAllow);
            return;
        }
        // Open external links in Safari
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
        decisionHandler(WKNavigationActionPolicyCancel);
        return;
    }
    decisionHandler(WKNavigationActionPolicyAllow);
}

@end
