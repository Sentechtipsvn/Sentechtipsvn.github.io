#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "QCToolbarMotion.h"

@interface QCRadioButton : UIButton
@property(nonatomic,strong) NSMutableArray<CAShapeLayer *> *parts;
@property(nonatomic) QCMotionMode playingMode;
- (instancetype)initWithIndex:(NSInteger)index;
- (void)showPower:(BOOL)on mode:(QCMotionMode)mode;
- (void)stopMotion;
- (void)rotateArrow;
@end

