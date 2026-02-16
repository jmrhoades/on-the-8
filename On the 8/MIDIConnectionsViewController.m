//
//  MIDIConnectionsViewController.m
//  on the 8
//
//  Created by Justin Rhoades on 8/12/15.
//  Copyright (c) 2015 Justin Rhoades. All rights reserved.
//

#import <CoreAudioKit/CoreAudioKit.h>
#import "MIDIConnectionsViewController.h"
#import "SongsViewController.h"
#import "On_the_8-Swift.h"

@interface MIDIConnectionsViewController ()
@property (weak, nonatomic) IBOutlet UIButton *closeButton;
@property (weak, nonatomic) IBOutlet UIView *btPeripheralContainerView;
@property (strong, nonatomic) CABTMIDILocalPeripheralViewController *localPeripheralViewController;

@end

@implementation MIDIConnectionsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    
    // Set Up Close Button (SF Symbol)
    UIImageSymbolConfiguration *closeConfig = [UIImageSymbolConfiguration configurationWithPointSize:16 weight:UIImageSymbolWeightMedium];
    UIImage *closeNormal = [[UIImage systemImageNamed:@"xmark" withConfiguration:closeConfig] imageWithTintColor:DesignTokens.gray1 renderingMode:UIImageRenderingModeAlwaysOriginal];
    UIImage *closeHighlighted = [[UIImage systemImageNamed:@"xmark" withConfiguration:closeConfig] imageWithTintColor:DesignTokens.yellow1 renderingMode:UIImageRenderingModeAlwaysOriginal];
    [_closeButton setImage:closeNormal forState:UIControlStateNormal];
    [_closeButton setImage:closeHighlighted forState:UIControlStateHighlighted];
    
    _localPeripheralViewController = [CABTMIDILocalPeripheralViewController new];
    [self addChildViewController:_localPeripheralViewController];
    [_btPeripheralContainerView addSubview:_localPeripheralViewController.view];
}

- (void)didReceiveMemoryWarning {
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
}

/*
#pragma mark - Navigation

// In a storyboard-based application, you will often want to do a little preparation before navigation
- (void)prepareForSegue:(UIStoryboardSegue *)segue sender:(id)sender {
    // Get the new view controller using [segue destinationViewController].
    // Pass the selected object to the new view controller.
}
*/


- (IBAction)onCloseButtonTap:(id)sender {
    if(self.delegate != nil) {
     [self.delegate didClose];
    }
}

@end
