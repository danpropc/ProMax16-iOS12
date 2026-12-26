#import <Foundation/Foundation.h>

#define PM16_PREFS_DOMAIN CFSTR("com.danpropc.promax16")
#define PM16_PREFS_PATH @"/var/mobile/Library/Preferences/com.danpropc.promax16.plist"
#define PM16_RELOAD_NOTIFICATION "com.danpropc.promax16/ReloadPrefs"

@interface PM16Prefs : NSObject

+ (instancetype)sharedPrefs;
- (void)reload;

@property (nonatomic, readonly) BOOL enabled;
@property (nonatomic, readonly) BOOL dynamicIslandEnabled;
@property (nonatomic, readonly) BOOL gesturesEnabled;
@property (nonatomic, readonly) BOOL modernStatusBarEnabled;
@property (nonatomic, readonly) BOOL batteryPercentInIconEnabled;
@property (nonatomic, readonly) BOOL lockScreenEnabled;
@property (nonatomic, readonly) BOOL floatingDockEnabled;
@property (nonatomic, readonly) BOOL searchPillEnabled;
@property (nonatomic, readonly) BOOL sideVolumeHUDEnabled;
@property (nonatomic, readonly) BOOL controlCenterEnabled;
@property (nonatomic, readonly) BOOL modernNotificationsEnabled;
@property (nonatomic, readonly) BOOL darkElementsEnabled;
@property (nonatomic, readonly) BOOL hapticsEnabled;

@end
