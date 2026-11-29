#import <UIKit/UIKit.h>
@class QCRadioButton;
// Both bundles are loaded by SpringBoard. Resolve the existing action owner at
// runtime so that installing or disabling one component cannot break loading.
@protocol QCNativeControls <NSObject>
+ (id<QCNativeControls>)nativeController;
- (void)nativeRadio:(QCRadioButton *)button presenter:(UIViewController *)presenter;
- (void)nativeItem:(NSString *)identifier profile:(NSString *)profile presenter:(UIViewController *)presenter;
- (void)nativeDismissed:(UIViewController *)presenter;
- (NSString *)nativeAirLabel;
- (void)nativeOpenSettings;
- (void)nativeHotspotFrom:(UIViewController *)presenter;
@end
