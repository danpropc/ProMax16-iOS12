#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <spawn.h>

#import "PM16Prefs.h"
#import "PM16Icons.h"
#import "PM16DynamicIsland.h"
#import "PM16VolumeHUD.h"

extern char **environ;

#pragma mark - Private iOS 12 Class Forward Declarations

@interface BSPlatform : NSObject
- (NSInteger)homeButtonType;
@end

@interface UIKBRenderConfig : NSObject
- (BOOL)lightKeyboard;
@end

@interface UIStatusBarTimeItemView : UIView
@end

@interface UIStatusBarBatteryPercentItemView : UIView
@end

@interface UIStatusBarBatteryItemView : UIView
@end

@interface SBHomeGestureSettings : NSObject
- (BOOL)isHomeGestureEnabled;
@end

@interface SBFHomeGrabberSettings : NSObject
- (BOOL)isEnabled;
@end

@interface SBFluidSwitcherViewController : UIViewController
- (BOOL)isHomeGestureEnabled;
@end

@interface SBAppSwitcherSettings : NSObject
- (NSInteger)switcherStyle;
@end

@interface SBHUDView : UIView
@property (nonatomic, assign) float progress;
@end

@interface SBRingerHUDView : SBHUDView
@property (nonatomic, assign) BOOL silent;
@end

@interface SBHUDController : NSObject
- (void)presentHUDView:(id)hudView autoDismissWithDelay:(double)delay;
@end

@interface VolumeControl : NSObject
- (void)_presentVolumeHUDWithMode:(int)mode volume:(float)volume;
- (float)volume;
@end

@interface SBFLockScreenDateView : UIView
@end

@interface SBDashBoardMainPageView : UIView
@end

@interface SBUICallToActionLabel : UIView
@end

@interface SBLockScreenManager : NSObject
+ (instancetype)sharedInstance;
- (void)lockUIFromSource:(int)source withOptions:(id)options;
@end

@interface SBDockView : UIView
@end

@interface SBIconListPageControl : UIView
@end

@interface SBFolderBackgroundView : UIView
@end

@interface CCUIContentModuleContainerView : UIView
@end

@interface CCUIMainViewController : UIViewController
@end

@interface MTPlatterView : UIView
@end

@interface SBIconController : NSObject
+ (instancetype)sharedInstance;
- (void)_presentSpotlightIfPossible;
@end

@interface SpringBoard : UIApplication
@end

#pragma mark - Helper Functions

static void pm16RunCommand(const char *path, const char *arg1, const char *arg2) {
    pid_t pid;
    const char *args[] = {path, arg1, arg2, NULL};
    posix_spawn(&pid, path, NULL, NULL, (char *const *)args, environ);
}

static void pm16ApplyCleanIOS18Surface(UIView *view, CGFloat radius, BOOL darkTint) {
    // Clean iOS 18 frosted/flat surface — strictly NO Liquid Glass refraction or heavy specular edges
    view.layer.cornerRadius = radius;
    view.clipsToBounds = YES;
    if (darkTint) {
        view.layer.borderWidth = 0.5;
        view.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.10].CGColor;
    }
}

#pragma mark - UIKit Hooks (Apps + SpringBoard — 100% Crash-Free on Chimera/iOS 12.5.7)

%group UIKitHooks

// 1. iPhone 16 Pro Max Fluid Gestures & Home Indicator
%hook BSPlatform
- (NSInteger)homeButtonType {
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    if (prefs.enabled && prefs.gesturesEnabled) {
        return 2;
    }
    return %orig;
}
%end

// 2. Move iOS 12 Status Bar Clock to Top-Left so Dynamic Island NEVER covers it!
%hook UIStatusBarTimeItemView
- (void)layoutSubviews {
    %orig;
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    if (prefs.enabled && (prefs.modernStatusBarEnabled || prefs.dynamicIslandEnabled)) {
        UIView *sv = self.superview;
        if (sv && sv.bounds.size.width > 200.0) {
            CGRect f = self.frame;
            f.origin.x = 58.0; // Sits cleanly on the left side, well clear of center Dynamic Island
            self.frame = f;
        }
    }
}
%end

// 3. iOS 16–18 Battery Percentage INSIDE the Battery Pill (100% safe on iOS 12 legacy status bar!)
static const NSInteger kPM16LegacyBatPctTag = 160405;

%hook UIStatusBarBatteryPercentItemView
- (void)layoutSubviews {
    %orig;
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    if (prefs.enabled && prefs.batteryPercentInIconEnabled) {
        // Hide redundant side "59%" text because we show bold "59" right inside the battery pill!
        self.alpha = 0.0;
    } else {
        self.alpha = 1.0;
    }
}
%end

%hook UIStatusBarBatteryItemView
- (void)layoutSubviews {
    %orig;
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    UILabel *pctLabel = (UILabel *)[self viewWithTag:kPM16LegacyBatPctTag];
    if (!prefs.enabled || !prefs.batteryPercentInIconEnabled) {
        [pctLabel removeFromSuperview];
        return;
    }

    if (!pctLabel) {
        pctLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        pctLabel.tag = kPM16LegacyBatPctTag;
        pctLabel.textAlignment = NSTextAlignmentCenter;
        pctLabel.font = [UIFont systemFontOfSize:9.0 weight:UIFontWeightHeavy];
        pctLabel.adjustsFontSizeToFitWidth = YES;
        pctLabel.minimumScaleFactor = 0.65;
        pctLabel.userInteractionEnabled = NO;
        [self addSubview:pctLabel];
    }

    [UIDevice currentDevice].batteryMonitoringEnabled = YES;
    float lvl = [UIDevice currentDevice].batteryLevel;
    NSInteger pctInt = (lvl < 0) ? 100 : (NSInteger)roundf(lvl * 100.0f);
    pctLabel.text = [NSString stringWithFormat:@"%ld", (long)pctInt];

    CGRect b = self.bounds;
    // Center cleanly inside the battery pill body
    pctLabel.frame = CGRectMake(2.0, 0.0, MAX(16.0, b.size.width - 7.0), b.size.height);

    UIDeviceBatteryState st = [UIDevice currentDevice].batteryState;
    BOOL charging = (st == UIDeviceBatteryStateCharging || st == UIDeviceBatteryStateFull);
    if (charging || pctInt > 25) {
        pctLabel.textColor = [UIColor colorWithWhite:0.06 alpha:0.95];
    } else {
        pctLabel.textColor = [UIColor whiteColor];
    }
    [self bringSubviewToFront:pctLabel];
}
%end

// 4. Dark Mode Keyboard (iOS 18 OLED aesthetic on iOS 12)
%hook UIKBRenderConfig
- (BOOL)lightKeyboard {
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    if (prefs.enabled && prefs.darkElementsEnabled) {
        return NO;
    }
    return %orig;
}
%end

%end // UIKitHooks

#pragma mark - SpringBoard Hooks

%group SpringBoardHooks

// 1. Boot Dynamic Island when SpringBoard finishes launching
%hook SpringBoard
- (void)applicationDidFinishLaunching:(id)application {
    %orig;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.8 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [[PM16DynamicIsland sharedInstance] setupIfNeeded];
    });
}
%end

// 2. Fluid Home Gestures, Home Grabber & Modern Card App Switcher (Pure ObjC — Zero Crash!)
%hook SBHomeGestureSettings
- (BOOL)isHomeGestureEnabled {
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    if (prefs.enabled && prefs.gesturesEnabled) {
        return YES;
    }
    return %orig;
}
%end

%hook SBFHomeGrabberSettings
- (BOOL)isEnabled {
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    if (prefs.enabled && prefs.gesturesEnabled) {
        return YES;
    }
    return %orig;
}
%end

%hook SBFluidSwitcherViewController
- (BOOL)isHomeGestureEnabled {
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    if (prefs.enabled && prefs.gesturesEnabled) {
        return YES;
    }
    return %orig;
}
%end

%hook SBAppSwitcherSettings
- (NSInteger)switcherStyle {
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    if (prefs.enabled && prefs.gesturesEnabled) {
        return 2; // Modern horizontal iPhone X/16 card deck
    }
    return %orig;
}
%end

// 3. Replace iOS 12 Giant Center Volume HUD with iOS 18 Left-Edge Pill
%hook VolumeControl
- (void)_presentVolumeHUDWithMode:(int)mode volume:(float)volume {
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    if (prefs.enabled && prefs.sideVolumeHUDEnabled) {
        [[PM16VolumeHUD sharedInstance] showVolume:volume];
        return;
    }
    %orig;
}
%end

%hook SBHUDController
- (void)presentHUDView:(id)hudView autoDismissWithDelay:(double)delay {
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    if (prefs.enabled && hudView) {
        NSString *clsName = NSStringFromClass([hudView class]);
        if (prefs.sideVolumeHUDEnabled && [clsName containsString:@"VolumeHUD"]) {
            float vol = 0.5f;
            if ([hudView respondsToSelector:@selector(progress)]) {
                vol = [(SBHUDView *)hudView progress];
            }
            [[PM16VolumeHUD sharedInstance] showVolume:vol];
            return;
        }
        if (prefs.dynamicIslandEnabled && [clsName containsString:@"RingerHUD"]) {
            BOOL silent = NO;
            if ([hudView respondsToSelector:@selector(silent)]) {
                silent = [(SBRingerHUDView *)hudView silent];
            }
            [[PM16DynamicIsland sharedInstance] showRingerMuted:silent];
            return;
        }
    }
    %orig;
}
%end

// 4. iOS 16–18 Lock Screen Clock (Date cleanly above bold heavy clock, spaced below Dynamic Island)
%hook SBFLockScreenDateView
- (void)layoutSubviews {
    %orig;
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    if (!prefs.enabled || !prefs.lockScreenEnabled) return;

    UILabel *timeLabel = nil;
    UIView *dateSubtitleView = nil;

    @try {
        timeLabel = [self valueForKey:@"_timeLabel"];
    } @catch (NSException *e) {}
    @try {
        dateSubtitleView = [self valueForKey:@"_dateSubtitleView"];
    } @catch (NSException *e) {}

    CGFloat topOffset = 14.0;

    if (dateSubtitleView && [dateSubtitleView isKindOfClass:[UIView class]]) {
        CGRect df = dateSubtitleView.frame;
        df.origin.y = topOffset;
        df.origin.x = (self.bounds.size.width - df.size.width) / 2.0;
        dateSubtitleView.frame = df;
    }

    if (timeLabel && [timeLabel isKindOfClass:[UILabel class]]) {
        timeLabel.font = [UIFont systemFontOfSize:84.0 weight:UIFontWeightHeavy];
        timeLabel.textAlignment = NSTextAlignmentCenter;
        timeLabel.adjustsFontSizeToFitWidth = YES;
        timeLabel.minimumScaleFactor = 0.7;
        timeLabel.layer.shadowColor = [UIColor colorWithWhite:0 alpha:0.28].CGColor;
        timeLabel.layer.shadowOffset = CGSizeMake(0, 2);
        timeLabel.layer.shadowRadius = 7.0;
        timeLabel.layer.shadowOpacity = 1.0;

        CGRect tf = timeLabel.frame;
        tf.origin.x = 12.0;
        tf.size.width = self.bounds.size.width - 24.0;
        tf.origin.y = topOffset + 24.0;
        tf.size.height = 92.0;
        timeLabel.frame = tf;
    }
}
%end

// 5. Lock Screen Quick Action Buttons (Single-Tap Flashlight & Camera — Works on iPhone 6 without 3D Touch!)
static const NSInteger kPM16LSFlashlightTag = 160101;
static const NSInteger kPM16LSCameraTag = 160102;
static const NSInteger kPM16LSHomeBarTag = 160103;

%hook SBDashBoardMainPageView
- (void)layoutSubviews {
    %orig;
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    if (!prefs.enabled || !prefs.lockScreenEnabled) {
        [[self viewWithTag:kPM16LSFlashlightTag] removeFromSuperview];
        [[self viewWithTag:kPM16LSCameraTag] removeFromSuperview];
        [[self viewWithTag:kPM16LSHomeBarTag] removeFromSuperview];
        return;
    }

    CGFloat btnSize = 50.0;
    CGFloat bottomMargin = 42.0;
    CGFloat sideMargin = 44.0;
    CGFloat yPos = self.bounds.size.height - btnSize - bottomMargin;

    UIButton *flashBtn = (UIButton *)[self viewWithTag:kPM16LSFlashlightTag];
    if (!flashBtn) {
        flashBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        flashBtn.tag = kPM16LSFlashlightTag;
        flashBtn.layer.cornerRadius = btnSize / 2.0;
        flashBtn.clipsToBounds = YES;
        flashBtn.layer.borderWidth = 0.5;
        flashBtn.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.16].CGColor;
        [flashBtn addTarget:self action:@selector(pm16_toggleFlashlight:) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:flashBtn];
    }
    flashBtn.frame = CGRectMake(sideMargin, yPos, btnSize, btnSize);
    BOOL torchOn = [PM16DynamicIsland isFlashlightOn];
    flashBtn.backgroundColor = torchOn ? [UIColor colorWithWhite:0.96 alpha:0.94] : [UIColor colorWithWhite:0.08 alpha:0.58];
    [flashBtn setImage:[PM16Icons flashlightIconWithSize:CGSizeMake(24, 24)
                                                   color:torchOn ? [UIColor blackColor] : [UIColor whiteColor]
                                                  active:torchOn]
              forState:UIControlStateNormal];

    UIButton *camBtn = (UIButton *)[self viewWithTag:kPM16LSCameraTag];
    if (!camBtn) {
        camBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        camBtn.tag = kPM16LSCameraTag;
        camBtn.layer.cornerRadius = btnSize / 2.0;
        camBtn.clipsToBounds = YES;
        camBtn.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.58];
        camBtn.layer.borderWidth = 0.5;
        camBtn.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.16].CGColor;
        [camBtn setImage:[PM16Icons cameraIconWithSize:CGSizeMake(24, 24) color:[UIColor whiteColor]] forState:UIControlStateNormal];
        [camBtn addTarget:self action:@selector(pm16_openCamera:) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:camBtn];
    }
    camBtn.frame = CGRectMake(self.bounds.size.width - sideMargin - btnSize, yPos, btnSize, btnSize);

    // Clean iPhone 16 Pro Max Lock Screen Home Indicator Bar
    UIView *homeBar = [self viewWithTag:kPM16LSHomeBarTag];
    if (!homeBar) {
        homeBar = [[UIView alloc] initWithFrame:CGRectZero];
        homeBar.tag = kPM16LSHomeBarTag;
        homeBar.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.85];
        homeBar.layer.cornerRadius = 2.5;
        homeBar.userInteractionEnabled = NO;
        [self addSubview:homeBar];
    }
    CGFloat barW = 134.0;
    homeBar.frame = CGRectMake((self.bounds.size.width - barW) / 2.0, self.bounds.size.height - 13.0, barW, 5.0);
}

%new
- (void)pm16_toggleFlashlight:(UIButton *)sender {
    [PM16DynamicIsland toggleFlashlight];
    [UIView animateWithDuration:0.12 animations:^{
        sender.transform = CGAffineTransformMakeScale(1.12, 1.12);
    } completion:^(BOOL finished) {
        [UIView animateWithDuration:0.16 animations:^{
            sender.transform = CGAffineTransformIdentity;
        }];
    }];
    [self setNeedsLayout];
}

%new
- (void)pm16_openCamera:(UIButton *)sender {
    [UIView animateWithDuration:0.12 animations:^{
        sender.transform = CGAffineTransformMakeScale(1.12, 1.12);
    } completion:^(BOOL finished) {
        [UIView animateWithDuration:0.16 animations:^{
            sender.transform = CGAffineTransformIdentity;
        }];
        [PM16DynamicIsland openCameraApp];
    }];
}
%end

// Hide legacy "Press home to unlock" text for clean iPhone 16 Pro Max Lock Screen
%hook SBUICallToActionLabel
- (void)didMoveToWindow {
    %orig;
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    if (prefs.enabled && prefs.lockScreenEnabled && prefs.gesturesEnabled) {
        self.hidden = YES;
        self.alpha = 0.0;
    }
}
%end

// Notify Dynamic Island on Unlock
%hook SBLockScreenManager
- (void)_finishUIUnlockFromSource:(int)source withOptions:(id)options {
    %orig;
    [[PM16DynamicIsland sharedInstance] showLockStateUnlocked:YES];
}
%end

// 6. Hide redundant page dots when iOS 16–18 Search Pill is active (clean Home Screen spacing!)
%hook SBIconListPageControl
- (void)layoutSubviews {
    %orig;
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    if (prefs.enabled && prefs.searchPillEnabled) {
        self.alpha = 0.0;
        self.hidden = YES;
    } else {
        self.alpha = 1.0;
        self.hidden = NO;
    }
}
%end

// 7. iPhone 16 Pro Max Floating Rounded Dock + iOS 16–18 "Search" Pill
static const NSInteger kPM16SearchPillTag = 160201;

%hook SBDockView
- (void)layoutSubviews {
    %orig;
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    if (!prefs.enabled) return;

    if (prefs.floatingDockEnabled) {
        UIView *bgView = nil;
        @try {
            bgView = [self valueForKey:@"_backgroundView"];
        } @catch (NSException *e) {}

        if (bgView && [bgView isKindOfClass:[UIView class]]) {
            CGRect b = self.bounds;
            CGFloat insetX = 11.0;
            CGFloat bottomInset = 9.0;
            bgView.frame = CGRectMake(insetX, 2.0, b.size.width - insetX * 2.0, b.size.height - bottomInset - 2.0);
            pm16ApplyCleanIOS18Surface(bgView, 28.0, prefs.darkElementsEnabled);
            if (prefs.darkElementsEnabled) {
                bgView.backgroundColor = [UIColor colorWithWhite:0.10 alpha:0.62];
            }
        }
    }

    // iOS 16–18 Spotlight "Tìm kiếm" Pill cleanly centered above Dock
    UIButton *searchPill = (UIButton *)[self viewWithTag:kPM16SearchPillTag];
    if (prefs.searchPillEnabled) {
        if (!searchPill) {
            searchPill = [UIButton buttonWithType:UIButtonTypeCustom];
            searchPill.tag = kPM16SearchPillTag;
            searchPill.layer.cornerRadius = 13.0;
            searchPill.clipsToBounds = YES;
            searchPill.backgroundColor = [UIColor colorWithWhite:0.12 alpha:0.58];
            searchPill.layer.borderWidth = 0.5;
            searchPill.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.14].CGColor;
            [searchPill setImage:[PM16Icons searchIconWithSize:CGSizeMake(12, 12) color:[UIColor whiteColor]] forState:UIControlStateNormal];
            [searchPill setTitle:@" Tìm kiếm" forState:UIControlStateNormal];
            [searchPill setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
            searchPill.titleLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightSemibold];
            [searchPill addTarget:self action:@selector(pm16_openSpotlight) forControlEvents:UIControlEventTouchUpInside];
            [self addSubview:searchPill];
        }
        CGFloat pillW = 86.0;
        CGFloat pillH = 26.0;
        searchPill.frame = CGRectMake((self.bounds.size.width - pillW) / 2.0, -34.0, pillW, pillH);
        self.clipsToBounds = NO;
    } else if (searchPill) {
        [searchPill removeFromSuperview];
    }
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *pill = [self viewWithTag:kPM16SearchPillTag];
    if (pill && !pill.hidden) {
        CGPoint p = [self convertPoint:point toView:pill];
        if ([pill pointInside:p withEvent:event]) {
            return pill;
        }
    }
    return %orig;
}

%new
- (void)pm16_openSpotlight {
    [PM16DynamicIsland triggerHapticLight];
    Class iconCtrlCls = NSClassFromString(@"SBIconController");
    if (iconCtrlCls && [iconCtrlCls respondsToSelector:@selector(sharedInstance)]) {
        id ctrl = [iconCtrlCls performSelector:@selector(sharedInstance)];
        if (ctrl && [ctrl respondsToSelector:@selector(_presentSpotlightIfPossible)]) {
            [ctrl performSelector:@selector(_presentSpotlightIfPossible)];
        }
    }
}
%end

// 8. Modern Rounded Folders
%hook SBFolderBackgroundView
- (void)layoutSubviews {
    %orig;
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    if (prefs.enabled && prefs.floatingDockEnabled) {
        pm16ApplyCleanIOS18Surface(self, 32.0, prefs.darkElementsEnabled);
    }
}
%end

// 9. iOS 18 Control Center (Clean Rounded Modules + Power Button, NO Liquid Glass)
%hook CCUIContentModuleContainerView
- (void)layoutSubviews {
    %orig;
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    if (prefs.enabled && prefs.controlCenterEnabled) {
        CGFloat minSide = MIN(self.bounds.size.width, self.bounds.size.height);
        CGFloat radius = (minSide <= 76.0) ? (minSide / 2.0) : 24.0;
        pm16ApplyCleanIOS18Surface(self, radius, NO);
    }
}
%end

static const NSInteger kPM16CCPowerBtnTag = 160301;

%hook CCUIMainViewController
- (void)viewDidLayoutSubviews {
    %orig;
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    UIButton *pwrBtn = (UIButton *)[self.view viewWithTag:kPM16CCPowerBtnTag];
    if (!prefs.enabled || !prefs.controlCenterEnabled) {
        [pwrBtn removeFromSuperview];
        return;
    }
    if (!pwrBtn) {
        pwrBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        pwrBtn.tag = kPM16CCPowerBtnTag;
        pwrBtn.layer.cornerRadius = 17.0;
        pwrBtn.clipsToBounds = YES;
        pwrBtn.backgroundColor = [UIColor colorWithWhite:0.16 alpha:0.72];
        pwrBtn.layer.borderWidth = 0.5;
        pwrBtn.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.15].CGColor;
        [pwrBtn setImage:[PM16Icons powerIconWithSize:CGSizeMake(18, 18) color:[UIColor whiteColor]] forState:UIControlStateNormal];
        [pwrBtn addTarget:self action:@selector(pm16_powerMenuTapped) forControlEvents:UIControlEventTouchUpInside];
        [self.view addSubview:pwrBtn];
    }
    pwrBtn.frame = CGRectMake(self.view.bounds.size.width - 52.0, 44.0, 34.0, 34.0);
}

%new
- (void)pm16_powerMenuTapped {
    [PM16DynamicIsland triggerHapticLight];
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"Nguồn • iPhone 16 Pro Max"
                                                                   message:@"Chọn thao tác nhanh"
                                                            preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Khóa màn hình" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        Class lsm = NSClassFromString(@"SBLockScreenManager");
        if (lsm && [lsm respondsToSelector:@selector(sharedInstance)]) {
            id mgr = [lsm performSelector:@selector(sharedInstance)];
            if (mgr && [mgr respondsToSelector:@selector(lockUIFromSource:withOptions:)]) {
                [(SBLockScreenManager *)mgr lockUIFromSource:1 withOptions:nil];
            }
        }
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Respring (Khởi động lại giao diện)" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        pm16RunCommand("/usr/bin/killall", "-9", "SpringBoard");
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}
%end

// 10. iOS 18 Rounded Notification Platter Cards (NO Liquid Glass)
%hook MTPlatterView
- (void)layoutSubviews {
    %orig;
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    if (prefs.enabled && prefs.modernNotificationsEnabled) {
        pm16ApplyCleanIOS18Surface(self, 18.0, prefs.darkElementsEnabled);
    }
}
%end

%end // SpringBoardHooks

#pragma mark - Constructor & Live Preference Reload

static void pm16PrefsChangedCallback(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    [[PM16Prefs sharedPrefs] reload];
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([[[NSBundle mainBundle] bundleIdentifier] isEqualToString:@"com.apple.springboard"]) {
            [[PM16DynamicIsland sharedInstance] refreshVisibility];
        }
    });
}

%ctor {
    @autoreleasepool {
        [[PM16Prefs sharedPrefs] reload];
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            NULL,
            pm16PrefsChangedCallback,
            CFSTR(PM16_RELOAD_NOTIFICATION),
            NULL,
            CFNotificationSuspensionBehaviorDeliverImmediately
        );

        NSString *bundleID = [[NSBundle mainBundle] bundleIdentifier];
        BOOL isSpringBoard = [bundleID isEqualToString:@"com.apple.springboard"];

        if (bundleID.length > 0) {
            %init(UIKitHooks);
        }
        if (isSpringBoard) {
            %init(SpringBoardHooks);
        }
    }
}
