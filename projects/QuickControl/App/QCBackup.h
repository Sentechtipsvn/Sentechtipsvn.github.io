#import <CommonCrypto/CommonDigest.h>
#import <ImageIO/ImageIO.h>
static NSData *QCDigest(NSData *data){
    unsigned char hash[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(data.bytes,(CC_LONG)data.length,hash);
    return [NSData dataWithBytes:hash length:sizeof(hash)];
}
static BOOL QCValidTray(id tray){
    if(![tray isKindOfClass:NSDictionary.class] || ![tray[@"items"] isKindOfClass:NSArray.class] || [tray[@"items"] count]>50 || ![tray[@"displayLimit"] isKindOfClass:NSNumber.class] || [tray[@"displayLimit"] integerValue]!=(NSInteger)QCDisplayLimit(tray))return NO;
    NSArray *items=tray[@"items"];
    if(![QCItems(tray) isEqual:items])return NO;
    NSMutableSet *ids=[NSMutableSet set];
    for(NSDictionary *item in items){
        NSString *uid=item[@"id"];if(!uid.length || uid.length>200 || [ids containsObject:uid])return NO;
        [ids addObject:uid];
        NSData *png=item[@"iconPNG"];
        if(png){
            CGImageSourceRef image=CGImageSourceCreateWithData((__bridge CFDataRef)png,NULL);
            if(!image)return NO;
            NSDictionary *props=CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(image,0,NULL));
            NSInteger w=[props[(id)kCGImagePropertyPixelWidth] integerValue],h=[props[(id)kCGImagePropertyPixelHeight] integerValue];
            BOOL valid=[(__bridge NSString *)CGImageSourceGetType(image) isEqual:@"public.png"] && w>0 && h>0 && w<=144 && h<=144;
            CFRelease(image);if(!valid)return NO;
        }
    }
    return YES;
}
static NSDictionary *QCBackupContent(NSDictionary *s){
    return @{@"schemaVersion":@2,@"created":NSDate.date,@"profiles":s[@"profiles"],@"active":s[@"active"],
             @"toolbarMotion":@(QCMotionPreference(s)),@"square":@([s[@"square"] boolValue]),@"right":@(QCRight(s)),@"position":@(QCStoredPosition(s)),@"enabled":@(QCEnabled(s))};
}
static NSDictionary *QCDecodeBackup(NSDictionary *file){
    if([file[@"format"] isEqual:@"QuickControl-1"] && QCValidTray(file) && [file[@"square"] isKindOfClass:NSNumber.class])
        return @{@"legacy":@YES,@"profiles":@{QCPersonal:@{@"items":file[@"items"],@"displayLimit":file[@"displayLimit"]}},@"active":QCPersonal,@"square":file[@"square"]};
    NSData *data=file[@"payload"];
    if(![file[@"format"] isEqual:@"QuickControl-2"] || ![data isKindOfClass:NSData.class] || ![QCDigest(data) isEqual:file[@"sha256"]])return nil;
    NSDictionary *s=[NSPropertyListSerialization propertyListWithData:data options:0 format:nil error:nil];
    if(![s isKindOfClass:NSDictionary.class] || ![s[@"schemaVersion"] isEqual:@2] || ![s[@"created"] isKindOfClass:NSDate.class] || ![s[@"profiles"] isKindOfClass:NSDictionary.class] || [s[@"profiles"] count]!=2 || ![@[QCPersonal,QCDelivery] containsObject:s[@"active"]?:@""])return nil;
    for(NSString *key in @[@"square",@"enabled",@"right",@"position"])if(![s[key] isKindOfClass:NSNumber.class])return nil;
    return QCValidTray(s[@"profiles"][QCPersonal]) && QCValidTray(s[@"profiles"][QCDelivery])?s:nil;
}
@protocol QCAppProbe <NSObject>
+ (id<QCAppProbe>)applicationProxyForIdentifier:(NSString *)bundle;
- (BOOL)isInstalled;
@end
static NSInteger QCAppAvailability(NSString *bundle){
    Class<QCAppProbe> cls=NSClassFromString(@"LSApplicationProxy");
    if(![cls respondsToSelector:@selector(applicationProxyForIdentifier:)])return -1;
    id<QCAppProbe> app=[cls applicationProxyForIdentifier:bundle];
    return [app respondsToSelector:@selector(isInstalled)]?(app.isInstalled?1:0):-1;
}
