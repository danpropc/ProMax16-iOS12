#import "PM16Prefs.h"

@interface PM16Prefs ()
@property (nonatomic, assign, readwrite) BOOL enabled;
@property (nonatomic, assign, readwrite) BOOL dynamicIslandEnabled;
@property (nonatomic, assign, readwrite) BOOL gesturesEnabled;
@property (nonatomic, assign, readwrite) BOOL modernStatusBarEnabled;
@property (nonatomic, assign, readwrite) BOOL batteryPercentInIconEnabled;
@property (nonatomic, assign, readwrite) BOOL lockScreenEnabled;
@property (nonatomic, assign, readwrite) BOOL floatingDockEnabled;
@property (nonatomic, assign, readwrite) BOOL searchPillEnabled;
@property (nonatomic, assign, readwrite) BOOL sideVolumeHUDEnabled;
@property (nonatomic, assign, readwrite) BOOL controlCenterEnabled;
@property (nonatomic, assign, readwrite) BOOL modernNotificationsEnabled;
@property (nonatomic, assign, readwrite) BOOL darkElementsEnabled;
@property (nonatomic, assign, readwrite) BOOL hapticsEnabled;
@end

@implementation PM16Prefs

+ (instancetype)sharedPrefs {
    static PM16Prefs *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[PM16Prefs alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        [self reload];
    }
    return self;
}

static BOOL pm16BoolValue(NSDictionary *dict, NSString *key, BOOL defaultVal) {
    id val = dict[key];
    if (val && [val respondsToSelector:@selector(boolValue)]) {
        return [val boolValue];
    }
    CFPropertyListRef cfVal = CFPreferencesCopyAppValue((__bridge CFStringRef)key, PM16_PREFS_DOMAIN);
    if (cfVal) {
        BOOL result = defaultVal;
        if (CFGetTypeID(cfVal) == CFBooleanGetTypeID()) {
            result = CFBooleanGetValue((CFBooleanRef)cfVal);
        } else if (CFGetTypeID(cfVal) == CFNumberGetTypeID()) {
            result = [(__bridge NSNumber *)cfVal boolValue];
        }
        CFRelease(cfVal);
        return result;
    }
    return defaultVal;
}

- (void)reload {
    CFPreferencesAppSynchronize(PM16_PREFS_DOMAIN);
    NSDictionary *dict = [NSDictionary dictionaryWithContentsOfFile:PM16_PREFS_PATH];

    self.enabled = pm16BoolValue(dict, @"enabled", YES);
    self.dynamicIslandEnabled = pm16BoolValue(dict, @"dynamicIslandEnabled", YES);
    self.gesturesEnabled = pm16BoolValue(dict, @"gesturesEnabled", YES);
    self.modernStatusBarEnabled = pm16BoolValue(dict, @"modernStatusBarEnabled", YES);
    self.batteryPercentInIconEnabled = pm16BoolValue(dict, @"batteryPercentInIconEnabled", YES);
    self.lockScreenEnabled = pm16BoolValue(dict, @"lockScreenEnabled", YES);
    self.floatingDockEnabled = pm16BoolValue(dict, @"floatingDockEnabled", YES);
    self.searchPillEnabled = pm16BoolValue(dict, @"searchPillEnabled", YES);
    self.sideVolumeHUDEnabled = pm16BoolValue(dict, @"sideVolumeHUDEnabled", YES);
    self.controlCenterEnabled = pm16BoolValue(dict, @"controlCenterEnabled", YES);
    self.modernNotificationsEnabled = pm16BoolValue(dict, @"modernNotificationsEnabled", YES);
    self.darkElementsEnabled = pm16BoolValue(dict, @"darkElementsEnabled", YES);
    self.hapticsEnabled = pm16BoolValue(dict, @"hapticsEnabled", YES);
}

@end
