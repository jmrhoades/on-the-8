//
//  AddSongTableViewCell.m
//  On the 8
//
//  Created by Justin Rhoades on 1/26/15.
//  Copyright (c) 2015 Justin Rhoades. All rights reserved.
//

#import "AddSongTableViewCell.h"
#import "On_the_8-Swift.h"

@implementation AddSongTableViewCell

- (void)awakeFromNib {
    [super awakeFromNib];
    self.selectionStyle = UITableViewCellSelectionStyleNone;
    self.backgroundColor = [UIColor clearColor];

    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:16 weight:UIImageSymbolWeightMedium];
    _addImageView.image = [UIImage systemImageNamed:@"plus.circle" withConfiguration:config];
    _addImageView.tintColor = DesignTokens.green;

    _label.font = [UIFont fontWithName:@"Bryant-RegularCondensed" size:24.f];
    _label.textColor = DesignTokens.green;
    
    _separator.backgroundColor = DesignTokens.cellSeparatorColor;
}

- (void)setSelected:(BOOL)selected animated:(BOOL)animated {
    [super setSelected:selected animated:animated];

    // Configure the view for the selected state
}

@end
