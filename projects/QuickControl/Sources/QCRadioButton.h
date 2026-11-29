#import "QCRadioButtonInterface.h"
@implementation QCRadioButton
- (void)addStroke:(UIBezierPath *)path {
    CAShapeLayer *part=[CAShapeLayer layer];
    part.frame=CGRectMake(9,9,26,26);
    part.path=path.CGPath;
    part.lineWidth=2.25;
    part.lineCap=kCALineCapRound;
    part.lineJoin=kCALineJoinRound;
    part.fillColor=UIColor.clearColor.CGColor;
    part.strokeColor=UIColor.whiteColor.CGColor;
    [self.layer addSublayer:part];
    [self.parts addObject:part];
}
- (instancetype)initWithIndex:(NSInteger)index {
    if(!(self=[super initWithFrame:CGRectMake(0,0,44,44)]))return nil;
    self.tag=index;
    self.parts=[NSMutableArray array];
    self.layer.cornerRadius=22;
    self.tintColor=UIColor.whiteColor;
    self.backgroundColor=UIColor.systemGrayColor;
    if(index==0){
        [self addStroke:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(12,19,2,2)]];
        for(int ring=1;ring<=3;ring++){
            [self addStroke:[UIBezierPath bezierPathWithArcCenter:CGPointMake(13,20) radius:5*ring startAngle:-M_PI*0.75 endAngle:-M_PI*0.25 clockwise:YES]];
        }
    }else if(index==2){
        UIBezierPath *mast=[UIBezierPath bezierPathWithOvalInRect:CGRectMake(12,10,2,2)];
        [mast moveToPoint:CGPointMake(13,13)];[mast addLineToPoint:CGPointMake(13,23)];
        [self addStroke:mast];
        for(int ring=1;ring<=2;ring++){
            CGFloat radius=ring*5.25;
            UIBezierPath *waves=[UIBezierPath bezierPathWithArcCenter:CGPointMake(13,11) radius:radius startAngle:-0.8 endAngle:0.8 clockwise:YES];
            [waves appendPath:[UIBezierPath bezierPathWithArcCenter:CGPointMake(13,11) radius:radius startAngle:M_PI-0.8 endAngle:M_PI+0.8 clockwise:YES]];
            [self addStroke:waves];
        }
    }else if(index==3){
        for(int link=0;link<2;link++){
            CGRect r=CGRectMake(link?11:1,link?12:6,14,8);
            [self addStroke:[UIBezierPath bezierPathWithRoundedRect:r cornerRadius:4]];
        }
    }else if(index==1){
        UIBezierPath *p=[UIBezierPath bezierPath];
        [p moveToPoint:CGPointMake(6,7)];[p addLineToPoint:CGPointMake(19,18)];
        [p addLineToPoint:CGPointMake(12,24)];[p addLineToPoint:CGPointMake(12,2)];
        [p addLineToPoint:CGPointMake(19,8)];[p addLineToPoint:CGPointMake(6,19)];
        [self addStroke:p];
    }else{
        [self setImage:[UIImage systemImageNamed:@"arrow.clockwise"] forState:UIControlStateNormal];
    }
    return self;
}
- (void)stopMotion {
    self.playingMode=QCMotionStill;
    for(CAShapeLayer *part in self.parts)[part removeAllAnimations];
    [self.imageView.layer removeAnimationForKey:@"respring"];
    if(self.tag==4)self.tintColor=UIColor.whiteColor;
}
- (void)showPower:(BOOL)on mode:(QCMotionMode)mode {
    self.backgroundColor=on?UIColor.systemBlueColor:UIColor.systemGrayColor;
    // Remember the last presentation even after a one-shot animation finishes.
    if(!QCMotionChanged(self.playingMode,mode))return;
    [self stopMotion];
    self.playingMode=mode;
    if(mode==QCMotionStill)return;
    UIColor *ice=[UIColor colorWithRed:0.56 green:0.9 blue:1 alpha:1];
    NSArray *colors=@[(__bridge id)ice.CGColor,(__bridge id)UIColor.whiteColor.CGColor];
    for(NSUInteger i=0;i<self.parts.count;i++){
        CAShapeLayer *part=self.parts[i];
        CAKeyframeAnimation *light=[CAKeyframeAnimation animationWithKeyPath:@"strokeColor"];
        CFTimeInterval duration=self.tag==3?2:(self.tag==1?1.2:(self.tag==0?0.8:1));
        if(self.tag==1){
            light.values=@[colors[0],colors[1],colors[0],colors[1],colors[1]];
            light.keyTimes=@[@0,@0.25,@0.5,@0.75,@1];
        }else{
            CGFloat onset=0.05+0.5*i/self.parts.count;
            light.values=@[colors[0],colors[0],colors[1],colors[1]];
            light.keyTimes=@[@0,@(onset),@(onset+0.25),@1];
        }
        light.duration=duration;
        CAAnimationGroup *group=[CAAnimationGroup animation];
        if(self.tag==3){
            CAKeyframeAnimation *slide=[CAKeyframeAnimation animationWithKeyPath:@"transform.translation.x"];
            slide.values=@[@(i?4:-4),@0,@0];slide.keyTimes=@[@0,@0.55,@1];slide.duration=duration;
            group.animations=@[slide,light];
        }else group.animations=@[light];
        // In loop mode the final white glyph rests between cycles.
        group.duration=duration+(mode==QCMotionLoop?0.8:0);
        group.repeatCount=mode==QCMotionLoop?HUGE_VALF:0;
        [part addAnimation:group forKey:@"radio"];
    }
}
- (void)rotateArrow {
    self.tintColor=UIColor.systemBlueColor;
    CABasicAnimation *spin=[CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
    spin.fromValue=@0;spin.toValue=@(2*M_PI);spin.duration=2;
    [self.imageView.layer addAnimation:spin forKey:@"respring"];
}
@end
