#import <UIKit/UIKit.h>
#import "QCQRBitmap.h"
#import "QCTrays.h"
#import "QCBackup.h"

#import <notify.h>
#import <PhotosUI/PhotosUI.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import "QCIconPreview.h"
extern NSData *QCPhotoIcon(NSURL *url);
extern NSData *QCSVGIcon(NSData *data,NSString **message);
static void QCNotice(UIViewController *vc, NSString *message) {
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"QuickControl" message:message preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleCancel handler:nil]];
    [vc presentViewController:a animated:YES completion:nil];
}
static void QCTestOpen(UIViewController *vc, NSURL *url) {
    if(!url){QCNotice(vc,@"URL chưa hợp lệ. Kiểm tra scheme và ký tự trong địa chỉ.");return;}
    __block BOOL finished=NO;
    [UIApplication.sharedApplication openURL:url options:@{} completionHandler:^(BOOL ok){
        if(finished)return;finished=YES;
        if(!ok)QCNotice(vc,@"iOS không mở được địa chỉ. Kiểm tra ứng dụng nhận và URL đã nhập.");
    }];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,3*NSEC_PER_SEC),dispatch_get_main_queue(),^{
        if(!finished && UIApplication.sharedApplication.applicationState==UIApplicationStateActive){
            finished=YES;QCNotice(vc,@"Chưa nhận được kết quả mở URL từ iOS.");
        }
    });
}
@interface QCQR : UIViewController <UITextViewDelegate>
@property(nonatomic,strong) UIScrollView *scroll;
@property(nonatomic,strong) UITextView *input;
@property(nonatomic,strong) UIImageView *imageView;
@property(nonatomic,strong) UIImage *qr;
@end
@implementation QCQR
- (void)viewDidLoad {
    [super viewDidLoad];self.title=@"QR nhanh";self.view.backgroundColor=UIColor.systemGroupedBackgroundColor;
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc]initWithBarButtonSystemItem:UIBarButtonSystemItemAction target:self action:@selector(share)];
    UIScrollView *scroll=[UIScrollView new];self.scroll=scroll;scroll.translatesAutoresizingMaskIntoConstraints=NO;[self.view addSubview:scroll];
    UIStackView *stack=[UIStackView new];stack.axis=UILayoutConstraintAxisVertical;stack.spacing=16;stack.translatesAutoresizingMaskIntoConstraints=NO;[scroll addSubview:stack];
    UILabel *hint=[UILabel new];hint.text=@"Nhập nội dung hoặc đường dẫn để tạo QR ngay trên máy. VietQR theo ngân hàng: thêm phím tắt VietQR của Sếp vào khay.";
    hint.numberOfLines=0;hint.textColor=UIColor.secondaryLabelColor;hint.font=[UIFont preferredFontForTextStyle:UIFontTextStyleBody];[stack addArrangedSubview:hint];
    self.input=[UITextView new];self.input.font=[UIFont preferredFontForTextStyle:UIFontTextStyleBody];self.input.backgroundColor=UIColor.secondarySystemGroupedBackgroundColor;self.input.layer.cornerRadius=14;
    self.input.delegate=self;self.input.accessibilityLabel=@"Nội dung mã QR";self.input.textContainerInset=UIEdgeInsetsMake(12,12,12,12);[self.input.heightAnchor constraintEqualToConstant:132].active=YES;[stack addArrangedSubview:self.input];
    UIButton *make=[UIButton buttonWithType:UIButtonTypeSystem];UIButtonConfiguration *c=UIButtonConfiguration.filledButtonConfiguration;c.title=@"Tạo mã QR";c.baseBackgroundColor=QCGreen();make.configuration=c;
    [make.heightAnchor constraintGreaterThanOrEqualToConstant:48].active=YES;[make addTarget:self action:@selector(generate) forControlEvents:UIControlEventTouchUpInside];[stack addArrangedSubview:make];
    self.imageView=[UIImageView new];self.imageView.hidden=YES;self.navigationItem.rightBarButtonItem.enabled=NO;self.imageView.backgroundColor=UIColor.whiteColor;self.imageView.contentMode=UIViewContentModeScaleAspectFit;
    NSLayoutConstraint *square=[self.imageView.heightAnchor constraintEqualToAnchor:self.imageView.widthAnchor];square.priority=999;square.active=YES;[stack addArrangedSubview:self.imageView];
    [NSLayoutConstraint activateConstraints:@[
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor],[scroll.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor],
        [scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],[scroll.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.leadingAnchor constant:20],[stack.trailingAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.trailingAnchor constant:-20],
        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:20],[stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-30]]];
}
- (void)notice:(NSString *)text {
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"QR nhanh" message:text preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleCancel handler:nil]];[self presentViewController:a animated:YES completion:nil];
}
- (void)textViewDidChange:(UITextView *)textView {
    (void)textView;self.qr=nil;self.imageView.image=nil;self.imageView.hidden=YES;self.navigationItem.rightBarButtonItem.enabled=NO;
}
- (void)generate {
    [self.view endEditing:YES];NSData *data=[self.input.text dataUsingEncoding:NSUTF8StringEncoding];
    if(!data.length||data.length>1200){[self notice:@"Nhập nội dung tối đa 1.200 byte UTF-8. Tiếng Việt có thể dùng nhiều byte cho mỗi ký tự."];return;}
    size_t width=0;uint8_t *pixels=QCQRBitmap(data.bytes,data.length,&width);
    if(!pixels){[self notice:@"Chưa tạo được mã. Kiểm tra nội dung và thử lại."];return;}
    NSData *bitmap=[NSData dataWithBytesNoCopy:pixels length:width*width freeWhenDone:YES];
    CGDataProviderRef provider=CGDataProviderCreateWithCFData((__bridge CFDataRef)bitmap);
    CGColorSpaceRef gray=CGColorSpaceCreateDeviceGray();
    CGImageRef cg=CGImageCreate(width,width,8,8,width,gray,(CGBitmapInfo)kCGImageAlphaNone,provider,NULL,false,kCGRenderingIntentDefault);
    CGColorSpaceRelease(gray);CGDataProviderRelease(provider);
    if(!cg){[self notice:@"Không dựng được ảnh QR."];return;}
    self.qr=[UIImage imageWithCGImage:cg];CGImageRelease(cg);
    self.imageView.image=self.qr;self.imageView.hidden=NO;self.navigationItem.rightBarButtonItem.enabled=YES;
    [self.view layoutIfNeeded];
    [self.scroll scrollRectToVisible:[self.imageView convertRect:self.imageView.bounds toView:self.scroll] animated:YES];
}
- (void)share {
    if(!self.qr){[self notice:@"Tạo mã QR trước khi chia sẻ."];return;}
    UIActivityViewController *a=[[UIActivityViewController alloc]initWithActivityItems:@[self.qr] applicationActivities:nil];a.popoverPresentationController.barButtonItem=self.navigationItem.rightBarButtonItem;[self presentViewController:a animated:YES completion:nil];
}
@end

@interface QCPinEditor : UITableViewController <UIDocumentPickerDelegate, PHPickerViewControllerDelegate>
@property(nonatomic,copy) NSData *iconPNG;
@property(nonatomic,copy) NSData *svgSource;
@property(nonatomic,strong) NSDictionary *item;
@property(nonatomic,copy) void (^saved)(NSDictionary *);
@property(nonatomic,strong) UITextField *nameField;
@property(nonatomic,strong) UITextField *targetField;
@property(nonatomic,strong) UISegmentedControl *kind;
@end
@implementation QCPinEditor
- (instancetype)init {return [super initWithStyle:UITableViewStyleInsetGrouped];}
- (void)viewDidLoad {
    [super viewDidLoad];self.tableView.rowHeight=UITableViewAutomaticDimension;self.tableView.estimatedRowHeight=64;self.title=self.item?@"Sửa tiện ích":@"Thêm tiện ích";
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc]initWithTitle:@"Lưu" style:UIBarButtonItemStyleDone target:self action:@selector(save)];
    self.kind=[[UISegmentedControl alloc]initWithItems:@[@"Ứng dụng",@"URL",@"Phím tắt"]];self.kind.selectedSegmentIndex=1;
    NSArray *kinds=@[@"app",@"url",@"shortcut"];NSUInteger selected=[kinds indexOfObject:self.item[@"kind"]?:@"url"];
    if(selected!=NSNotFound)self.kind.selectedSegmentIndex=(NSInteger)selected;
    [self.kind addTarget:self action:@selector(kindChanged) forControlEvents:UIControlEventValueChanged];
    self.svgSource=self.item[@"iconSVG"];self.iconPNG=self.item[@"iconPNG"];self.nameField=[UITextField new];self.nameField.placeholder=@"Tên hiển thị";self.nameField.text=self.item[@"title"];
    self.targetField=[UITextField new];self.targetField.text=self.item[@"value"];self.targetField.autocorrectionType=UITextAutocorrectionTypeNo;self.targetField.autocapitalizationType=UITextAutocapitalizationTypeNone;
    self.nameField.clearButtonMode=self.targetField.clearButtonMode=UITextFieldViewModeWhileEditing;
    if(([@[@"sharewifi",@"airdrop"] containsObject:self.item[@"kind"]?:@""])){self.kind.enabled=NO;self.targetField.enabled=NO;}
    [self kindChanged];
}
- (void)kindChanged {
    self.targetField.placeholder=@[@"com.apple.mobilenotes",@"Ứng dụng:// hoặc https://…",@"Tên chính xác của phím tắt"][self.kind.selectedSegmentIndex];
    self.targetField.keyboardType=self.kind.selectedSegmentIndex==1?UIKeyboardTypeURL:UIKeyboardTypeDefault;
    [self.tableView reloadData];
}
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s {(void)t;(void)s;if(!self.kind.enabled)return 2;return self.kind.selectedSegmentIndex==1 && self.kind.enabled ? 5 : 4;}
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
    (void)t;UITableViewCell *c=[[UITableViewCell alloc]initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];c.selectionStyle=UITableViewCellSelectionStyleNone;
    if(!self.kind.enabled)p=[NSIndexPath indexPathForRow:p.row?3:1 inSection:0];
    if(p.row>=3){
        c.selectionStyle=UITableViewCellSelectionStyleDefault;c.textLabel.text=p.row==3?@"Đổi biểu tượng":@"Thử mở URL";
        c.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
        if(p.row==3){UIImageView *preview=[[UIImageView alloc]initWithFrame:CGRectMake(0,0,50,50)];preview.layer.cornerRadius=25;preview.clipsToBounds=YES;
            preview.contentMode=self.iconPNG?UIViewContentModeScaleAspectFill:UIViewContentModeCenter;preview.backgroundColor=UIColor.tertiarySystemFillColor;
            preview.image=self.iconPNG?[UIImage imageWithData:self.iconPNG]:[UIImage systemImageNamed:self.item[@"symbol"]?:@"app"];c.accessoryView=preview;[c.contentView.heightAnchor constraintGreaterThanOrEqualToConstant:58].active=YES;}
        return c;
    }
    UIView *content=p.row==0?self.kind:(p.row==1?self.nameField:self.targetField);content.translatesAutoresizingMaskIntoConstraints=NO;[c.contentView addSubview:content];
    [NSLayoutConstraint activateConstraints:@[[content.leadingAnchor constraintEqualToAnchor:c.contentView.leadingAnchor constant:16],[content.trailingAnchor constraintEqualToAnchor:c.contentView.trailingAnchor constant:-16],[content.topAnchor constraintEqualToAnchor:c.contentView.topAnchor constant:12],[content.bottomAnchor constraintEqualToAnchor:c.contentView.bottomAnchor constant:-12],[content.heightAnchor constraintGreaterThanOrEqualToConstant:32]]];return c;
}
- (NSString *)tableView:(UITableView *)t titleForFooterInSection:(NSInteger)s {
    (void)t;(void)s;
    if([self.item[@"kind"]isEqual:@"airdrop"])return @"Chạm để bật lại chế độ nhận gần nhất. Nhấn giữ để chọn chế độ AirDrop.";
    if(([@[@"sharewifi",@"airdrop"] containsObject:self.item[@"kind"]?:@""]))return @"Tiện ích tích hợp ShareWifi: có thể đổi tên, kéo sắp xếp hoặc xóa khỏi khay. Chế độ bật/tắt chọn trong ShareWifi.";
    return @"Ứng dụng: nhập Bundle ID. URL: nhập địa chỉ ứng dụng hoặc trang web. Phím tắt: nhập đúng tên phím tắt đã cài, ví dụ VietQR. QuickControl gửi yêu cầu mở; ứng dụng hoặc phím tắt nhận sẽ xử lý tiếp.";
}
- (void)chooseIcon {
    UIAlertController *sheet=[UIAlertController alertControllerWithTitle:@"Đổi biểu tượng" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Mặc định" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a){
        self.iconPNG=nil;self.svgSource=nil;[self.tableView reloadData];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Chọn ảnh" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a){
        PHPickerConfiguration *cfg=[PHPickerConfiguration new];cfg.filter=PHPickerFilter.imagesFilter;cfg.selectionLimit=1;
        PHPickerViewController *picker=[[PHPickerViewController alloc]initWithConfiguration:cfg];picker.delegate=self;
        [self presentViewController:picker animated:YES completion:nil];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Chọn SVG từ Tệp" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a){
        UIDocumentPickerViewController *picker=[[UIDocumentPickerViewController alloc]initForOpeningContentTypes:@[UTTypeSVG,UTTypeText,UTTypeXML,UTTypeData] asCopy:YES];
        picker.delegate=self;[self presentViewController:picker animated:YES completion:nil];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Dán mã SVG" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action){
        UIAlertController *input=[UIAlertController alertControllerWithTitle:@"Dán mã SVG" message:nil preferredStyle:UIAlertControllerStyleAlert];
        [input addTextFieldWithConfigurationHandler:^(UITextField *field){
            field.placeholder=@"<svg …>…</svg>";
            field.autocorrectionType=UITextAutocorrectionTypeNo;
            field.smartQuotesType=UITextSmartQuotesTypeNo;
            field.smartDashesType=UITextSmartDashesTypeNo;
            field.autocapitalizationType=UITextAutocapitalizationTypeNone;
        }];
        [input addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:nil]];
        [input addAction:[UIAlertAction actionWithTitle:@"Xem trước" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *confirm){
            NSData *xml=[input.textFields.firstObject.text dataUsingEncoding:NSUTF8StringEncoding];
            [self importSVG:xml file:nil];
        }]];
        [self presentViewController:input animated:YES completion:nil];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView=self.view;
    sheet.popoverPresentationController.sourceRect=CGRectMake(CGRectGetMidX(self.view.bounds),CGRectGetMidY(self.view.bounds),1,1);
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)previewIcon:(NSData *)data svg:(NSData *)svg error:(NSString *)error {
    if (self.navigationController.topViewController!=self) return;
    UIViewController *picker=self.presentedViewController;
    if (picker.isBeingDismissed && picker.transitionCoordinator) {
        BOOL queued=[picker.transitionCoordinator animateAlongsideTransition:nil completion:^(__unused id<UIViewControllerTransitionCoordinatorContext> context){
            dispatch_async(dispatch_get_main_queue(),^{[self previewIcon:data svg:svg error:error];});
        }];
        if (queued) return;
    }
    UIImage *image=data?[UIImage imageWithData:data]:nil;
    if (!image) { QCNotice(self,error?:@"Chưa đọc được ảnh. Sếp thử chọn ảnh khác."); return; }
    QCIconPreview *preview=[QCIconPreview new];
    preview.source=image;
    preview.apply=^(NSData *png){self.iconPNG=png;self.svgSource=svg;[self.tableView reloadData];};
    [self.navigationController pushViewController:preview animated:YES];
}
- (void)importSVG:(NSData *)xml file:(NSURL *)file {
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        NSString *message=nil;
        NSData *input=xml;
        if (file) {
            BOOL scoped=[file startAccessingSecurityScopedResource];
            NSNumber *size=nil;
            if (![file getResourceValue:&size forKey:NSURLFileSizeKey error:nil]) message=@"Không đọc được tệp SVG.";
            else if (size.longLongValue>256*1024) message=@"SVG vượt quá 256 KiB.";
            else input=[NSData dataWithContentsOfURL:file];
            if (scoped) [file stopAccessingSecurityScopedResource];
        }
        NSData *png=message?nil:QCSVGIcon(input,&message);
        dispatch_async(dispatch_get_main_queue(),^{[self previewIcon:png svg:input error:message];});
    });
}
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    [picker dismissViewControllerAnimated:YES completion:nil];
    NSItemProvider *provider=results.firstObject.itemProvider;
    if(!provider)return;
    [provider loadFileRepresentationForTypeIdentifier:@"public.image" completionHandler:^(NSURL *url,__unused NSError *error){
        NSData *data=url?QCPhotoIcon(url):nil;
        dispatch_async(dispatch_get_main_queue(),^{[self previewIcon:data svg:nil error:nil];});
    }];
}
- (void)documentPicker:(UIDocumentPickerViewController *)picker didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    (void)picker;NSURL *url=urls.firstObject;if(!url)return;
    [self importSVG:nil file:url];
}
- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:YES];
    if(path.row==3 || (!self.kind.enabled && path.row==1))[self chooseIcon];
    if(path.row==4)QCTestOpen(self,QCParsedURL(self.targetField.text));
}

- (void)save {
    NSString *title=[self.nameField.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSString *value=[self.targetField.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSString *kind=([@[@"sharewifi",@"airdrop"] containsObject:self.item[@"kind"]?:@""])?self.item[@"kind"]:@[@"app",@"url",@"shortcut"][self.kind.selectedSegmentIndex];
    BOOL valid=[kind isEqual:@"airdrop"]||[kind isEqual:@"sharewifi"]||([kind isEqual:@"app"]&&QCBundleValid(value.UTF8String))||([kind isEqual:@"url"]&&QCParsedURL(value)!=nil)||([kind isEqual:@"shortcut"]&&value.length&&value.length<=200);
    if(!title.length||title.length>60||!valid){
        UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Kiểm tra nội dung" message:@"Tên từ 1–60 ký tự. Bundle ID cần đúng định dạng; URL cần có scheme; tên phím tắt tối đa 200 ký tự." preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleCancel handler:nil]];[self presentViewController:a animated:YES completion:nil];return;
    }
    NSString *symbol=[kind isEqual:@"shortcut"]?@"bolt.fill":([kind isEqual:@"url"]?@"link":@"app");
    if([self.item[@"kind"]isEqual:kind]&&QCString(self.item[@"symbol"]).length)symbol=self.item[@"symbol"];
    NSMutableDictionary *record=[@{@"id":self.item[@"id"]?:NSUUID.UUID.UUIDString,@"title":title,@"kind":kind,@"value":value?:@"",@"symbol":symbol} mutableCopy];
    if(self.svgSource)record[@"iconSVG"]=self.svgSource;
    if(self.iconPNG)record[@"iconPNG"]=self.iconPNG;
    self.saved(record);
}
@end

@interface QCSettings : UITableViewController <UIDocumentPickerDelegate>
@property(nonatomic,strong) NSMutableDictionary *settings;
@property(nonatomic,copy) NSDictionary *baseline;
@property(nonatomic) BOOL resettingPosition;
@property(nonatomic,strong) NSMutableArray *items;
- (void)reload;
- (void)openQR;
@end
@implementation QCSettings
- (instancetype)init {return [super initWithStyle:UITableViewStyleInsetGrouped];}
- (void)viewDidLoad {
    [super viewDidLoad];self.tableView.rowHeight=UITableViewAutomaticDimension;self.tableView.estimatedRowHeight=60;self.title=@"QuickControl";self.navigationItem.rightBarButtonItem=self.editButtonItem;self.editButtonItem.title=@"Sửa";[self reload];
    static int changeToken;
    notify_register_dispatch("vn.sentechtips.quickcontrol.changed",&changeToken,dispatch_get_main_queue(),^(__unused int token){
        if(self.navigationController.topViewController==self && !self.presentedViewController)[self reload];
    });
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(reload) name:UIApplicationDidBecomeActiveNotification object:nil];
}
- (void)reload {self.settings=QCLoadTrays();self.baseline=[self.settings copy];self.items=[QCItems(self.settings)mutableCopy];[self.tableView reloadData];}
- (void)setEditing:(BOOL)value animated:(BOOL)animated {[super setEditing:value animated:animated];self.editButtonItem.title=value?@"Xong":@"Sửa";}
- (BOOL)persist {
    return [self commit:NO update:^(NSMutableDictionary *state){
        state[@"items"]=[self.items copy];
        for(NSString *k in @[@"enabled",@"right",@"position",@"square",@"displayLimit",@"toolbarMotion"])
            if(self.settings[k] && ![self.settings[k] isEqual:self.baseline[k]])state[k]=self.settings[k];
    }];
}
- (BOOL)commit:(BOOL)snapshot update:(void(^)(NSMutableDictionary *state))update {
    BOOL ok=QCChangeTrays(snapshot,^BOOL(NSMutableDictionary *state){
        if(![state[@"active"] isEqual:self.baseline[@"active"]] || ![state[@"profiles"] isEqual:self.baseline[@"profiles"]])return NO;
        update(state);return YES;
    });
    [self reload];if(!ok)[self notice:@"Không lưu được hoặc khay đã đổi. Đã tải lại cấu hình."];return ok;
}
- (void)notice:(NSString *)text {
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"QuickControl" message:text preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleCancel handler:nil]];[self presentViewController:a animated:YES completion:nil];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)t {(void)t;return 4;}
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s {(void)t;return s==0?3:(s==1?3:(s==2?(NSInteger)self.items.count+1:9));}
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s {(void)t;return @[@"Khay tiện ích",@"Tay nắm cạnh màn hình",@"Tiện ích trong khay",@"Công cụ"][s];}
- (NSString *)tableView:(UITableView *)t titleForFooterInSection:(NSInteger)s {
    (void)t;if(s==1)return @"Chạm tay nắm hoặc kéo vào trong để mở. Kéo lên/xuống để đổi vị trí. Chạm vùng ngoài để đóng. Khay ẩn khi khóa máy.";
    if(s==2 && [self.settings[@"active"] isEqual:QCDelivery])return @"Gợi ý: Sendeli → Google Maps → Máy ảnh → VietQR. Thêm ứng dụng đã cài hoặc nhân bản từ khay Cá nhân.";
    if(s==2)return @"Lưu tối đa 50 tiện ích. Chạm để sửa; bấm Sửa để xóa hoặc kéo đổi thứ tự. ShareWifi cần bản 0.2.x đang nạp.";
    if(s==3)return @"QuickControl 0.2.0 beta 7 · © Sentechtipsvn\niPhone 7 Plus · iOS 15.8.8 · Dopamine rootless. Bản beta cần thử trên máy thật.";
    return nil;
}
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
    (void)t;UITableViewCell *c=[[UITableViewCell alloc]initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];c.textLabel.numberOfLines=0;c.detailTextLabel.numberOfLines=0;c.imageView.tintColor=QCGreen();
    if(p.section==0 && p.row==1){c.textLabel.text=@"Số tiện ích hiển thị";c.detailTextLabel.text=[NSString stringWithFormat:@"%lu",(unsigned long)QCDisplayLimit(self.settings)];c.accessoryType=UITableViewCellAccessoryDisclosureIndicator;}
    if(p.section==0 && p.row==2){c.textLabel.text=@"Khay đang dùng";c.detailTextLabel.text=QCTrayTitle(self.settings[@"active"]);}
    if(p.section==0 && p.row==0){c.textLabel.text=@"Mở khay QuickControl";c.imageView.image=[UIImage systemImageNamed:@"square.grid.2x2.fill"];}
    if(p.section==1) {
        c.textLabel.text=@[@"Bật QuickControl",@"Vị trí tay nắm",@"Đặt lại vị trí giữa cạnh"][p.row];
        if(p.row==0){UISwitch *s=[UISwitch new];s.on=QCEnabled(self.settings);s.onTintColor=QCGreen();[s addTarget:self action:@selector(enable:) forControlEvents:UIControlEventValueChanged];c.accessoryView=s;}
        if(p.row==1){c.detailTextLabel.text=QCRight(self.settings)?@"Cạnh phải":@"Cạnh trái";c.accessoryType=UITableViewCellAccessoryDisclosureIndicator;}
    }
    if(p.section==2) {
        if((NSUInteger)p.row==self.items.count){c.textLabel.text=@"Thêm tiện ích";c.imageView.image=[UIImage systemImageNamed:@"plus.circle.fill"];}
        else {NSDictionary *i=self.items[(NSUInteger)p.row];c.textLabel.text=i[@"title"];c.detailTextLabel.text=[i[@"kind"]isEqual:@"sharewifi"]?@"Bật/tắt theo chế độ đã chọn trong ShareWifi":i[@"value"];UIImage *icon=QCItemIcon(i);c.imageView.image=i[@"iconPNG"]?QCThumbnail(icon,50,YES,YES,UIScreen.mainScreen.scale):icon;}
    }
    if(p.section==3){c.textLabel.text=@[@"Tạo QR offline",@"Chẩn đoán",@"Khôi phục tiện ích mặc định",@"Kiểu biểu tượng",@"Xuất cấu hình",@"Nhập cấu hình",@"Hoàn tác lần thay khay",@"Thêm tiện ích mặc định",@"Hiệu ứng thanh công cụ"][p.row];c.imageView.image=[UIImage systemImageNamed:@[@"qrcode",@"stethoscope",@"arrow.counterclockwise",@"square.dashed",@"square.and.arrow.up",@"square.and.arrow.down",@"arrow.uturn.backward",@"plus.circle",@"waveform.path"][p.row]];if(p.row==8)c.detailTextLabel.text=[self motionNames][QCMotionPreference(self.settings)];if(p.row==3)c.detailTextLabel.text=[self.settings[@"square"]boolValue]?@"Vuông bo góc":@"Tròn";}
    return c;
}
- (void)enable:(UISwitch *)sender {self.settings[@"enabled"]=@(sender.on);[self persist];}
- (void)exportTray {
    NSURL *url=[[NSURL fileURLWithPath:NSTemporaryDirectory()] URLByAppendingPathComponent:@"QuickControl.qctray"];
    NSDictionary *state=QCLoadTrays();if(!state){[self notice:@"Không đọc được cấu hình."];return;}
    NSData *data=[NSPropertyListSerialization dataWithPropertyList:QCBackupContent(state) format:NSPropertyListBinaryFormat_v1_0 options:0 error:nil];
    if(!data){[self notice:@"Không tạo được bản sao lưu."];return;}
    NSDictionary *backup=@{@"format":@"QuickControl-2",@"payload":data,@"sha256":QCDigest(data)};
    NSData *archive=[NSPropertyListSerialization dataWithPropertyList:backup format:NSPropertyListBinaryFormat_v1_0 options:0 error:nil];
    if(![archive writeToURL:url atomically:YES]){[self notice:@"Không xuất được khay."];return;}
    UIDocumentPickerViewController *d=[[UIDocumentPickerViewController alloc]initForExportingURLs:@[url] asCopy:YES];[self presentViewController:d animated:YES completion:nil];
}
- (void)documentPicker:(UIDocumentPickerViewController *)picker didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    (void)picker;NSURL *url=urls.firstObject;NSNumber *size=nil;
    if(![url getResourceValue:&size forKey:NSURLFileSizeKey error:nil] || size.longLongValue>48*1024*1024){[self notice:@"Tệp không đọc được hoặc quá lớn."];return;}
    NSDictionary *backup=QCDecodeBackup([NSDictionary dictionaryWithContentsOfURL:url]);
    if(!backup){[self notice:@"Tệp sai định dạng, ảnh không hợp lệ hoặc dữ liệu hỏng."];return;}
    [self previewRestore:backup undo:NO];
}
- (void)previewRestore:(NSDictionary *)backup undo:(BOOL)undo {
    NSMutableArray *lines=[NSMutableArray array];
    if(backup[@"created"])[lines addObject:[NSDateFormatter localizedStringFromDate:backup[@"created"] dateStyle:NSDateFormatterMediumStyle timeStyle:NSDateFormatterShortStyle]];
    for(NSString *key in @[QCPersonal,QCDelivery]){
        NSArray *items=backup[@"profiles"][key][@"items"];if(!items)continue;
        [lines addObject:[NSString stringWithFormat:@"%@ · %lu tiện ích",QCTrayTitle(key),(unsigned long)items.count]];
        for(NSDictionary *item in items){
            if([item[@"kind"] isEqual:@"app"] && QCAppAvailability(item[@"value"])==0)
                [lines addObject:[@"Chưa cài: " stringByAppendingString:item[@"title"]]];
            if([item[@"kind"] isEqual:@"shortcut"])
                [lines addObject:[@"Kiểm tra phím tắt: " stringByAppendingString:item[@"value"]]];
        }
    }
    if(backup[@"legacy"])[lines addObject:@"Bản beta 3 phục hồi vào Cá nhân. Khay Giao hàng được giữ lại."];
    UIAlertController *a=[UIAlertController alertControllerWithTitle:undo?@"Hoàn tác lần thay khay?":@"Khôi phục cấu hình?" message:[lines componentsJoinedByString:@"\n"] preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"Khôi phục" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *action){
        [self commit:YES update:^(NSMutableDictionary *s){
            for(NSString *key in backup[@"profiles"])QCSetTray(s,key,backup[@"profiles"][key]);
            for(NSString *key in @[@"square",@"enabled",@"right",@"position"])if(backup[key])s[key]=backup[key];
            if(!backup[@"legacy"])s[@"toolbarMotion"]=@(QCMotionPreference(backup));
            QCSelectTray(s,backup[@"active"]);
        }];
    }]];
    [self presentViewController:a animated:YES completion:nil];
}
- (NSArray<NSString *> *)motionNames { return @[@"Tĩnh",@"Động một nhịp",@"Lặp khi mở khay"]; }
- (void)chooseToolbarMotion {
    UIAlertController *options=[UIAlertController alertControllerWithTitle:@"Hiệu ứng thanh công cụ" message:@"Giảm chuyển động của iOS ưu tiên hiển thị tĩnh." preferredStyle:UIAlertControllerStyleAlert];
    NSArray *labels=[self motionNames];
    for(NSUInteger index=0;index<labels.count;index++){
        [options addAction:[UIAlertAction actionWithTitle:labels[index] style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a){
            self.settings[@"toolbarMotion"]=@(index);[self persist];
        }]];
    }
    [options addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:options animated:YES completion:nil];
}
- (void)addDefault {
    if(self.items.count>=50){[self notice:@"Khay đã đủ 50 tiện ích."];return;}
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Thêm tiện ích mặc định" message:nil preferredStyle:UIAlertControllerStyleAlert];
    for(NSDictionary *item in QCDefaults()){
        UIAlertAction *option=[UIAlertAction actionWithTitle:item[@"title"] style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action){[self.items addObject:item];[self persist];}];
        option.enabled=![[self.items valueForKey:@"id"] containsObject:item[@"id"]];
        [a addAction:option];
    }
    [a addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)openQR {[self.navigationController pushViewController:[QCQR new] animated:YES];}
- (void)editPin:(NSInteger)index {
    if(index<0&&self.items.count>=50){[self notice:@"Khay đã đủ 50 nút. Xóa bớt một nút để thêm."];return;}
    QCPinEditor *e=[QCPinEditor new];e.item=index<0?nil:self.items[(NSUInteger)index];
    NSString *profile=self.settings[@"active"];NSDictionary *original=e.item;NSString *uid=original[@"id"];
    __weak QCSettings *weakSelf=self;e.saved=^(NSDictionary *item){QCSettings *s=weakSelf;if(!s)return;
        if(![profile isEqual:s.settings[@"active"]] || (uid && ![original isEqual:[s.items filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"id == %@",uid]].firstObject])){[s notice:@"Khay đã đổi. Mở lại tiện ích cần sửa."];return;}
        if(index<0){if(s.items.count>=50)return;[s.items addObject:item];}
        else{NSUInteger current=[[s.items valueForKey:@"id"] indexOfObject:uid];if(current==NSNotFound)return;s.items[current]=item;}
        if([s persist])[s.navigationController popViewControllerAnimated:YES];
    };[self.navigationController pushViewController:e animated:YES];
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)p {
    [t deselectRowAtIndexPath:p animated:YES];
    if(p.section==0 && p.row==1){
        UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Số tiện ích hiển thị" message:@"Nhập từ 4 đến 50. Các mục ngoài giới hạn vẫn được lưu." preferredStyle:UIAlertControllerStyleAlert];
        [a addTextFieldWithConfigurationHandler:^(UITextField *f){f.keyboardType=UIKeyboardTypeNumberPad;f.text=[@(QCDisplayLimit(self.settings)) stringValue];}];
        [a addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:nil]];
        [a addAction:[UIAlertAction actionWithTitle:@"Lưu" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action){
            NSString *v=a.textFields.firstObject.text;
            NSInteger n=v.integerValue;
            if([v rangeOfCharacterFromSet:NSCharacterSet.decimalDigitCharacterSet.invertedSet].location!=NSNotFound || n<4 || n>50){[self notice:@"Chỉ nhận số nguyên từ 4 đến 50."];return;}
            self.settings[@"displayLimit"]=@(n);[self persist];
        }]];[self presentViewController:a animated:YES completion:nil];return;
    }
    if(p.section==0 && p.row==2){[self commit:NO update:^(NSMutableDictionary *s){QCSelectTray(s,QCOtherTray(s[@"active"]));}];return;}
    if(p.section==0) {
        if(!QCEnabled(self.settings)){[self notice:@"Bật QuickControl trước khi mở khay."];return;}
        NSDictionary *status=QCRead(@"status.plist");
        if(![status[@"version"]isEqual:QC_VERSION]){[self notice:@"Cài .deb, respring rồi chờ khoảng 5 giây để nạp khay vào SpringBoard."];return;}
        QCNotify(QC_TOGGLE);return;
    }
    if(p.section==1&&p.row==1){self.settings[@"right"]=@(!QCRight(self.settings));[self persist];}
    if(p.section==1&&p.row==2){self.resettingPosition=YES;self.settings[@"position"]=@0.5;[self persist];self.resettingPosition=NO;}
    if(p.section==2)[self editPin:(NSUInteger)p.row==self.items.count?-1:p.row];
    if(p.section==3 && p.row==3){self.settings[@"square"]=@(![self.settings[@"square"] boolValue]);[self persist];}
    if(p.section==3 && p.row==4)[self exportTray];
    if(p.section==3 && p.row==5){UIDocumentPickerViewController *d=[[UIDocumentPickerViewController alloc]initForOpeningContentTypes:@[UTTypeData] asCopy:YES];d.delegate=self;[self presentViewController:d animated:YES completion:nil];}
    if(p.section==3 && p.row==6){NSDictionary *old=QCRead(@"undo.plist");if(old[@"profiles"])[self previewRestore:old undo:YES];else [self notice:@"Chưa có lần nhập hoặc đặt lại khay để hoàn tác."];}
    if(p.section==3 && p.row==7)[self addDefault];
    if(p.section==3 && p.row==8)[self chooseToolbarMotion];
    if(p.section==3&&p.row==0)[self openQR];
    if(p.section==3&&p.row==1) {
        NSDictionary *status=QCRead(@"status.plist");NSData *data=[NSJSONSerialization dataWithJSONObject:status options:NSJSONWritingPrettyPrinted error:NULL];
        [self notice:[[NSString alloc]initWithData:data encoding:NSUTF8StringEncoding]?:@"Chưa nhận trạng thái SpringBoard."];
    }
    if(p.section==3&&p.row==2) {
        UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Khôi phục tiện ích?" message:@"Thay danh sách hiện tại bằng 8 nút mặc định. Không thay đổi ứng dụng hoặc phím tắt đã cài." preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:nil]];
        [a addAction:[UIAlertAction actionWithTitle:@"Khôi phục" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *action){[self commit:YES update:^(NSMutableDictionary *state){state[@"items"]=QCDefaults();}];}]];[self presentViewController:a animated:YES completion:nil];
    }
}
- (BOOL)tableView:(UITableView *)t canEditRowAtIndexPath:(NSIndexPath *)p {(void)t;return p.section==2&&(NSUInteger)p.row<self.items.count;}
- (BOOL)tableView:(UITableView *)t canMoveRowAtIndexPath:(NSIndexPath *)p {return [self tableView:t canEditRowAtIndexPath:p];}
- (NSIndexPath *)tableView:(UITableView *)t targetIndexPathForMoveFromRowAtIndexPath:(NSIndexPath *)source toProposedIndexPath:(NSIndexPath *)destination {
    (void)t;(void)source;NSInteger row=destination.section<2?0:(destination.section>2?(NSInteger)self.items.count-1:destination.row);return [NSIndexPath indexPathForRow:MIN(MAX(row,0),(NSInteger)self.items.count-1) inSection:2];
}
- (void)tableView:(UITableView *)t moveRowAtIndexPath:(NSIndexPath *)from toIndexPath:(NSIndexPath *)to {
    (void)t;id item=self.items[(NSUInteger)from.row];[self.items removeObjectAtIndex:(NSUInteger)from.row];[self.items insertObject:item atIndex:(NSUInteger)to.row];[self persist];
}
- (void)tableView:(UITableView *)t commitEditingStyle:(UITableViewCellEditingStyle)style forRowAtIndexPath:(NSIndexPath *)p {
    (void)t;if(style==UITableViewCellEditingStyleDelete&&(NSUInteger)p.row<self.items.count){[self.items removeObjectAtIndex:(NSUInteger)p.row];[self persist];}
}
@end

@interface QCDelegate : UIResponder <UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@property(nonatomic,strong) QCSettings *settings;
@end
@implementation QCDelegate
- (void)consumeOpenRequest {
    UIApplication *app=UIApplication.sharedApplication;
    if(app.applicationState!=UIApplicationStateActive)return;
    NSDictionary *r=QCRead(@"open.plist");
    NSString *identifier=QCString(r[@"id"]);if(!identifier.length)return;
    if(![NSFileManager.defaultManager removeItemAtPath:[QC_DIRECTORY stringByAppendingPathComponent:@"open.plist"] error:nil])return;
    if(!QCRecent(NSDate.date.timeIntervalSince1970,[r[@"created"] doubleValue],6))return;
    void (^answer)(BOOL)=^(BOOL ok){
        if(QCWrite(@{@"id":identifier,@"ok":@(ok)},@"open-result.plist"))QCNotify(CFSTR("vn.sentechtips.quickcontrol.open-result"));
    };
    NSURL *url=QCParsedURL(QCString(r[@"url"]));if(!url){answer(NO);return;}
    if([url.scheme.lowercaseString isEqual:@"quickcontrol"]){
        answer([self application:app openURL:url options:@{}]);return;
    }
    [app openURL:url options:@{} completionHandler:answer];
}
- (void)applicationDidBecomeActive:(UIApplication *)app {
    (void)app;[self consumeOpenRequest];
}
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)options {
    (void)app;(void)options;
    static int token;
    notify_register_dispatch("vn.sentechtips.quickcontrol.open",&token,dispatch_get_main_queue(),^(__unused int value){[self consumeOpenRequest];});
    self.window=[[UIWindow alloc]initWithFrame:UIScreen.mainScreen.bounds];self.settings=[QCSettings new];
    self.window.rootViewController=[[UINavigationController alloc]initWithRootViewController:self.settings];self.window.tintColor=QCGreen();[self.window makeKeyAndVisible];return YES;
}
- (BOOL)application:(UIApplication *)app openURL:(NSURL *)url options:(NSDictionary *)options {
    (void)app;(void)options;if(![url.scheme.lowercaseString isEqual:@"quickcontrol"])return NO;
    if([url.host isEqual:@"settings"]){[self.settings.navigationController popToRootViewControllerAnimated:NO];return YES;}
    if([@[@"edit",@"icon",@"move"] containsObject:url.host?:@""]){
        NSArray *query=[NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO].queryItems;
        NSString *uid=nil,*profile=nil;for(NSURLQueryItem *q in query){if([q.name isEqual:@"id"])uid=q.value;if([q.name isEqual:@"tray"])profile=q.value;}
        [self.settings reload];if(![self.settings.settings[@"active"] isEqual:profile] || !uid)return NO;
        NSUInteger i=[[self.settings.items valueForKey:@"id"] indexOfObject:uid];if(i==NSNotFound)return NO;
        [self.settings.navigationController popToRootViewControllerAnimated:NO];
        if([url.host isEqual:@"move"]){[self.settings setEditing:YES animated:NO];[self.settings.tableView scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:i inSection:2] atScrollPosition:UITableViewScrollPositionMiddle animated:NO];return YES;}
        [self.settings editPin:i];
        QCPinEditor *editor=(QCPinEditor *)self.settings.navigationController.topViewController;
        if([url.host isEqual:@"icon"]){void (^show)(void)=^{if(self.settings.navigationController.topViewController==editor)[editor chooseIcon];};if(![editor.transitionCoordinator animateAlongsideTransition:nil completion:^(__unused id<UIViewControllerTransitionCoordinatorContext> ctx){show();}])show();}
        return YES;
    }
    if([url.host isEqual:@"qr"]){[self.settings.navigationController popToRootViewControllerAnimated:NO];[self.settings openQR];return YES;}
    return NO;
}
@end
int main(int argc,char *argv[]) {@autoreleasepool{return UIApplicationMain(argc,argv,nil,NSStringFromClass(QCDelegate.class));}}
