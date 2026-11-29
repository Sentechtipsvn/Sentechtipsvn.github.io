#import "QCRoundButtonInterface.h"
@implementation QCRoundButton
- (instancetype)initWithFrame:(CGRect)frame {
    if((self=[super initWithFrame:frame])){
        _disc=[UIImageView new];_disc.contentMode=UIViewContentModeCenter;_disc.clipsToBounds=YES;
        _disc.tintColor=UIColor.whiteColor;[self addSubview:_disc];
        _caption=[UILabel new];_caption.textAlignment=NSTextAlignmentCenter;_caption.numberOfLines=2;
        _caption.font=[UIFont preferredFontForTextStyle:UIFontTextStyleCaption2];_caption.adjustsFontForContentSizeCategory=YES;[self addSubview:_caption];
        self.isAccessibilityElement=YES;
    }return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];CGRect b=self.bounds;CGFloat side=MIN(50,b.size.width-6);
    self.disc.frame=CGRectMake((b.size.width-side)/2,2,side,side);self.disc.layer.cornerRadius=self.square?side*0.22:side/2;self.disc.layer.cornerCurve=kCACornerCurveContinuous;
    self.caption.frame=CGRectMake(0,side+4,b.size.width,MAX(0,b.size.height-side-4));
}
@end
