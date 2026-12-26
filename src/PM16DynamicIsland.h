#import <UIKit/UIKit.h>

@interface PM16DynamicIsland : NSObject

+ (instancetype)sharedInstance;

- (void)setupIfNeeded;
- (void)refreshVisibility;

// Transient iPhone 16 Pro Max Dynamic Island events
- (void)showRingerMuted:(BOOL)muted;
- (void)showCharging:(BOOL)charging batteryPercent:(NSInteger)percent;
- (void)showLockStateUnlocked:(BOOL)unlocked;
- (void)showFlashlightActive:(BOOL)active;
- (void)updateNowPlaying;

// Helpers
+ (void)toggleFlashlight;
+ (BOOL)isFlashlightOn;
+ (void)openCameraApp;
+ (void)triggerHapticLight;

@end
