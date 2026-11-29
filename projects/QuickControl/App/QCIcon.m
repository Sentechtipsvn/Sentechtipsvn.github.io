#import <UIKit/UIKit.h>
#import <ImageIO/ImageIO.h>
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wsign-compare"
#define NANOSVG_IMPLEMENTATION
#include "../Vendor/nanosvg/nanosvg.h"
#define NANOSVGRAST_IMPLEMENTATION
#include "../Vendor/nanosvg/nanosvgrast.h"
#pragma clang diagnostic pop

// NanoSVG parses static shapes locally; documents never enter a web view.
static UIImage *QCVector(NSData *data) {
    if (!data.length || data.length > 256*1024) return nil;
    NSMutableData *xml = [data mutableCopy];
    const char end = 0;
    [xml appendBytes:&end length:1];
    NSVGimage *svg = nsvgParse(xml.mutableBytes,"px",96);
    if (!svg) return nil;
    UIImage *image = nil;
    if (svg->shapes && isfinite(svg->width) && isfinite(svg->height) &&
        svg->width > 0 && svg->height > 0) {
        const int size = 144;
        float scale = size / fmaxf(svg->width, svg->height);
        int width = MAX(1, lround(size * (svg->width / fmaxf(svg->width,svg->height))));
        int height = MAX(1, lround(size * (svg->height / fmaxf(svg->width,svg->height))));
        NSMutableData *pixels = [NSMutableData dataWithLength:width*height*4];
        NSVGrasterizer *raster = nsvgCreateRasterizer();
        if (raster && isfinite(scale)) {
            nsvgRasterize(raster,svg,0,0,scale,pixels.mutableBytes,width,height,width*4);
            CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
            CGDataProviderRef provider = CGDataProviderCreateWithCFData((__bridge CFDataRef)pixels);
            CGImageRef cg = CGImageCreate(width,height,8,32,width*4,cs,(CGBitmapInfo)kCGImageAlphaLast,provider,NULL,false,kCGRenderingIntentDefault);
            if (cg) {
                const unsigned char *rgba = pixels.bytes;
                for (NSUInteger i=3; i<pixels.length; i+=4) {
                    if (rgba[i]) { image=[UIImage imageWithCGImage:cg]; break; }
                }
                CGImageRelease(cg);
            }
            CGDataProviderRelease(provider);
            CGColorSpaceRelease(cs);
        }
        if (raster) nsvgDeleteRasterizer(raster);
    }
    nsvgDelete(svg);
    return image;
}
@interface QCSVGRoot : NSObject <NSXMLParserDelegate>
@property(nonatomic) BOOL seenRoot;
@property(nonatomic) BOOL validRoot;
@end
@implementation QCSVGRoot
- (void)parser:(NSXMLParser *)parser didStartElement:(NSString *)name namespaceURI:(NSString *)uri qualifiedName:(NSString *)qualified attributes:(NSDictionary *)attributes {
    (void)qualified; (void)attributes;
    if (self.seenRoot) return;
    self.seenRoot=YES;
    self.validRoot=[name isEqual:@"svg"] && (!uri.length || [uri isEqual:@"http://www.w3.org/2000/svg"]);
    if (!self.validRoot) [parser abortParsing];
}
@end

NSData *QCSVGIcon(NSData *data, NSString **message) {
    if (!data.length) { *message=@"Chưa đọc được nội dung SVG."; return nil; }
    if (data.length>256*1024) { *message=@"SVG vượt quá 256 KiB."; return nil; }
    QCSVGRoot *root=[QCSVGRoot new];
    NSXMLParser *parser=[[NSXMLParser alloc] initWithData:data];
    parser.shouldProcessNamespaces=YES;
    parser.shouldResolveExternalEntities=NO;
    parser.delegate=root;
    if (![parser parse] || !root.validRoot) {
        *message=@"SVG sai định dạng. Kiểm tra mã XML và thẻ gốc <svg>."; return nil;
    }
    UIImage *image=QCVector(data);
    if (!image) { *message=@"SVG trống hoặc dùng hình dạng chưa được hỗ trợ."; return nil; }
    return UIImagePNGRepresentation(image);
}
NSData *QCPhotoIcon(NSURL *url) {
    NSNumber *size=nil;
    if (![url getResourceValue:&size forKey:NSURLFileSizeKey error:nil] || size.longLongValue>32*1024*1024) return nil;
    UIImage *image=nil;
    {
        CGImageSourceRef source = CGImageSourceCreateWithURL((__bridge CFURLRef)url,NULL);
        if (source) {
            NSDictionary *options = @{(id)kCGImageSourceCreateThumbnailFromImageAlways:@YES,
                                      (id)kCGImageSourceCreateThumbnailWithTransform:@YES,
                                      (id)kCGImageSourceThumbnailMaxPixelSize:@144};
            CGImageRef cg = CGImageSourceCreateThumbnailAtIndex(source,0,(__bridge CFDictionaryRef)options);
            if (cg) { image = [UIImage imageWithCGImage:cg]; CGImageRelease(cg); }
            CFRelease(source);
        }
    }
    return image ? UIImagePNGRepresentation(image) : nil;
}
