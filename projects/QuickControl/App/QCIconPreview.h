#import <UIKit/UIKit.h>

// A fixed logical size prevents the table cell from inheriting the PNG's pixel dimensions.
static UIImage *QCThumbnail(UIImage *image, CGFloat side, BOOL fill, BOOL round, CGFloat scale) {
    if (!image || image.size.width<=0 || image.size.height<=0) return nil;
    UIGraphicsImageRendererFormat *format=[UIGraphicsImageRendererFormat defaultFormat];
    format.scale=scale;
    UIGraphicsImageRenderer *renderer=[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(side,side) format:format];
    return [renderer imageWithActions:^(__unused UIGraphicsImageRendererContext *ctx) {
        if (round) [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(0,0,side,side)] addClip];
        CGFloat x=side/image.size.width, y=side/image.size.height;
        CGFloat factor=fill?MAX(x,y):MIN(x,y);
        CGSize size=CGSizeMake(image.size.width*factor,image.size.height*factor);
        [image drawInRect:CGRectMake((side-size.width)/2,(side-size.height)/2,size.width,size.height)];
    }];
}

@interface QCIconPreview : UIViewController
@property(nonatomic,strong) UIImage *source;
@property(nonatomic,strong) UIImageView *thumbnail;
@property(nonatomic,strong) UISegmentedControl *mode;
@property(nonatomic,copy) void (^apply)(NSData *);
@end
@implementation QCIconPreview
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title=@"Xem trước";
    self.view.backgroundColor=UIColor.systemGroupedBackgroundColor;
    self.thumbnail=[UIImageView new];
    self.thumbnail.backgroundColor=UIColor.tertiarySystemFillColor;
    self.thumbnail.layer.cornerRadius=25;
    self.thumbnail.clipsToBounds=YES;
    self.mode=[[UISegmentedControl alloc] initWithItems:@[@"Vừa khung",@"Lấp đầy"]];
    self.mode.selectedSegmentIndex=0;
    [self.mode addTarget:self action:@selector(updatePreview) forControlEvents:UIControlEventValueChanged];
    UIStackView *stack=[[UIStackView alloc] initWithArrangedSubviews:@[self.thumbnail,self.mode]];
    stack.axis=UILayoutConstraintAxisVertical;
    stack.spacing=20;
    stack.alignment=UIStackViewAlignmentCenter;
    stack.translatesAutoresizingMaskIntoConstraints=NO;
    [self.view addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:32],
        [stack.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.thumbnail.widthAnchor constraintEqualToConstant:50],
        [self.thumbnail.heightAnchor constraintEqualToConstant:50]]];
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithTitle:@"Dùng biểu tượng" style:UIBarButtonItemStyleDone target:self action:@selector(useIcon)];
    [self updatePreview];
}
- (void)updatePreview {
    self.thumbnail.image=QCThumbnail(self.source,144,self.mode.selectedSegmentIndex==1,NO,1);
}
- (void)useIcon {
    self.apply(UIImagePNGRepresentation(self.thumbnail.image));
    [self.navigationController popViewControllerAnimated:YES];
}
@end
