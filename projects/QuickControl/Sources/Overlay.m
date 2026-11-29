#import "QCRoundButton.h"
#import <spawn.h>
#import <errno.h>
#import <sys/wait.h>
extern char **environ;
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <dlfcn.h>
#import <notify.h>
#import <sys/utsname.h>
#import "QCTrays.h"
#import "QCRuntime.h"

#import "QCRadioButton.h"
#import "QCAirDrop.h"
#import "QCNativeControls.h"
@class QCOverlay;
static QCOverlay *overlay;
@interface QCWindow : UIWindow
@property(nonatomic,weak) QCOverlay *panel;
@end
@interface QCOverlay : UIViewController <QCNativeControls>
@property(nonatomic,weak) UIViewController *nativePresenter;
@property(nonatomic,weak) QCRadioButton *nativeRestart;
@property(nonatomic,strong) id<QCAirDropMode> airDrop;
@property(nonatomic,strong) QCWindow *window;
@property(nonatomic,strong) UIControl *backdrop;
@property(nonatomic,strong) UIView *handle;
@property(nonatomic,strong) UIVisualEffectView *card;
@property(nonatomic,strong) UIView *header,*toolbar;
@property(nonatomic,strong) NSString *radioRequest,*urlRequest;
@property(nonatomic,strong) NSDate *radioDate;
@property(nonatomic,copy) NSString *pendingPowerKey;
@property(nonatomic,strong) NSNumber *previousPower;
@property(nonatomic) BOOL compact;
@property(nonatomic,strong) UIScrollView *scroll;
@property(nonatomic,strong) UIStackView *stack;
@property(nonatomic,strong) UILabel *message;
@property(nonatomic,strong) UIButton *traySelector;
@property(nonatomic) BOOL airBusy;
@property(nonatomic,strong) NSUUID *pendingRespring;
@property(nonatomic,strong) NSMutableArray<UIButton *> *tiles;
@property(nonatomic,strong) NSArray *items;
@property(nonatomic,strong) NSDictionary *settings;
@property(nonatomic,strong) NSTimer *timer;
@property(nonatomic) BOOL expanded;
@property(nonatomic) BOOL animating;
@property(nonatomic) BOOL openedByPan;
@property(nonatomic) BOOL dragging;
@property(nonatomic) CGFloat dragStart;
@property(nonatomic) double position;
@property(nonatomic) NSTimeInterval lastTap;
- (void)start;
- (void)reloadSettings;
- (void)toggle;
- (void)close;
- (void)syncVisibility;
- (BOOL)accepts:(CGPoint)point;
@end
@implementation QCWindow
- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {(void)event;return [self.panel accepts:point];}
@end
@implementation QCOverlay
+ (id<QCNativeControls>)nativeController {return overlay;}
- (UIViewController *)actionPresenter {
    return self.nativePresenter.viewIfLoaded.window ? self.nativePresenter : self;
}
- (void)nativeRadio:(QCRadioButton *)button presenter:(UIViewController *)presenter {
    if(QCLocked() || !QCEnabled(self.settings) || button.tag<0 || button.tag>4)return;
    self.nativePresenter=presenter;
    if(button.tag==4)self.nativeRestart=button;
    [self radio:button];
}
- (void)nativeItem:(NSString *)identifier profile:(NSString *)profile presenter:(UIViewController *)presenter {
    if(QCLocked() || !QCEnabled(self.settings) || ![profile isEqual:self.settings[@"active"]])return;
    self.nativePresenter=presenter;
    for(NSDictionary *item in self.items)if([item[@"id"] isEqual:identifier]){
        [self activateItem:item];return;
    }
}
- (void)nativeDismissed:(UIViewController *)presenter {
    if(self.nativePresenter!=presenter)return;
    if(self.nativeRestart){self.pendingRespring=nil;[self.nativeRestart stopMotion];self.nativeRestart.enabled=YES;self.nativeRestart=nil;}
    self.nativePresenter=nil;
}
- (void)nativeOpenSettings {if(!QCLocked() && QCEnabled(self.settings))[self openSettings];}
- (NSString *)nativeAirLabel {return [self airLabel:[self airMode]];}
- (void)loadView {
    self.view=[[UIView alloc]initWithFrame:UIScreen.mainScreen.bounds];self.view.backgroundColor=UIColor.clearColor;
    self.backdrop=[UIControl new];self.backdrop.backgroundColor=[UIColor colorWithWhite:0 alpha:0.20];
    [self.backdrop addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.backdrop];self.backdrop.hidden=YES;
    self.card=[[UIVisualEffectView alloc]initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial]];
    self.card.layer.cornerRadius=28;self.card.clipsToBounds=YES;
    self.card.layer.borderWidth=0.5;self.card.layer.borderColor=[QCGreen() colorWithAlphaComponent:0.24].CGColor;
    [self.view addSubview:self.card];self.card.hidden=YES;
    self.header=[UIView new];self.toolbar=[UIView new];self.message=[UILabel new];
    self.traySelector=[UIButton buttonWithType:UIButtonTypeSystem];
    [self.traySelector addTarget:self action:@selector(selectProfile) forControlEvents:UIControlEventTouchUpInside];
    [self.card.contentView addSubview:self.traySelector];
    self.message.font=[UIFont preferredFontForTextStyle:UIFontTextStyleCaption1];self.message.numberOfLines=2;
    for(UIView *v in @[self.header,self.toolbar,self.message])[self.card.contentView addSubview:v];
    self.scroll=[UIScrollView new];self.scroll.translatesAutoresizingMaskIntoConstraints=NO;
    [self.card.contentView addSubview:self.scroll];
    self.stack=[UIStackView new];self.stack.axis=UILayoutConstraintAxisVertical;self.stack.spacing=12;self.stack.translatesAutoresizingMaskIntoConstraints=NO;
    [self.scroll addSubview:self.stack];
    [NSLayoutConstraint activateConstraints:@[
        [self.scroll.leadingAnchor constraintEqualToAnchor:self.card.contentView.leadingAnchor],
        [self.scroll.trailingAnchor constraintEqualToAnchor:self.card.contentView.trailingAnchor],
        [self.scroll.topAnchor constraintEqualToAnchor:self.card.contentView.topAnchor constant:146],
        [self.scroll.bottomAnchor constraintEqualToAnchor:self.card.contentView.bottomAnchor],
        [self.stack.topAnchor constraintEqualToAnchor:self.scroll.contentLayoutGuide.topAnchor constant:18],
        [self.stack.bottomAnchor constraintEqualToAnchor:self.scroll.contentLayoutGuide.bottomAnchor constant:-18],
        [self.stack.leadingAnchor constraintEqualToAnchor:self.scroll.frameLayoutGuide.leadingAnchor constant:16],
        [self.stack.trailingAnchor constraintEqualToAnchor:self.scroll.frameLayoutGuide.trailingAnchor constant:-16]]];
    self.handle=[UIView new];self.handle.accessibilityLabel=@"Mở QuickControl";self.handle.accessibilityTraits=UIAccessibilityTraitButton;self.handle.isAccessibilityElement=YES;
    UIView *pill=[UIView new];pill.tag=70;pill.backgroundColor=[QCGreen()colorWithAlphaComponent:0.82];pill.layer.cornerRadius=3;
    [self.handle addSubview:pill];[self.view addSubview:self.handle];
    [self.handle addGestureRecognizer:[[UITapGestureRecognizer alloc]initWithTarget:self action:@selector(toggle)]];
    [self.handle addGestureRecognizer:[[UIPanGestureRecognizer alloc]initWithTarget:self action:@selector(pan:)]];
}
- (BOOL)accessibilityPerformMagicTap {[self toggle];return YES;}
- (void)start {
    self.window=[[QCWindow alloc]initWithFrame:UIScreen.mainScreen.bounds];self.window.panel=self;
    self.window.windowLevel=UIWindowLevelAlert+1;self.window.backgroundColor=UIColor.clearColor;
    self.window.rootViewController=self;self.window.hidden=YES;
    [self reloadSettings];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(motionPreferenceChanged:) name:UIAccessibilityReduceMotionStatusDidChangeNotification object:nil];
    self.timer=[NSTimer scheduledTimerWithTimeInterval:3 target:self selector:@selector(tick) userInfo:nil repeats:YES];
}
- (BOOL)accepts:(CGPoint)point {
    return QCShouldInteract(QCLocked(),self.expanded,!self.handle.hidden,CGRectContainsPoint(self.handle.frame,point));
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGRect b=self.view.bounds;UIEdgeInsets safe=self.view.safeAreaInsets;
    CGFloat top=MAX(safe.top,28)+12,bottom=MAX(safe.bottom,16)+12;
    CGFloat range=MAX(1,b.size.height-top-bottom-72);
    BOOL right=QCRight(self.settings);
    self.handle.frame=CGRectMake(right?b.size.width-22:0,top+range*self.position,22,72);
    [self.handle viewWithTag:70].frame=CGRectMake(right?12:4,8,6,56);
    self.backdrop.frame=b;
    CGFloat width=MIN(356,b.size.width-28),height=MIN(b.size.height-top-bottom,self.compact?146:166+ceil((double)self.items.count/[self columns])*96);
    height=MAX(146,height);
    CGFloat y=MIN(MAX(top,CGRectGetMidY(self.handle.frame)-height/2),b.size.height-bottom-height);
    self.header.frame=CGRectMake(11,4,width-22,44);
    [self.header viewWithTag:81].frame=CGRectMake(92,0,width-206,44);
    [self.header viewWithTag:82].frame=CGRectMake(width-66,0,44,44);
    self.toolbar.frame=CGRectMake(12,52,width-24,44);
    CGFloat slot=(width-24)/5;
    for(UIButton *b in self.toolbar.subviews)b.frame=CGRectMake(slot*(b.tag+0.5)-22,0,44,44);
    self.message.frame=CGRectMake(16,99,width-144,45);
    self.traySelector.frame=CGRectMake(width-124,99,112,44);
    self.card.frame=CGRectMake(right?b.size.width-width-14:14,y,width,height);
}
- (void)viewWillTransitionToSize:(CGSize)size withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
    [self close];[super viewWillTransitionToSize:size withTransitionCoordinator:coordinator];
}
- (NSUInteger)columns {return UIContentSizeCategoryIsAccessibilityCategory(self.traitCollection.preferredContentSizeCategory)?2:4;}
- (void)traitCollectionDidChange:(UITraitCollection *)old {
    [super traitCollectionDidChange:old];
    if(self.header && ![self.traitCollection.preferredContentSizeCategory isEqual:old.preferredContentSizeCategory])[self reloadSettings];
}
- (void)collapse {self.compact=YES;self.scroll.hidden=YES;[self.view setNeedsLayout];}
- (void)expand {self.compact=NO;self.scroll.hidden=NO;[self.view setNeedsLayout];}
- (void)radio:(UIButton *)button {
    if(QCLocked())return;
    if(button.tag==4){
        UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Khởi động lại SpringBoard?" message:@"Màn hình chính sẽ tải lại." preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:nil]];
        [a addAction:[UIAlertAction actionWithTitle:@"Respring" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *action){
            if(QCLocked())return;
            if(self.pendingRespring)return;
            QCRadioButton *restart=(QCRadioButton *)button;
            if(UIAccessibilityIsReduceMotionEnabled() || QCMotionPreference(self.settings)==QCMotionStill){
                [self respringNow];return;
            }
            NSUUID *request=NSUUID.UUID;
            self.pendingRespring=request;restart.enabled=NO;
            [restart rotateArrow];
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,2*NSEC_PER_SEC),dispatch_get_main_queue(),^{
                if(self.pendingRespring!=request)return;
                self.pendingRespring=nil;restart.enabled=YES;[restart stopMotion];
                if((self.expanded || self.nativePresenter.viewIfLoaded.window) && !QCLocked())[self respringNow];
            });
        }]];
        [[self actionPresenter] presentViewController:a animated:YES completion:nil];return;
    }
    [self togglePower:@[@"wifi",@"bluetooth",@"data",@"hotspot"][button.tag]];
}
- (void)nativeHotspotFrom:(UIViewController *)presenter {
    if(QCLocked() || !QCEnabled(self.settings))return;
    self.nativePresenter=presenter;
    [self togglePower:@"hotspot"];
}
- (void)togglePower:(NSString *)key {
    NSDictionary *s=QCSWStatus();
    if(!QCSWFresh(s)||[s[@"version"] compare:@"0.2.1" options:NSNumericSearch]==NSOrderedAscending){
        [self alert:@"Cần ShareWifi 0.2.1 đang hoạt động để đổi kết nối."];return;
    }
    id power=s[@"powers"][key];
    if(![power isKindOfClass:NSNumber.class]||[s[@"busy"] boolValue]||self.radioRequest){[self alert:@"Chưa sẵn sàng. Đợi trạng thái kết nối cập nhật."];return;}
    NSString *identifier=NSUUID.UUID.UUIDString;
    NSDictionary *request=@{@"id":identifier,@"created":@(NSDate.date.timeIntervalSince1970),@"action":[NSString stringWithFormat:@"set.%@.%d",key,![power boolValue]]};
    if(![request writeToFile:@"/var/mobile/Library/ShareWifi/request.plist" atomically:YES]){[self alert:@"Không gửi được yêu cầu đến ShareWifi."];return;}
    self.radioRequest=identifier;self.radioDate=NSDate.date;self.pendingPowerKey=key;self.previousPower=power;
    self.message.text=@"Đang đổi kết nối…";QCNotify(CFSTR("vn.sentechtips.sharewifi.request"));
}
- (void)respringNow {
    if(QCLocked())return;
    const char *path="/var/jb/usr/bin/sbreload";char *const args[]={(char *)path,NULL};
    pid_t pid;int error=posix_spawn(&pid,path,NULL,NULL,args,environ);
    if(error){[self alert:@"Không chạy được sbreload. Kiểm tra gói uikittools."];return;}
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0),^{int status;pid_t done;
        do {done=waitpid(pid,&status,0);}while(done<0 && errno==EINTR);
        if(done>0 && status!=0)dispatch_async(dispatch_get_main_queue(),^{[self alert:@"SpringBoard chưa tải lại."];});
    });
}
- (void)motionPreferenceChanged:(NSNotification *)note {
    (void)note;
    if(UIAccessibilityIsReduceMotionEnabled() && self.pendingRespring){
        [self stopToolbarMotion];
    }
    [self updateShareWifi];
}
- (void)stopToolbarMotion {
    self.pendingRespring=nil;
    for(QCRadioButton *button in self.toolbar.subviews){
        [button stopMotion];
        if(button.tag==4)button.enabled=YES;
    }
}
- (void)buildHeader {
    for(UIView *v in self.header.subviews)[v removeFromSuperview];

    NSArray *colors=@[UIColor.systemRedColor,UIColor.systemYellowColor,UIColor.systemGreenColor];
    for(NSInteger i=0;i<3;i++){
        UIButton *b=[UIButton buttonWithType:UIButtonTypeCustom];b.frame=CGRectMake(8+i*28,0,28,44);
        UIView *dot=[[UIView alloc]initWithFrame:CGRectMake(4,12,20,20)];dot.layer.cornerRadius=10;
        dot.backgroundColor=colors[i];dot.userInteractionEnabled=NO;[b addSubview:dot];
        b.accessibilityLabel=@[@"Đóng khay",@"Thu gọn",@"Bung lưới"][i];
        SEL action=i==0?@selector(close):(i==1?@selector(collapse):@selector(expand));
        [b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];[self.header addSubview:b];
    }
    UILabel *title=[UILabel new];title.text=@"QuickControl";title.textAlignment=NSTextAlignmentCenter;
    title.font=[UIFont systemFontOfSize:18 weight:UIFontWeightSemibold];title.tag=81;title.adjustsFontSizeToFitWidth=YES;
    UIButton *gear=[UIButton buttonWithType:UIButtonTypeSystem];gear.tag=82;gear.tintColor=UIColor.labelColor;
    gear.accessibilityLabel=@"Cài đặt QuickControl";[gear setImage:[UIImage systemImageNamed:@"gearshape"] forState:UIControlStateNormal];
    [gear addTarget:self action:@selector(openSettings) forControlEvents:UIControlEventTouchUpInside];[self.header addSubview:gear];[self.header addSubview:title];
    if(self.toolbar.subviews.count)return;
    for(NSInteger i=0;i<5;i++){
        QCRadioButton *b=[[QCRadioButton alloc]initWithIndex:i];
        b.accessibilityLabel=@[@"Wi-Fi",@"Bluetooth",@"Dữ liệu di động",@"Điểm truy cập cá nhân",@"Khởi động lại SpringBoard"][i];
        [b addTarget:self action:@selector(radio:) forControlEvents:UIControlEventTouchUpInside];[self.toolbar addSubview:b];
    }
}

- (void)reloadSettings {
    [self loadViewIfNeeded];
    self.settings=QCLoadTrays();self.position=QCStoredPosition(self.settings);NSArray *all=QCItems(self.settings);self.items=[all subarrayWithRange:NSMakeRange(0,MIN(all.count,QCDisplayLimit(self.settings)))];
    for(UIView *v in self.stack.arrangedSubviews){[self.stack removeArrangedSubview:v];[v removeFromSuperview];}
    self.tiles=[NSMutableArray array];
    [self buildHeader];
    NSUInteger cols=[self columns];
    for(NSUInteger row=0;row<self.items.count;row+=cols){
        UIStackView *line=[UIStackView new];line.distribution=UIStackViewDistributionFillEqually;line.spacing=6;
        for(NSUInteger j=0;j<cols;j++){
            NSUInteger i=row+j;
            if(i>=self.items.count){[line addArrangedSubview:[UIView new]];continue;}
            NSDictionary *item=self.items[i];QCRoundButton *button=[QCRoundButton new];button.tag=i;
            button.caption.text=item[@"title"];button.accessibilityLabel=item[@"title"];button.disc.image=QCItemIcon(item);
            if(item[@"iconPNG"])button.disc.contentMode=UIViewContentModeScaleAspectFill;
            button.square=[self.settings[@"square"]boolValue];button.disc.backgroundColor=UIColor.systemGrayColor;
            [button addGestureRecognizer:[[UILongPressGestureRecognizer alloc]initWithTarget:self action:@selector(holdTile:)]];
            [button.heightAnchor constraintEqualToConstant:cols==2?105:86].active=YES;
            [button addTarget:self action:@selector(tile:) forControlEvents:UIControlEventTouchUpInside];
            [line addArrangedSubview:button];[self.tiles addObject:button];
        }
        [self.stack addArrangedSubview:line];
    }
    [self.traySelector setTitle:[QCTrayTitle(self.settings[@"active"]) stringByAppendingString:@" ▾"] forState:UIControlStateNormal];
    self.message.text=self.items.count?@"Chọn tiện ích":@"Khay trống · Thêm tiện ích trong ⚙";
    [self.view setNeedsLayout];[self syncVisibility];[self updateShareWifi];
}
- (void)publish {
    QCWrite(@{@"version":QC_VERSION,@"updated":@(NSDate.date.timeIntervalSince1970),@"visible":@(self.expanded),@"locked":@(QCLocked()),@"enabled":@(QCEnabled(self.settings))},@"status.plist");QCNotify(QC_STATUS);
}
- (void)syncVisibility {
    BOOL locked=QCLocked();
    if(locked||!QCEnabled(self.settings)) {
        if(self.expanded)[self stopToolbarMotion];
        self.expanded=NO;self.animating=NO;self.card.hidden=YES;self.card.transform=CGAffineTransformIdentity;
        self.backdrop.hidden=YES;self.window.hidden=YES;
    }else {self.window.hidden=NO;self.handle.hidden=self.expanded;}
}
- (void)tick {
    BOOL wasVisible=self.expanded;[self syncVisibility];
    if(wasVisible&&!self.expanded)[self publish];
    if(self.expanded || self.radioRequest){QCNotify(CFSTR("vn.sentechtips.sharewifi.refresh"));[self updateShareWifi];}
}
- (void)toggle {
    if(self.expanded){[self close];return;}
    [self syncVisibility];if(self.animating||QCLocked()||!QCEnabled(self.settings))return;
    self.expanded=YES;self.handle.hidden=YES;self.card.hidden=NO;self.backdrop.hidden=NO;self.animating=YES;
    [self.view setNeedsLayout];[self.view layoutIfNeeded];
    self.card.alpha=0;self.backdrop.alpha=0;self.card.transform=CGAffineTransformMakeTranslation(QCRight(self.settings)?32:-32,0);
    [UIView animateWithDuration:UIAccessibilityIsReduceMotionEnabled()?0:0.22 animations:^{self.card.alpha=1;self.backdrop.alpha=1;self.card.transform=CGAffineTransformIdentity;} completion:^(__unused BOOL done){self.animating=NO;}];
    QCNotify(CFSTR("vn.sentechtips.sharewifi.refresh"));[self updateShareWifi];[self publish];
    UIAccessibilityPostNotification(UIAccessibilityScreenChangedNotification,self.card);
}
- (void)close {
    if(!self.expanded)return;[self stopToolbarMotion];self.expanded=NO;self.card.hidden=YES;self.backdrop.hidden=YES;self.handle.hidden=NO;self.animating=NO;
    [self syncVisibility];[self publish];
}
- (void)pan:(UIPanGestureRecognizer *)g {
    CGPoint t=[g translationInView:self.view];
    if(g.state==UIGestureRecognizerStateBegan){self.dragStart=self.position;self.openedByPan=NO;self.dragging=YES;}
    if(g.state==UIGestureRecognizerStateChanged&&!self.openedByPan) {
        BOOL inward=QCRight(self.settings)?t.x < -24:t.x>24;
        if(inward&&fabs(t.x)>fabs(t.y)*1.3){self.openedByPan=YES;[self toggle];}
        else if(fabs(t.y)>fabs(t.x)) {
            self.position=QCPosition(self.dragStart+t.y/MAX(1,self.view.bounds.size.height-132));[self.view setNeedsLayout];
        }
    }
    if(g.state==UIGestureRecognizerStateEnded||g.state==UIGestureRecognizerStateCancelled||g.state==UIGestureRecognizerStateFailed) {
        self.dragging=NO;
        if(!self.openedByPan) {
            QCChangeTrays(NO,^BOOL(NSMutableDictionary *s){s[@"position"]=@(self.position);return YES;});
        }
    }
}
- (void)updateShareWifi {
    NSDictionary *s=QCSWStatus();BOOL fresh=QCSWFresh(s),on=[s[@"powers"]isKindOfClass:NSDictionary.class]&&[s[@"powers"][@"hotspot"]isEqual:@YES];
    BOOL acknowledged=self.radioRequest && [s[@"lastRequest"] isEqual:self.radioRequest] && ![s[@"busy"] boolValue];
    for(QCRadioButton *b in self.toolbar.subviews){
        if(b.tag==4){b.backgroundColor=UIColor.systemGrayColor;continue;}
        NSString *key=@[@"wifi",@"bluetooth",@"data",@"hotspot"][b.tag];
        id power=fresh?s[@"powers"][key]:nil;
        if(fresh && self.radioRequest && !acknowledged && [self.pendingPowerKey isEqual:key])power=self.previousPower;
        BOOL known=[power isKindOfClass:NSNumber.class];
        b.accessibilityValue=known?([power boolValue]?@"Bật":@"Tắt"):@"Chưa rõ";
        BOOL on=known && [power boolValue];
        QCMotionMode mode=QCVisibleMotion(QCMotionPreference(self.settings),on,self.expanded,UIAccessibilityIsReduceMotionEnabled());
        [b showPower:on mode:mode];
    }
    if(self.radioRequest){
        if(acknowledged){
            self.message.text=QCString(s[@"message"]);self.radioRequest=nil;
        }else if(-self.radioDate.timeIntervalSinceNow>15){self.message.text=@"ShareWifi chưa xác nhận thay đổi.";self.radioRequest=nil;}
    }
    if(self.expanded)[self refreshAirCaption];
    for(QCRoundButton *b in self.tiles)if([self.items[(NSUInteger)b.tag][@"kind"]isEqual:@"sharewifi"]){
        b.accessibilityValue=fresh?(on?@"Đang bật":@"Đang tắt"):@"Chưa rõ";
        b.disc.backgroundColor=UIColor.systemGrayColor;
        b.enabled=!fresh||![s[@"busy"]boolValue];
    }
}
- (void)alert:(NSString *)text {
    if(QCLocked())return;
    if(self.nativePresenter.viewIfLoaded.window){
        UIAlertController *a=[UIAlertController alertControllerWithTitle:@"QuickControl" message:text preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleCancel handler:nil]];
        if(!self.nativePresenter.presentedViewController)[self.nativePresenter presentViewController:a animated:YES completion:nil];
        return;
    }
    if(!self.expanded)[self toggle];self.message.text=text;
}
- (void)launch:(NSString *)bundle {
    if(QCLocked())return;[self close];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        BOOL requested=QCLaunchBundle(bundle);
        if(!requested)dispatch_async(dispatch_get_main_queue(),^{[self alert:@"Chưa mở được ứng dụng. Kiểm tra ứng dụng đã cài và Bundle ID trong Tùy chỉnh."];});
    });
}
- (void)openSettings {[self routeURL:[NSURL URLWithString:@"quickcontrol://settings"]];}
- (void)selectProfile {
    if(QCLocked())return;
    UIAlertController *menu=[UIAlertController alertControllerWithTitle:@"Chọn khay" message:nil preferredStyle:UIAlertControllerStyleAlert];
    for(NSString *key in @[QCPersonal,QCDelivery]){
        [menu addAction:[UIAlertAction actionWithTitle:QCTrayTitle(key) style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a){
            if(QCLocked())return;
            if(!QCChangeTrays(NO,^BOOL(NSMutableDictionary *s){QCSelectTray(s,key);return YES;}))[self alert:@"Chưa lưu được khay."];
        }]];
    }
    [menu addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:menu animated:YES completion:nil];
}
- (void)holdTile:(UILongPressGestureRecognizer *)press {
    if(press.state!=UIGestureRecognizerStateBegan || QCLocked())return;
    NSInteger index=press.view.tag;
    if(index<0 || (NSUInteger)index>=self.items.count)return;
    NSDictionary *item=self.items[index];NSString *profile=self.settings[@"active"];
    [[[UIImpactFeedbackGenerator alloc]initWithStyle:UIImpactFeedbackStyleLight] impactOccurred];
    UIAlertController *menu=[UIAlertController alertControllerWithTitle:item[@"title"] message:nil preferredStyle:UIAlertControllerStyleAlert];
    NSDictionary *labels=@{@"icon":@"Đổi biểu tượng",@"edit":@"Sửa tiện ích",@"move":@"Di chuyển"};
    for(NSString *action in @[@"icon",@"edit",@"move"]){
        [menu addAction:[UIAlertAction actionWithTitle:labels[action] style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a){
            if(QCLocked())return;
            NSURLComponents *c=[NSURLComponents new];c.scheme=@"quickcontrol";c.host=action;
            c.queryItems=@[[NSURLQueryItem queryItemWithName:@"id" value:item[@"id"]],[NSURLQueryItem queryItemWithName:@"tray" value:profile]];
            [self routeURL:c.URL];
        }]];
    }
    NSString *other=QCOtherTray(profile);
    [menu addAction:[UIAlertAction actionWithTitle:[@"Nhân bản sang " stringByAppendingString:QCTrayTitle(other)] style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a){
        if(QCLocked())return;
        BOOL ok=QCChangeTrays(NO,^BOOL(NSMutableDictionary *s){
            NSDictionary *tray=s[@"profiles"][other];NSArray *list=tray[@"items"];
            if(list.count>=50 || ![s[@"active"] isEqual:profile])return NO;
            NSMutableDictionary *copy=[item mutableCopy];copy[@"id"]=NSUUID.UUID.UUIDString;
            QCSetTray(s,other,@{@"items":[list arrayByAddingObject:copy],@"displayLimit":tray[@"displayLimit"]});return YES;
        });
        [self alert:ok?@"Đã nhân bản tiện ích.":@"Khay đã đổi, đã đầy hoặc không lưu được."];
    }]];
    if([item[@"kind"] isEqual:@"airdrop"])[menu addAction:[UIAlertAction actionWithTitle:@"Chế độ AirDrop" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a){[self chooseAirMode];}]];
    [menu addAction:[UIAlertAction actionWithTitle:@"Xóa khỏi khay" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *a){
        UIAlertController *confirm=[UIAlertController alertControllerWithTitle:@"Xóa tiện ích khỏi khay?" message:item[@"title"] preferredStyle:UIAlertControllerStyleAlert];
        [confirm addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:nil]];
        [confirm addAction:[UIAlertAction actionWithTitle:@"Xóa" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *yes){
            if(QCLocked())return;
            BOOL ok=QCChangeTrays(NO,^BOOL(NSMutableDictionary *s){
                if(![s[@"active"] isEqual:profile])return NO;
                NSMutableArray *items=[s[@"items"] mutableCopy];NSUInteger pos=[[items valueForKey:@"id"] indexOfObject:item[@"id"]];
                if(pos==NSNotFound)return NO;[items removeObjectAtIndex:pos];s[@"items"]=items;return YES;
            });if(!ok)[self alert:@"Chưa xóa được tiện ích."];
        }]];
        [self presentViewController:confirm animated:YES completion:nil];
    }]];
    [menu addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:menu animated:YES completion:nil];
}
- (long long)airMode {
    if(!self.airDrop){
        [[NSBundle bundleWithPath:@"/System/Library/PrivateFrameworks/SharingUI.framework"] load];
        self.airDrop=[NSClassFromString(@"SFAirDropDiscoveryController") new];
    }
    return QCReadAirMode(self.airDrop);
}
- (NSString *)airLabel:(long long)mode {
    return mode<0?@"Chưa rõ":@[@"Tắt nhận",@"Chỉ danh bạ",@"Mọi người"][mode];
}
- (void)refreshAirCaption {
    for(QCRoundButton *b in self.tiles){
        NSDictionary *item=self.items[b.tag];
        if([item[@"kind"] isEqual:@"airdrop"]){
            NSString *state=[self airLabel:[self airMode]];
            b.caption.text=[NSString stringWithFormat:@"%@\n%@",item[@"title"],state];
            b.accessibilityValue=state;
        }
    }
}
- (void)chooseAirMode {
    if(QCLocked())return;
    UIAlertController *m=[UIAlertController alertControllerWithTitle:@"Chế độ nhận AirDrop" message:nil preferredStyle:UIAlertControllerStyleAlert];
    for(long long mode=0;mode<3;mode++)[m addAction:[UIAlertAction actionWithTitle:[self airLabel:mode] style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a){[self requestAir:mode confirmed:NO];}]];
    [m addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:m animated:YES completion:nil];
}
- (void)requestAir:(long long)target confirmed:(BOOL)confirmed {
    if(QCLocked() || self.airBusy)return;
    long long current=[self airMode];
    if(current<0){[self alert:@"Mở Cài đặt → Cài đặt chung → AirDrop."];return;}
    NSDictionary *wifi=QCSWStatus();BOOL fresh=QCSWFresh(wifi);
    if(target && !confirmed && (!fresh || [wifi[@"powers"][@"hotspot"] boolValue])){
        NSString *text=fresh?@"Điểm truy cập cá nhân đang bật.":@"Chưa xác minh được Điểm truy cập cá nhân.";
        UIAlertController *a=[UIAlertController alertControllerWithTitle:text message:@"Tiếp tục yêu cầu nhận AirDrop? QuickControl giữ cấu hình ShareWifi hiện tại." preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:nil]];
        [a addAction:[UIAlertAction actionWithTitle:@"Tiếp tục" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *ok){[self requestAir:target confirmed:YES];}]];
        [[self actionPresenter] presentViewController:a animated:YES completion:nil];return;
    }
    self.airBusy=YES;[self.airDrop setDiscoverableMode:target];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,NSEC_PER_SEC),dispatch_get_main_queue(),^{
        self.airBusy=NO;
        if([self airMode]==target){
            long long last=target?:current;if(last>0)QCWrite(@{@"mode":@(last)},@"air-last.plist");
            self.message.text=[@"AirDrop · " stringByAppendingString:[self airLabel:target]];
        }else self.message.text=@"Kiểm tra AirDrop trong Trung tâm điều khiển.";
        [self refreshAirCaption];
    });
}
- (void)toggleAirDrop {
    long long last=[QCRead(@"air-last.plist")[@"mode"] integerValue];
    [self requestAir:[self airMode]==0?(last==2?2:1):0 confirmed:NO];
}
- (void)tile:(UIButton *)sender {
    if(QCLocked()||NSDate.date.timeIntervalSince1970-self.lastTap<0.5)return;
    self.lastTap=NSDate.date.timeIntervalSince1970;
    if(sender.tag<0||(NSUInteger)sender.tag>=self.items.count)return;
    [self activateItem:self.items[(NSUInteger)sender.tag]];
}
- (void)activateItem:(NSDictionary *)item {
    if(QCLocked())return;
    NSString *kind=item[@"kind"],*value=item[@"value"];
    if([kind isEqual:@"airdrop"]){[self toggleAirDrop];return;}
    if([kind isEqual:@"sharewifi"]) {
        NSDictionary *s=QCSWStatus();
        if(!QCSWFresh(s)){[self launch:@"vn.sentechtips.sharewifi"];return;}
        if([s[@"busy"]boolValue])return;
        QCNotify(CFSTR("vn.sentechtips.sharewifi.cc-toggle"));self.message.text=@"Đã gửi lệnh ShareWifi · Dùng chế độ tắt đã chọn trong ShareWifi";
        [self updateShareWifi];return;
    }
    if([kind isEqual:@"app"]){[self launch:value];return;}
    NSURL *url=[kind isEqual:@"shortcut"]?QCShortcutURL(value):QCParsedURL(value);
    if(!url){[self alert:@"Địa chỉ chưa hợp lệ. Kiểm tra lại trong Tùy chỉnh."];return;}
    [self routeURL:url];
}
- (void)routeURL:(NSURL *)url {
    if(self.urlRequest)return;
    NSString *identifier=NSUUID.UUID.UUIDString;
    NSDictionary *request=@{@"id":identifier,@"url":url.absoluteString,@"created":@(NSDate.date.timeIntervalSince1970)};
    if(!QCWrite(request,@"open.plist")){[self alert:@"Không lưu được yêu cầu mở URL."];return;}
    self.urlRequest=identifier;self.message.text=@"Đang mở địa chỉ…";
    [self close];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        BOOL submitted=QCLaunchBundle(QC_BUNDLE);
        dispatch_async(dispatch_get_main_queue(),^{
            if(![self.urlRequest isEqual:identifier])return;
            if(submitted){QCNotify(CFSTR("vn.sentechtips.quickcontrol.open"));return;}
            [NSFileManager.defaultManager removeItemAtPath:[QC_DIRECTORY stringByAppendingPathComponent:@"open.plist"] error:nil];
            self.urlRequest=nil;[self alert:@"Không mở được ứng dụng QuickControl để chuyển URL."];
        });
    });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,6*NSEC_PER_SEC),dispatch_get_main_queue(),^{
        if([self.urlRequest isEqual:identifier])[self checkURLResult:YES];
    });
}
- (void)checkURLResult:(BOOL)timeout {
    if(!self.urlRequest)return;
    NSDictionary *result=QCRead(@"open-result.plist");
    if([result[@"id"] isEqual:self.urlRequest]){
        self.urlRequest=nil;
        if(![result[@"ok"] boolValue])[self alert:@"iOS không mở được địa chỉ. Kiểm tra URL và ứng dụng nhận."];
    }else if(timeout){self.urlRequest=nil;[self alert:@"Chưa nhận được xác nhận mở URL từ iOS."];}
}
@end

static void QCEvent(CFNotificationCenterRef center,void *observer,CFStringRef name,const void *object,CFDictionaryRef info) {
    (void)center;(void)observer;(void)object;(void)info;
    BOOL changed=CFEqual(name,QC_CHANGED),result=CFEqual(name,CFSTR("vn.sentechtips.quickcontrol.open-result"));
    dispatch_async(dispatch_get_main_queue(),^{if(result){[overlay checkURLResult:NO];}else if(changed){[overlay reloadSettings];[overlay publish];}else [overlay toggle];});
}
static int lockToken;
__attribute__((constructor)) static void QCInitialize(void) {
    @autoreleasepool {
        if(![NSBundle.mainBundle.bundleIdentifier isEqual:@"com.apple.springboard"])return;
        struct utsname u;if(uname(&u))return;NSOperatingSystemVersion v=NSProcessInfo.processInfo.operatingSystemVersion;
        if((strcmp(u.machine,"iPhone9,2")&&strcmp(u.machine,"iPhone9,4"))||v.majorVersion!=15||v.minorVersion!=8||v.patchVersion!=8)return;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,5*NSEC_PER_SEC),dispatch_get_main_queue(),^{
            dlopen("/System/Library/Frameworks/MobileCoreServices.framework/MobileCoreServices",RTLD_NOW);
            overlay=[QCOverlay new];[overlay start];
            CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,QCEvent,QC_CHANGED,NULL,CFNotificationSuspensionBehaviorDeliverImmediately);
            CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,QCEvent,QC_TOGGLE,NULL,CFNotificationSuspensionBehaviorDeliverImmediately);
            CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,QCEvent,CFSTR("vn.sentechtips.quickcontrol.open-result"),NULL,CFNotificationSuspensionBehaviorDeliverImmediately);
            notify_register_dispatch("com.apple.springboard.lockstate",&lockToken,dispatch_get_main_queue(),^(__unused int token){
                if(QCLocked()){
                    overlay.urlRequest=nil;
                    [NSFileManager.defaultManager removeItemAtPath:[QC_DIRECTORY stringByAppendingPathComponent:@"open.plist"] error:nil];
                    [overlay dismissViewControllerAnimated:NO completion:nil];
                }
                [overlay close];[overlay syncVisibility];[overlay publish];
            });
            [overlay publish];
        });
    }
}
