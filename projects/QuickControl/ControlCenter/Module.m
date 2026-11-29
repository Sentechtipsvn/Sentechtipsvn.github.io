#import <ControlCenterUIKit/CCUIContentModule-Protocol.h>
#import <notify.h>
#import "QCTrays.h"
#import "QCRuntime.h"
#import "QCRadioButtonInterface.h"
#import "QCNativeControls.h"
#import "QCRoundButtonInterface.h"

@protocol QCCCDismissal <NSObject>
- (void)dismissAnimated:(BOOL)animated completion:(void (^)(void))completion;
@end

@interface QCContent : UIViewController <CCUIContentModuleContentViewController>
@property(nonatomic) BOOL expanded, visible, available;
@property(nonatomic,strong) NSArray<QCRadioButton *> *radios;
@property(nonatomic,strong) UIScrollView *scroll;
@property(nonatomic,strong) UIButton *profileButton, *gear;
@property(nonatomic,strong) UILabel *message;
@property(nonatomic,strong) NSArray<QCRoundButton *> *tiles;
@property(nonatomic,strong) NSArray *items;
@property(nonatomic,strong) NSDictionary *settings;
@property(nonatomic,strong) NSTimer *timer;
@property(nonatomic) int changeToken, lockToken;
@property(nonatomic) NSUInteger rowBreak;
@end

@implementation QCContent
- (id<QCNativeControls>)driver {
    Class<QCNativeControls> cls=NSClassFromString(@"QCOverlay");
    return [cls respondsToSelector:@selector(nativeController)]?[cls nativeController]:nil;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.clipsToBounds=YES;
    self.scroll=[UIScrollView new];[self.view addSubview:self.scroll];
    self.profileButton=[UIButton buttonWithType:UIButtonTypeSystem];
    [self.profileButton addTarget:self action:@selector(switchTray) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.profileButton];
    self.message=[UILabel new];self.message.textColor=UIColor.whiteColor;self.message.textAlignment=NSTextAlignmentCenter;
    self.message.font=[UIFont systemFontOfSize:13];self.message.numberOfLines=2;[self.view addSubview:self.message];
    __weak QCContent *weakSelf=self;
    self.gear=[UIButton buttonWithType:UIButtonTypeSystem];
    self.gear.tintColor=UIColor.whiteColor;
    [self.gear setImage:[UIImage systemImageNamed:@"gearshape"] forState:UIControlStateNormal];
    self.gear.accessibilityLabel=@"Cài đặt QuickControl";
    [self.gear addTarget:self action:@selector(openSettings) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.gear];
    self.changeToken=-1;self.lockToken=-1;
    int token;
    if(notify_register_dispatch("com.apple.springboard.lockstate",&token,dispatch_get_main_queue(),^(__unused int t){if(weakSelf.visible)[weakSelf reload];})==0)self.lockToken=token;
    if(notify_register_dispatch("vn.sentechtips.quickcontrol.changed",&token,dispatch_get_main_queue(),^(__unused int t){if(weakSelf.visible)[weakSelf reload];})==0)self.changeToken=token;
    [self reload];
}
- (void)dealloc {if(self.isViewLoaded && self.changeToken>=0)notify_cancel(self.changeToken);if(self.isViewLoaded && self.lockToken>=0)notify_cancel(self.lockToken);[self.timer invalidate];}
- (void)makeRadios {
    if(self.radios.count)return;
    Class cls=NSClassFromString(@"QCRadioButton");
    if(!cls)return;
    NSMutableArray *buttons=[NSMutableArray array];
    for(NSNumber *index in @[@0,@1,@2,@4]){
        QCRadioButton *b=[[cls alloc]initWithIndex:index.integerValue];
        b.accessibilityLabel=@[@"Wi-Fi",@"Bluetooth",@"Dữ liệu di động",@"Phát Wi-Fi",@"Khởi động lại SpringBoard"][b.tag];
        [b addTarget:self action:@selector(radio:) forControlEvents:UIControlEventTouchUpInside];
        [self.view addSubview:b];[buttons addObject:b];
    }
    self.radios=buttons;
}
// Compose the module grid locally so an upgrade never edits saved trays.
- (NSArray *)gridItems {
    NSArray *all=QCItems(self.settings);
    NSUInteger limit=QCDisplayLimit(self.settings);
    NSMutableArray *grid=[[all subarrayWithRange:NSMakeRange(0,MIN(limit,all.count))] mutableCopy];
    NSUInteger air=[[grid valueForKey:@"kind"] indexOfObject:@"airdrop"];
    if(grid.count==limit){
        // Reserve a cell while keeping a visible AirDrop in the grid.
        [grid removeObjectAtIndex:air==limit-1?limit-2:limit-1];
        if(air==limit-1)air--;
    }
    NSUInteger slot=air==NSNotFound?grid.count:(air%4==3?air:air+1);
    // Start the pair on the next row if the last column has no neighbour.
    self.rowBreak=(air!=NSNotFound && air%4==3)?slot:NSNotFound;
    [grid insertObject:@{@"kind":@"hotspot",@"title":@"Phát Wi-Fi",@"symbol":@"personalhotspot"} atIndex:slot];
    return grid;
}
- (void)reload {
    self.settings=QCLoadTrays();
    [self makeRadios];
    for(UIView *v in self.tiles)[v removeFromSuperview];
    BOOL allowed=self.settings && QCEnabled(self.settings) && !QCLocked() && self.driver;
    self.available=allowed;
    self.items=allowed?[self gridItems]:@[];
    NSMutableArray *tiles=[NSMutableArray array];
    NSInteger index=0;
    for(NSDictionary *item in self.items){
        QCRoundButton *tile=[[NSClassFromString(@"QCRoundButton") alloc] initWithFrame:CGRectZero];
        if(!tile)break;
        tile.caption.text=item[@"title"];
        tile.caption.textColor=UIColor.whiteColor;
        tile.disc.image=QCItemIcon(item);
        tile.disc.backgroundColor=UIColor.systemGrayColor;
        if(item[@"iconPNG"])tile.disc.contentMode=UIViewContentModeScaleAspectFill;
        tile.square=[self.settings[@"square"] boolValue];
        tile.accessibilityLabel=item[@"title"];tile.tag=index++;
        [tile addTarget:self action:@selector(openItem:) forControlEvents:UIControlEventTouchUpInside];
        [self.scroll addSubview:tile];[tiles addObject:tile];
    }
    self.tiles=tiles;
    [self.profileButton setTitle:[QCTrayTitle(self.settings[@"active"]) stringByAppendingString:@" ▾"] forState:UIControlStateNormal];
    self.message.text=QCLocked()?@"Mở khóa để dùng":@"Mở QuickControl hoặc respring";
    [self.view setNeedsLayout];[self refresh];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if(!self.isViewLoaded)return;
    CGSize size=self.view.bounds.size;
    BOOL expanded=self.expanded;
    self.profileButton.hidden=!expanded || !self.available;
    self.gear.hidden=self.profileButton.hidden;
    self.gear.frame=CGRectMake(size.width-48,55,44,44);
    self.scroll.hidden=!expanded || !self.available;
    self.message.hidden=self.available;
    self.message.frame=self.view.bounds;
    self.profileButton.frame=CGRectMake(8,55,MAX(0,size.width-60),44);
    for(NSUInteger i=0;i<self.radios.count;i++){
        QCRadioButton *b=self.radios[i];
        b.hidden=!self.available;
        CGFloat x=size.width*(i+0.5)/4;
        CGFloat y=expanded?28:size.height/2;
        b.frame=CGRectMake(x-22,y-22,44,44);
    }
    self.scroll.frame=CGRectMake(4,104,MAX(0,size.width-8),MAX(0,size.height-104));
    CGFloat col=self.scroll.bounds.size.width/4;
    for(UIButton *tile in self.tiles){
        NSUInteger slot=(NSUInteger)tile.tag;
        if(slot>=self.rowBreak)slot++;
        tile.frame=CGRectMake((slot%4)*col,(slot/4)*88,col,86);
    }
    self.scroll.contentSize=CGSizeMake(self.scroll.bounds.size.width,[self gridRows]*88);
}
- (BOOL)providesOwnPlatter {return NO;}
- (CGFloat)preferredExpandedContentWidth {return MIN(360,UIScreen.mainScreen.bounds.size.width-24);}
- (NSUInteger)gridRows {return (self.items.count+(self.rowBreak<self.items.count)+3)/4;}
- (CGFloat)preferredExpandedContentHeight {return MIN(112+MAX((NSUInteger)1,[self gridRows])*88,UIScreen.mainScreen.bounds.size.height-70);}
- (BOOL)shouldBeginTransitionToExpandedContentModule {return self.available;}
- (BOOL)shouldFinishTransitionToExpandedContentModule {return self.available;}
- (void)willTransitionToExpandedContentMode:(BOOL)expanded {
    self.expanded=expanded;
    for(UIButton *b in self.radios)[b cancelTrackingWithEvent:nil];
    [self.view setNeedsLayout];[self refresh];
}
- (void)didTransitionToExpandedContentMode:(BOOL)expanded {self.expanded=expanded;[self.view setNeedsLayout];}
- (void)controlCenterWillPresent {
    [self loadViewIfNeeded];self.visible=YES;[self reload];
    if(!self.timer){
        __weak QCContent *weakSelf=self;
        self.timer=[NSTimer scheduledTimerWithTimeInterval:2 repeats:YES block:^(__unused NSTimer *timer){[weakSelf refresh];}];
    }
}
- (void)viewWillAppear:(BOOL)animated {[super viewWillAppear:animated];[self controlCenterWillPresent];}
- (void)controlCenterDidDismiss {
    self.visible=NO;self.expanded=NO;[self.timer invalidate];self.timer=nil;
    [self.driver nativeDismissed:self];for(QCRadioButton *radio in self.radios)[radio stopMotion];
}
- (void)viewDidDisappear:(BOOL)animated {[super viewDidDisappear:animated];if(!self.presentedViewController)[self controlCenterDidDismiss];}
- (void)refresh {
    if(!self.visible)return;
    BOOL allowed=self.settings && QCEnabled(self.settings) && !QCLocked() && self.driver;
    if(self.available!=allowed){[self reload];return;}
    if(!allowed)return;
    QCNotify(CFSTR("vn.sentechtips.sharewifi.refresh"));
    NSDictionary *status=QCSWStatus();
    if(self.expanded){
        for(QCRoundButton *tile in self.tiles){
            NSDictionary *item=self.items[tile.tag];
            if([item[@"kind"] isEqual:@"hotspot"]){
                id power=status[@"powers"][@"hotspot"];
                BOOL known=QCSWFresh(status) && [power isKindOfClass:NSNumber.class];
                BOOL on=known && [power boolValue];
                NSString *state=known?(on?@"Bật":@"Tắt"):@"Chưa rõ";
                tile.disc.backgroundColor=on?UIColor.systemBlueColor:UIColor.systemGrayColor;
                tile.caption.text=[NSString stringWithFormat:@"%@\n%@",item[@"title"],state];
                tile.accessibilityValue=state;
            }else if([item[@"kind"] isEqual:@"airdrop"]){
                NSString *state=[self.driver nativeAirLabel];
                tile.caption.text=[NSString stringWithFormat:@"%@\n%@",item[@"title"],state];
                tile.accessibilityValue=state;
            }
        }
    }
    for(QCRadioButton *b in self.radios){
        if(b.tag==4)continue;
        id value=status[@"powers"][@[@"wifi",@"bluetooth",@"data",@"hotspot"][b.tag]];
        BOOL known=QCSWFresh(status)&&[value isKindOfClass:NSNumber.class];
        BOOL on=known && [value boolValue];
        [b showPower:on mode:QCVisibleMotion(QCMotionPreference(self.settings),on,YES,UIAccessibilityIsReduceMotionEnabled())];
        b.accessibilityValue=known?(on?@"Bật":@"Tắt"):@"Chưa rõ";
    }
}
- (void)radio:(QCRadioButton *)button {
    if(!self.visible || !self.available || QCLocked())return;
    [self.driver nativeRadio:button presenter:self];
}
- (void)openSettings {
    if(!self.visible || !self.available || QCLocked())return;
    void (^open)(void)=^{if(!QCLocked())[self.driver nativeOpenSettings];};
    id<QCCCDismissal> cc=QCObject(NSClassFromString(@"SBControlCenterController"),@"sharedInstance");
    if([cc respondsToSelector:@selector(dismissAnimated:completion:)])[cc dismissAnimated:YES completion:open];
    else open();
}
- (void)switchTray {
    if(!self.available || QCLocked())return;
    if(QCChangeTrays(NO,^BOOL(NSMutableDictionary *s){QCSelectTray(s,QCOtherTray(s[@"active"]));return YES;}))[self reload];
}
- (void)openItem:(UIButton *)button {
    if(!self.visible || !self.available || QCLocked() || (NSUInteger)button.tag>=self.items.count)return;
    NSDictionary *item=self.items[button.tag];NSString *profile=self.settings[@"active"];
    if([item[@"kind"] isEqual:@"hotspot"]){
        [self.driver nativeHotspotFrom:self];
        return;
    }
    void (^perform)(void)=^{if(!QCLocked())[self.driver nativeItem:item[@"id"] profile:profile presenter:self];};
    BOOL stay=[item[@"kind"] isEqual:@"airdrop"] || ([item[@"kind"] isEqual:@"sharewifi"] && QCSWFresh(QCSWStatus()));
    id<QCCCDismissal> cc=QCObject(NSClassFromString(@"SBControlCenterController"),@"sharedInstance");
    if(!stay && [cc respondsToSelector:@selector(dismissAnimated:completion:)])[cc dismissAnimated:YES completion:perform];
    else perform();
}
@end

@interface QCModule : NSObject <CCUIContentModule>
@property(nonatomic,strong) QCContent *content;
@end
@implementation QCModule
- (instancetype)init {if((self=[super init]))_content=[QCContent new];return self;}
- (UIViewController<CCUIContentModuleContentViewController> *)contentViewController {return self.content;}
- (UIViewController *)backgroundViewController {return nil;}
@end
