//
//  ContactTableViewCell.m
//  On the 8
//
//  Created by Justin Rhoades on 1/12/15.
//  Copyright (c) 2015 Justin Rhoades. All rights reserved.
//

#import "ContactTableViewCell.h"
#import "On_the_8-Swift.h"

@implementation ContactTableViewCell

- (void)awakeFromNib {
    [super awakeFromNib];
    self.backgroundColor = DesignTokens.cellBgColor;
    
    self.selectedBackgroundView = [UIView new];
    self.selectedBackgroundView.backgroundColor = DesignTokens.yellow1;
    
    _separator.backgroundColor = DesignTokens.cellSeparatorColor;
    UIFont *font = [UIFont fontWithName:@"Bryant-RegularCondensed" size:19.f];
    _label.font = font;
    _label.textColor = DesignTokens.cellTextFieldColor;
}

- (void)setSelected:(BOOL)selected animated:(BOOL)animated {
    [super setSelected:selected animated:animated];

    // Configure the view for the selected state
}

@end
