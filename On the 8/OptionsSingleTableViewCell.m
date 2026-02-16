//
//  OptionsSingleTableViewCell.m
//  On the 8
//
//  Created by Justin Rhoades on 1/11/15.
//  Copyright (c) 2015 Justin Rhoades. All rights reserved.
//

#import "OptionsSingleTableViewCell.h"
#import "On_the_8-Swift.h"

@implementation OptionsSingleTableViewCell

- (void)awakeFromNib {
    [super awakeFromNib];
    self.backgroundColor = DesignTokens.cellBgColor;

    self.selectedBackgroundView = [UIView new];
    self.selectedBackgroundView.backgroundColor = DesignTokens.yellow1;
    
    _topSeparator.backgroundColor = DesignTokens.cellSeparatorColor;
    _bottomSeparator.backgroundColor = DesignTokens.cellSeparatorColor;
    UIFont *font = [UIFont fontWithName:@"Bryant-RegularCondensed" size:19.f];
    _label.font = font;
    _label.textColor = DesignTokens.cellTextFieldColor;
    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:12 weight:UIImageSymbolWeightMedium];
    _chevron.image = [UIImage systemImageNamed:@"chevron.right" withConfiguration:config];
    _chevron.tintColor = DesignTokens.cellTextColor;
}

- (void)setSelected:(BOOL)selected animated:(BOOL)animated {
    [super setSelected:selected animated:animated];

    // Configure the view for the selected state
}

@end
