//
//  TitleKeyTableViewCell.m
//  On the 8
//
//  Created by Justin Rhoades on 1/8/15.
//  Copyright (c) 2015 Justin Rhoades. All rights reserved.
//

#import "TitleKeyTableViewCell.h"
#import "On_the_8-Swift.h"

@implementation TitleKeyTableViewCell

- (void)awakeFromNib {
    [super awakeFromNib];

    UIFont *font = [UIFont fontWithName:@"Bryant-RegularCondensed" size:19.f];
    
    self.selectedBackgroundView = [UIView new];
    self.selectedBackgroundView.backgroundColor = DesignTokens.yellow1;
    
    // Labels
    _ccValueLabel.font = font;
    _ccValueLabel.textColor = DesignTokens.cellTextFieldColor;
    
    // Text Fields
    _songTitleTextField.font = font;
    _songTitleTextField.textColor = DesignTokens.cellTextFieldColor;
    
    _keyTextField.font = font;
    _keyTextField.textColor = DesignTokens.cellTextFieldColor;

    // Separators
    _ccValueSeparator.backgroundColor = DesignTokens.cellSeparatorColor;
    _keySeparator.backgroundColor = DesignTokens.cellSeparatorColor;
    _bottomSeparator.backgroundColor = DesignTokens.cellSeparatorColor;
}

/*
- (void)setSelected:(BOOL)selected animated:(BOOL)animated {
    [super setSelected:selected animated:animated];
}
*/




@end
