#pragma once
#import <Foundation/Foundation.h>
@protocol QCAirDropMode <NSObject>
- (long long)discoverableMode;
- (void)setDiscoverableMode:(long long)value;
@end

static inline long long QCReadAirMode(id<QCAirDropMode> controller){
    if(![controller respondsToSelector:@selector(discoverableMode)] ||
       ![controller respondsToSelector:@selector(setDiscoverableMode:)])return -1;
    long long mode=[controller discoverableMode];
    return mode>=0 && mode<=2?mode:-1;
}
