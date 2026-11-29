#pragma once
#import "QCCommon.h"
#import <sys/file.h>
#import <fcntl.h>
#import <unistd.h>

static NSString *const QCPersonal=@"personal", *const QCDelivery=@"delivery";
static inline NSString *QCTrayTitle(NSString *key){return [key isEqual:QCDelivery]?@"Giao hàng":@"Cá nhân";}
static inline NSString *QCOtherTray(NSString *key){return [key isEqual:QCDelivery]?QCPersonal:QCDelivery;}
static inline void QCSelectTray(NSMutableDictionary *s,NSString *key){
    s[@"active"]=key;
    NSDictionary *tray=s[@"profiles"][key];
    s[@"items"]=tray[@"items"];s[@"displayLimit"]=tray[@"displayLimit"];
}
static inline NSMutableDictionary *QCLoadTrays(void){
    NSMutableDictionary *s=[QCRead(@"settings.plist") mutableCopy];
    if(!s[@"schemaVersion"]){
        if(s[@"items"] && (![s[@"items"] isKindOfClass:NSArray.class] || ![QCItems(s) isEqual:s[@"items"]]))return nil;
        s[@"profiles"]=@{QCPersonal:@{@"items":QCItems(s),@"displayLimit":@(QCDisplayLimit(s))},
                         QCDelivery:@{@"items":@[],@"displayLimit":@8}};
        QCSelectTray(s,QCPersonal);
    }else if([s[@"schemaVersion"] isEqual:@2] && [s[@"profiles"] isKindOfClass:NSDictionary.class] &&
             [@[QCPersonal,QCDelivery] containsObject:s[@"active"]?:@""]){
        for(NSString *key in @[QCPersonal,QCDelivery]){
            id tray=s[@"profiles"][key];
            if(![tray isKindOfClass:NSDictionary.class] || ![tray[@"items"] isKindOfClass:NSArray.class] || ![tray[@"displayLimit"] isKindOfClass:NSNumber.class])return nil;
        }
        QCSelectTray(s,s[@"active"]);
    }else{return nil;}
    return s;
}
static inline void QCSetTray(NSMutableDictionary *s,NSString *key,NSDictionary *tray){
    NSMutableDictionary *all=[s[@"profiles"] mutableCopy];all[key]=tray;s[@"profiles"]=all;
}
// Shared lock covers both the read and the atomic replacement in either process.
static inline BOOL QCChangeTrays(BOOL snapshot,BOOL (^change)(NSMutableDictionary *s)){
    [NSFileManager.defaultManager createDirectoryAtPath:QC_DIRECTORY withIntermediateDirectories:YES attributes:nil error:nil];
    int fd=open([QC_DIRECTORY stringByAppendingPathComponent:@"trays.lock"].fileSystemRepresentation,O_CREAT|O_RDWR,0600);
    if(fd<0)return NO;
    BOOL ok=NO;
    if(flock(fd,LOCK_EX)==0){
        NSMutableDictionary *s=QCLoadTrays();
        NSMutableDictionary *old=[s mutableCopy];
        if(old){old[@"square"]=@([s[@"square"]boolValue]);old[@"enabled"]=@(QCEnabled(s));old[@"right"]=@(QCRight(s));old[@"position"]=@(QCStoredPosition(s));}
        NSString *path=[QC_DIRECTORY stringByAppendingPathComponent:@"settings.plist"];
        BOOL readable=![NSFileManager.defaultManager fileExistsAtPath:path] || [NSDictionary dictionaryWithContentsOfFile:path]!=nil;
        if(s && readable && change(s)){
            BOOL migrated=old[@"schemaVersion"] || ![NSFileManager.defaultManager fileExistsAtPath:path] || QCWrite([NSDictionary dictionaryWithContentsOfFile:path],@"before-migration.plist");
            if(migrated && (!snapshot || QCWrite(old,@"undo.plist"))){
                QCSetTray(s,s[@"active"],@{@"items":s[@"items"],@"displayLimit":@(QCDisplayLimit(s))});
                s[@"schemaVersion"]=@2;
                [s removeObjectForKey:@"items"];[s removeObjectForKey:@"displayLimit"];
                ok=QCWrite(s,@"settings.plist");
            }
        }
        flock(fd,LOCK_UN);
    }
    close(fd);if(ok)QCNotify(QC_CHANGED);return ok;
}
