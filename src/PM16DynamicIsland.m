#import "PM16DynamicIsland.h"
#import "PM16Prefs.h"
#import "PM16Icons.h"
#import <AVFoundation/AVFoundation.h>
#import <AudioToolbox/AudioToolbox.h>
#import <dlfcn.h>
#import <spawn.h>

extern char **environ;

typedef NS_ENUM(NSInteger, PM16IslandMode) {
    PM16IslandModeCompact = 0,
    PM16IslandModeCompactMusic,
    PM16IslandModeTransient,
    PM16IslandModeExpandedMusic,
    PM16IslandModeActionMenu
};

// Dynamic MediaRemote function pointers (safe on iOS 12.5.7 without private tbd)
typedef void (*MRMediaRemoteGetNowPlayingInfoFunc)(dispatch_queue_t queue, void (^completion)(CFDictionaryRef information));
typedef Boolean (*MRMediaRemoteSendCommandFunc)(unsigned int command, CFDictionaryRef options);
typedef void (*MRMediaRemoteRegisterForNowPlayingNotificationsFunc)(dispatch_queue_t queue);

static MRMediaRemoteGetNowPlayingInfoFunc pm16_MRGetNowPlayingInfo = NULL;
static MRMediaRemoteSendCommandFunc pm16_MRSendCommand = NULL;
static MRMediaRemoteRegisterForNowPlayingNotificationsFunc pm16_MRRegisterNotifs = NULL;

static void pm16LoadMediaRemote(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        void *handle = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_LAZY);
        if (handle) {
            pm16_MRGetNowPlayingInfo = (MRMediaRemoteGetNowPlayingInfoFunc)dlsym(handle, "MRMediaRemoteGetNowPlayingInfo");
            pm16_MRSendCommand = (MRMediaRemoteSendCommandFunc)dlsym(handle, "MRMediaRemoteSendCommand");
            pm16_MRRegisterNotifs = (MRMediaRemoteRegisterForNowPlayingNotificationsFunc)dlsym(handle, "MRMediaRemoteRegisterForNowPlayingNotifications");
            if (pm16_MRRegisterNotifs) {
                pm16_MRRegisterNotifs(dispatch_get_main_queue());
            }
        }
    });
}

@interface PM16IslandWindow : UIWindow
@property (nonatomic, weak) UIView *pillView;
@property (nonatomic, assign) BOOL isExpanded;
@property (nonatomic, copy) void (^onOutsideTap)(void);
@end

@implementation PM16IslandWindow

- (BOOL)_ignoresHitTest {
    return NO;
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (!self.pillView || self.hidden || self.alpha < 0.01) {
        return nil;
    }
    CGPoint pillPoint = [self convertPoint:point toView:self.pillView];
    if ([self.pillView pointInside:pillPoint withEvent:event]) {
        return [super hitTest:point withEvent:event];
    }
    if (self.isExpanded) {
        if (self.onOutsideTap) {
            self.onOutsideTap();
        }
        return nil;
    }
    return nil;
}

@end

@interface PM16DynamicIsland ()
@property (nonatomic, strong) PM16IslandWindow *window;
@property (nonatomic, strong) UIView *pillView;
@property (nonatomic, strong) UIView *cameraDot;

// Compact music views
@property (nonatomic, strong) UIImageView *miniArtView;
@property (nonatomic, strong) UIView *eqContainer;
@property (nonatomic, strong) NSArray<UIView *> *eqBars;

// Transient pill views
@property (nonatomic, strong) UIImageView *transientIconView;
@property (nonatomic, strong) UILabel *transientTitleLabel;
@property (nonatomic, strong) UILabel *transientDetailLabel;

// Expanded music / status views
@property (nonatomic, strong) UIView *expandedContainer;
@property (nonatomic, strong) UIImageView *expandedArtView;
@property (nonatomic, strong) UILabel *expandedTitleLabel;
@property (nonatomic, strong) UILabel *expandedSubtitleLabel;
@property (nonatomic, strong) UIButton *prevButton;
@property (nonatomic, strong) UIButton *playPauseButton;
@property (nonatomic, strong) UIButton *nextButton;

// Action Button menu container
@property (nonatomic, strong) UIView *actionContainer;

@property (nonatomic, assign) PM16IslandMode mode;
@property (nonatomic, assign) BOOL hasNowPlaying;
@property (nonatomic, assign) BOOL isPlaying;
@property (nonatomic, copy) NSString *trackTitle;
@property (nonatomic, copy) NSString *trackArtist;
@property (nonatomic, strong) UIImage *trackArtwork;

@property (nonatomic, strong) NSTimer *collapseTimer;
@property (nonatomic, strong) NSTimer *eqTimer;
@end

@implementation PM16DynamicIsland

+ (instancetype)sharedInstance {
    static PM16DynamicIsland *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[PM16DynamicIsland alloc] init];
    });
    return instance;
}

+ (void)triggerHapticLight {
    if (![PM16Prefs sharedPrefs].hapticsEnabled) return;
    // Safe subtle feedback on iPhone 6 (iOS 12)
    AudioServicesPlaySystemSound(1519);
}

+ (BOOL)isFlashlightOn {
    AVCaptureDevice *device = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
    if (device && [device hasTorch]) {
        return device.torchMode == AVCaptureTorchModeOn;
    }
    return NO;
}

+ (void)toggleFlashlight {
    AVCaptureDevice *device = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
    if (device && [device hasTorch] && [device isTorchModeSupported:AVCaptureTorchModeOn]) {
        NSError *error = nil;
        if ([device lockForConfiguration:&error]) {
            BOOL turnOn = (device.torchMode != AVCaptureTorchModeOn);
            device.torchMode = turnOn ? AVCaptureTorchModeOn : AVCaptureTorchModeOff;
            [device unlockForConfiguration];
            [self triggerHapticLight];
            [[PM16DynamicIsland sharedInstance] showFlashlightActive:turnOn];
        }
    }
}

+ (void)openCameraApp {
    [self triggerHapticLight];
    NSURL *url = [NSURL URLWithString:@"camera://"];
    if ([[UIApplication sharedApplication] canOpenURL:url]) {
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    } else {
        // Fallback via SpringBoard launch if available
        Class sbAppCtrl = NSClassFromString(@"SBApplicationController");
        if (sbAppCtrl && [sbAppCtrl respondsToSelector:@selector(sharedInstance)]) {
            id ctrl = [sbAppCtrl performSelector:@selector(sharedInstance)];
            if (ctrl && [ctrl respondsToSelector:@selector(applicationWithBundleIdentifier:)]) {
                id camApp = [ctrl performSelector:@selector(applicationWithBundleIdentifier:) withObject:@"com.apple.camera"];
                if (camApp && [[UIApplication sharedApplication] respondsToSelector:@selector(launchApplicationWithIdentifier:suspended:)]) {
                    NSMethodSignature *sig = [[UIApplication sharedApplication] methodSignatureForSelector:@selector(launchApplicationWithIdentifier:suspended:)];
                    if (sig) {
                        NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
                        [inv setTarget:[UIApplication sharedApplication]];
                        [inv setSelector:@selector(launchApplicationWithIdentifier:suspended:)];
                        NSString *bid = @"com.apple.camera";
                        BOOL susp = NO;
                        [inv setArgument:&bid atIndex:2];
                        [inv setArgument:&susp atIndex:3];
                        [inv invoke];
                    }
                }
            }
        }
    }
}

- (void)setupIfNeeded {
    if (self.window) {
        [self refreshVisibility];
        return;
    }
    pm16LoadMediaRemote();

    CGRect screenBounds = [UIScreen mainScreen].bounds;
    self.window = [[PM16IslandWindow alloc] initWithFrame:screenBounds];
    self.window.windowLevel = UIWindowLevelStatusBar + 15.0;
    self.window.backgroundColor = [UIColor clearColor];
    self.window.rootViewController = [[UIViewController alloc] init];
    self.window.rootViewController.view.backgroundColor = [UIColor clearColor];
    self.window.rootViewController.view.userInteractionEnabled = YES;

    __weak typeof(self) weakSelf = self;
    self.window.onOutsideTap = ^{
        [weakSelf collapseToIdle];
    };

    // Clean matte-black Dynamic Island pill (NO Liquid Glass distortion!)
    self.pillView = [[UIView alloc] initWithFrame:CGRectZero];
    self.pillView.backgroundColor = [UIColor blackColor];
    self.pillView.layer.masksToBounds = YES;
    self.pillView.layer.borderWidth = 0.5;
    self.pillView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.12].CGColor;
    self.pillView.userInteractionEnabled = YES;
    [self.window.rootViewController.view addSubview:self.pillView];
    self.window.pillView = self.pillView;

    // Subtle front-camera ring inside idle pill
    self.cameraDot = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)];
    self.cameraDot.backgroundColor = [UIColor colorWithRed:0.06 green:0.08 blue:0.14 alpha:1.0];
    self.cameraDot.layer.cornerRadius = 5.0;
    self.cameraDot.layer.borderWidth = 0.6;
    self.cameraDot.layer.borderColor = [UIColor colorWithWhite:0.25 alpha:0.6].CGColor;
    [self.pillView addSubview:self.cameraDot];

    // Gestures on pill
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handlePillTap)];
    [self.pillView addGestureRecognizer:tap];

    UILongPressGestureRecognizer *longPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handlePillLongPress:)];
    longPress.minimumPressDuration = 0.42;
    [self.pillView addGestureRecognizer:longPress];

    [self buildCompactMusicViews];
    [self buildTransientViews];
    [self buildExpandedViews];
    [self buildActionMenuViews];

    // Observe battery & media notifications
    [UIDevice currentDevice].batteryMonitoringEnabled = YES;
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(batteryStateChanged:)
                                                 name:UIDeviceBatteryStateDidChangeNotification
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(orientationChanged:)
                                                 name:UIApplicationDidChangeStatusBarOrientationNotification
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(updateNowPlaying)
                                                 name:@"kMRMediaRemoteNowPlayingInfoDidChangeNotification"
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(updateNowPlaying)
                                                 name:@"kMRMediaRemoteNowPlayingApplicationIsPlayingDidChangeNotification"
                                               object:nil];

    self.mode = PM16IslandModeCompact;
    [self layoutForCurrentModeAnimated:NO];
    [self refreshVisibility];
    [self updateNowPlaying];
}

- (void)buildCompactMusicViews {
    self.miniArtView = [[UIImageView alloc] initWithFrame:CGRectMake(6, 5, 20, 20)];
    self.miniArtView.layer.cornerRadius = 5.0;
    self.miniArtView.clipsToBounds = YES;
    self.miniArtView.contentMode = UIViewContentModeScaleAspectFill;
    self.miniArtView.alpha = 0;
    [self.pillView addSubview:self.miniArtView];

    self.eqContainer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 22, 16)];
    self.eqContainer.alpha = 0;
    NSMutableArray *bars = [NSMutableArray array];
    for (int i = 0; i < 4; i++) {
        UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(i * 5.5, 4, 3.0, 10)];
        bar.backgroundColor = [UIColor colorWithRed:0.35 green:0.82 blue:1.0 alpha:1.0];
        bar.layer.cornerRadius = 1.5;
        [self.eqContainer addSubview:bar];
        [bars addObject:bar];
    }
    self.eqBars = bars;
    [self.pillView addSubview:self.eqContainer];
}

- (void)buildTransientViews {
    self.transientIconView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.transientIconView.contentMode = UIViewContentModeScaleAspectFit;
    self.transientIconView.alpha = 0;
    [self.pillView addSubview:self.transientIconView];

    self.transientTitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.transientTitleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    self.transientTitleLabel.textColor = [UIColor whiteColor];
    self.transientTitleLabel.alpha = 0;
    [self.pillView addSubview:self.transientTitleLabel];

    self.transientDetailLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.transientDetailLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBold];
    self.transientDetailLabel.textColor = [UIColor colorWithRed:0.20 green:0.85 blue:0.45 alpha:1.0];
    self.transientDetailLabel.textAlignment = NSTextAlignmentRight;
    self.transientDetailLabel.alpha = 0;
    [self.pillView addSubview:self.transientDetailLabel];
}

- (void)buildExpandedViews {
    self.expandedContainer = [[UIView alloc] initWithFrame:CGRectZero];
    self.expandedContainer.alpha = 0;
    [self.pillView addSubview:self.expandedContainer];

    self.expandedArtView = [[UIImageView alloc] initWithFrame:CGRectMake(18, 18, 54, 54)];
    self.expandedArtView.layer.cornerRadius = 12.0;
    self.expandedArtView.clipsToBounds = YES;
    self.expandedArtView.backgroundColor = [UIColor colorWithWhite:0.16 alpha:1.0];
    self.expandedArtView.contentMode = UIViewContentModeScaleAspectFill;
    [self.expandedContainer addSubview:self.expandedArtView];

    self.expandedTitleLabel = [[UILabel alloc] initWithFrame:CGRectMake(84, 22, 245, 22)];
    self.expandedTitleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    self.expandedTitleLabel.textColor = [UIColor whiteColor];
    [self.expandedContainer addSubview:self.expandedTitleLabel];

    self.expandedSubtitleLabel = [[UILabel alloc] initWithFrame:CGRectMake(84, 45, 245, 18)];
    self.expandedSubtitleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    self.expandedSubtitleLabel.textColor = [UIColor colorWithWhite:0.70 alpha:1.0];
    [self.expandedContainer addSubview:self.expandedSubtitleLabel];

    self.prevButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.prevButton.frame = CGRectMake(72, 84, 44, 36);
    [self.prevButton setImage:[PM16Icons prevIconWithSize:CGSizeMake(22, 22) color:[UIColor whiteColor]] forState:UIControlStateNormal];
    [self.prevButton addTarget:self action:@selector(prevTrackTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.expandedContainer addSubview:self.prevButton];

    self.playPauseButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.playPauseButton.frame = CGRectMake(153, 82, 46, 40);
    [self.playPauseButton setImage:[PM16Icons playIconWithSize:CGSizeMake(26, 26) color:[UIColor whiteColor]] forState:UIControlStateNormal];
    [self.playPauseButton addTarget:self action:@selector(playPauseTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.expandedContainer addSubview:self.playPauseButton];

    self.nextButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.nextButton.frame = CGRectMake(235, 84, 44, 36);
    [self.nextButton setImage:[PM16Icons nextIconWithSize:CGSizeMake(22, 22) color:[UIColor whiteColor]] forState:UIControlStateNormal];
    [self.nextButton addTarget:self action:@selector(nextTrackTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.expandedContainer addSubview:self.nextButton];
}

- (void)buildActionMenuViews {
    self.actionContainer = [[UIView alloc] initWithFrame:CGRectZero];
    self.actionContainer.alpha = 0;
    [self.pillView addSubview:self.actionContainer];

    UILabel *header = [[UILabel alloc] initWithFrame:CGRectMake(18, 12, 315, 18)];
    header.text = @"ACTION BUTTON • IPHONE 16 PRO MAX";
    header.font = [UIFont systemFontOfSize:10 weight:UIFontWeightBold];
    header.textColor = [UIColor colorWithWhite:0.55 alpha:1.0];
    header.textAlignment = NSTextAlignmentCenter;
    [self.actionContainer addSubview:header];

    NSArray *titles = @[@"Đèn pin", @"Camera", @"Âm lượng", @"Respring"];
    NSArray *icons = @[
        [PM16Icons flashlightIconWithSize:CGSizeMake(24, 24) color:[UIColor whiteColor] active:NO],
        [PM16Icons cameraIconWithSize:CGSizeMake(24, 24) color:[UIColor whiteColor]],
        [PM16Icons bellIconWithSize:CGSizeMake(24, 24) color:[UIColor whiteColor] muted:NO],
        [PM16Icons respringIconWithSize:CGSizeMake(24, 24) color:[UIColor colorWithRed:1.0 green:0.42 blue:0.38 alpha:1.0]]
    ];

    CGFloat itemW = 72;
    CGFloat spacing = (351 - 36 - itemW * 4) / 3.0;
    for (int i = 0; i < 4; i++) {
        CGFloat x = 18 + i * (itemW + spacing);
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
        btn.frame = CGRectMake(x, 38, itemW, 56);
        btn.backgroundColor = [UIColor colorWithWhite:0.15 alpha:1.0];
        btn.layer.cornerRadius = 16.0;
        btn.tag = 100 + i;
        [btn setImage:icons[i] forState:UIControlStateNormal];
        [btn addTarget:self action:@selector(actionButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.actionContainer addSubview:btn];

        UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(x - 4, 98, itemW + 8, 16)];
        lbl.text = titles[i];
        lbl.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
        lbl.textColor = [UIColor colorWithWhite:0.85 alpha:1.0];
        lbl.textAlignment = NSTextAlignmentCenter;
        [self.actionContainer addSubview:lbl];
    }
}

- (void)refreshVisibility {
    PM16Prefs *prefs = [PM16Prefs sharedPrefs];
    BOOL show = prefs.enabled && prefs.dynamicIslandEnabled;
    UIInterfaceOrientation orient = [UIApplication sharedApplication].statusBarOrientation;
    BOOL isLandscape = UIInterfaceOrientationIsLandscape(orient);
    self.window.hidden = (!show || isLandscape);
    if (show && !isLandscape) {
        [self layoutForCurrentModeAnimated:NO];
    }
}

- (void)orientationChanged:(NSNotification *)note {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self refreshVisibility];
    });
}

- (void)layoutForCurrentModeAnimated:(BOOL)animated {
    CGFloat screenW = [UIScreen mainScreen].bounds.size.width;
    CGRect targetFrame;
    CGFloat targetRadius;

    switch (self.mode) {
        case PM16IslandModeCompact:
            targetFrame = CGRectMake((screenW - 100.0) / 2.0, 2.0, 100.0, 21.0);
            targetRadius = 10.5;
            self.window.isExpanded = NO;
            break;
        case PM16IslandModeCompactMusic:
            targetFrame = CGRectMake((screenW - 148.0) / 2.0, 2.0, 148.0, 22.0);
            targetRadius = 11.0;
            self.window.isExpanded = NO;
            break;
        case PM16IslandModeTransient:
            targetFrame = CGRectMake((screenW - 216.0) / 2.0, 3.0, 216.0, 32.0);
            targetRadius = 16.0;
            self.window.isExpanded = NO;
            break;
        case PM16IslandModeExpandedMusic:
            targetFrame = CGRectMake((screenW - 351.0) / 2.0, 8.0, 351.0, 134.0);
            targetRadius = 36.0;
            self.window.isExpanded = YES;
            break;
        case PM16IslandModeActionMenu:
            targetFrame = CGRectMake((screenW - 351.0) / 2.0, 8.0, 351.0, 124.0);
            targetRadius = 34.0;
            self.window.isExpanded = YES;
            break;
    }

    void (^applyLayout)(void) = ^{
        self.pillView.frame = targetFrame;
        self.pillView.layer.cornerRadius = targetRadius;

        self.cameraDot.frame = CGRectMake(targetFrame.size.width - 22.0, (targetFrame.size.height - 10.0) / 2.0, 10.0, 10.0);
        self.cameraDot.alpha = (self.mode == PM16IslandModeCompact) ? 1.0 : 0.0;

        // Compact music
        self.miniArtView.frame = CGRectMake(7, 5, 20, 20);
        self.eqContainer.frame = CGRectMake(targetFrame.size.width - 30, 7, 22, 16);
        BOOL isCompactMusic = (self.mode == PM16IslandModeCompactMusic);
        self.miniArtView.alpha = isCompactMusic ? 1.0 : 0.0;
        self.eqContainer.alpha = isCompactMusic ? 1.0 : 0.0;

        // Transient
        BOOL isTransient = (self.mode == PM16IslandModeTransient);
        self.transientIconView.frame = CGRectMake(12, 8, 20, 20);
        self.transientTitleLabel.frame = CGRectMake(38, 8, 120, 20);
        self.transientDetailLabel.frame = CGRectMake(156, 8, 56, 20);
        self.transientIconView.alpha = isTransient ? 1.0 : 0.0;
        self.transientTitleLabel.alpha = isTransient ? 1.0 : 0.0;
        self.transientDetailLabel.alpha = isTransient ? 1.0 : 0.0;

        // Expanded music / status
        self.expandedContainer.frame = CGRectMake(0, 0, targetFrame.size.width, targetFrame.size.height);
        self.expandedContainer.alpha = (self.mode == PM16IslandModeExpandedMusic) ? 1.0 : 0.0;

        // Action menu
        self.actionContainer.frame = CGRectMake(0, 0, targetFrame.size.width, targetFrame.size.height);
        self.actionContainer.alpha = (self.mode == PM16IslandModeActionMenu) ? 1.0 : 0.0;
    };

    if (animated) {
        [UIView animateWithDuration:0.46
                              delay:0
             usingSpringWithDamping:0.76
              initialSpringVelocity:0.55
                            options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                         animations:applyLayout
                         completion:nil];
    } else {
        applyLayout();
    }

    if (self.mode == PM16IslandModeCompactMusic && self.isPlaying) {
        [self startEqAnimation];
    } else {
        [self stopEqAnimation];
    }
}

- (void)startEqAnimation {
    if (self.eqTimer) return;
    self.eqTimer = [NSTimer scheduledTimerWithTimeInterval:0.22 repeats:YES block:^(NSTimer *timer) {
        [UIView animateWithDuration:0.20 animations:^{
            for (UIView *bar in self.eqBars) {
                CGFloat h = 4.0 + arc4random_uniform(11);
                CGRect f = bar.frame;
                f.size.height = h;
                f.origin.y = (16.0 - h) / 2.0;
                bar.frame = f;
            }
        }];
    }];
}

- (void)stopEqAnimation {
    [self.eqTimer invalidate];
    self.eqTimer = nil;
}

- (void)scheduleCollapseAfter:(NSTimeInterval)seconds {
    [self.collapseTimer invalidate];
    self.collapseTimer = [NSTimer scheduledTimerWithTimeInterval:seconds repeats:NO block:^(NSTimer *timer) {
        [self collapseToIdle];
    }];
}

- (void)collapseToIdle {
    [self.collapseTimer invalidate];
    self.collapseTimer = nil;
    self.mode = self.hasNowPlaying ? PM16IslandModeCompactMusic : PM16IslandModeCompact;
    [self layoutForCurrentModeAnimated:YES];
}

#pragma mark - Interactions

- (void)handlePillTap {
    [PM16DynamicIsland triggerHapticLight];
    if (self.mode == PM16IslandModeExpandedMusic || self.mode == PM16IslandModeActionMenu) {
        [self collapseToIdle];
        return;
    }

    [self.collapseTimer invalidate];
    [self refreshExpandedContent];
    self.mode = PM16IslandModeExpandedMusic;
    [self layoutForCurrentModeAnimated:YES];
    [self scheduleCollapseAfter:6.5];
}

- (void)handlePillLongPress:(UILongPressGestureRecognizer *)gr {
    if (gr.state != UIGestureRecognizerStateBegan) return;
    [PM16DynamicIsland triggerHapticLight];
    [self.collapseTimer invalidate];
    self.mode = PM16IslandModeActionMenu;
    [self layoutForCurrentModeAnimated:YES];
    [self scheduleCollapseAfter:7.0];
}

- (void)refreshExpandedContent {
    if (self.hasNowPlaying) {
        self.expandedTitleLabel.text = self.trackTitle.length ? self.trackTitle : @"Đang phát";
        self.expandedSubtitleLabel.text = self.trackArtist.length ? self.trackArtist : @"iPhone 16 Pro Max";
        self.expandedArtView.image = self.trackArtwork ?: [PM16Icons playIconWithSize:CGSizeMake(28, 28) color:[UIColor whiteColor]];
        UIImage *ppIcon = self.isPlaying
            ? [PM16Icons pauseIconWithSize:CGSizeMake(26, 26) color:[UIColor whiteColor]]
            : [PM16Icons playIconWithSize:CGSizeMake(26, 26) color:[UIColor whiteColor]];
        [self.playPauseButton setImage:ppIcon forState:UIControlStateNormal];
        self.prevButton.hidden = NO;
        self.playPauseButton.hidden = NO;
        self.nextButton.hidden = NO;
    } else {
        float lvl = [UIDevice currentDevice].batteryLevel;
        NSInteger pct = (lvl < 0) ? 100 : (NSInteger)roundf(lvl * 100.0f);
        UIDeviceBatteryState st = [UIDevice currentDevice].batteryState;
        BOOL charging = (st == UIDeviceBatteryStateCharging || st == UIDeviceBatteryStateFull);

        self.expandedTitleLabel.text = @"iPhone 16 Pro Max";
        self.expandedSubtitleLabel.text = [NSString stringWithFormat:@"Pin %ld%%%@ • Giữ để mở Action Button", (long)pct, charging ? @" (Đang sạc)" : @""];
        self.expandedArtView.image = [PM16Icons boltIconWithSize:CGSizeMake(30, 30) color:charging ? [UIColor colorWithRed:0.20 green:0.85 blue:0.45 alpha:1.0] : [UIColor whiteColor]];
        self.prevButton.hidden = NO;
        self.playPauseButton.hidden = NO;
        self.nextButton.hidden = NO;
        [self.playPauseButton setImage:[PM16Icons playIconWithSize:CGSizeMake(24, 24) color:[UIColor whiteColor]] forState:UIControlStateNormal];
    }
}

- (void)prevTrackTapped {
    [PM16DynamicIsland triggerHapticLight];
    if (pm16_MRSendCommand) pm16_MRSendCommand(5, NULL); // kMRPreviousTrack
    [self scheduleCollapseAfter:6.5];
}

- (void)playPauseTapped {
    [PM16DynamicIsland triggerHapticLight];
    if (pm16_MRSendCommand) pm16_MRSendCommand(2, NULL); // kMRTogglePlayPause
    self.isPlaying = !self.isPlaying;
    [self refreshExpandedContent];
    [self scheduleCollapseAfter:6.5];
}

- (void)nextTrackTapped {
    [PM16DynamicIsland triggerHapticLight];
    if (pm16_MRSendCommand) pm16_MRSendCommand(4, NULL); // kMRNextTrack
    [self scheduleCollapseAfter:6.5];
}

- (void)actionButtonTapped:(UIButton *)sender {
    [PM16DynamicIsland triggerHapticLight];
    NSInteger idx = sender.tag - 100;
    [self collapseToIdle];

    if (idx == 0) {
        [PM16DynamicIsland toggleFlashlight];
    } else if (idx == 1) {
        [PM16DynamicIsland openCameraApp];
    } else if (idx == 2) {
        // Show quick sound status
        [self showTransientIcon:[PM16Icons bellIconWithSize:CGSizeMake(20, 20) color:[UIColor whiteColor] muted:NO]
                          title:@"Chế độ âm thanh"
                         detail:@"OK"
                    detailColor:[UIColor colorWithRed:0.35 green:0.82 blue:1.0 alpha:1.0]];
    } else if (idx == 3) {
        // Respring
        pid_t pid;
        const char *args[] = {"killall", "-9", "SpringBoard", NULL};
        posix_spawn(&pid, "/usr/bin/killall", NULL, NULL, (char *const *)args, environ);
    }
}

#pragma mark - Transient Events

- (void)showTransientIcon:(UIImage *)icon title:(NSString *)title detail:(NSString *)detail detailColor:(UIColor *)detailColor {
    if (![PM16Prefs sharedPrefs].enabled || ![PM16Prefs sharedPrefs].dynamicIslandEnabled) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        [self setupIfNeeded];
        self.transientIconView.image = icon;
        self.transientTitleLabel.text = title;
        self.transientDetailLabel.text = detail ?: @"";
        self.transientDetailLabel.textColor = detailColor ?: [UIColor whiteColor];
        self.mode = PM16IslandModeTransient;
        [self layoutForCurrentModeAnimated:YES];
        [self scheduleCollapseAfter:2.4];
    });
}

- (void)showRingerMuted:(BOOL)muted {
    UIColor *accent = muted ? [UIColor colorWithRed:1.0 green:0.27 blue:0.23 alpha:1.0] : [UIColor whiteColor];
    UIImage *icon = [PM16Icons bellIconWithSize:CGSizeMake(20, 20) color:accent muted:muted];
    [self showTransientIcon:icon
                      title:muted ? @"Im lặng" : @"Chuông"
                     detail:muted ? @"BẬT" : @"TẮT"
                detailColor:accent];
}

- (void)showCharging:(BOOL)charging batteryPercent:(NSInteger)percent {
    UIColor *green = [UIColor colorWithRed:0.20 green:0.85 blue:0.45 alpha:1.0];
    UIImage *icon = [PM16Icons boltIconWithSize:CGSizeMake(20, 20) color:charging ? green : [UIColor whiteColor]];
    [self showTransientIcon:icon
                      title:charging ? @"Đang sạc" : @"Đã rút sạc"
                     detail:[NSString stringWithFormat:@"%ld%%", (long)percent]
                detailColor:charging ? green : [UIColor colorWithWhite:0.85 alpha:1.0]];
}

- (void)showLockStateUnlocked:(BOOL)unlocked {
    UIImage *icon = [PM16Icons lockIconWithSize:CGSizeMake(18, 18) color:[UIColor whiteColor] unlocked:unlocked];
    [self showTransientIcon:icon
                      title:unlocked ? @"Đã mở khóa" : @"Đã khóa"
                     detail:@""
                detailColor:[UIColor whiteColor]];
}

- (void)showFlashlightActive:(BOOL)active {
    UIColor *yellow = [UIColor colorWithRed:1.0 green:0.84 blue:0.10 alpha:1.0];
    UIImage *icon = [PM16Icons flashlightIconWithSize:CGSizeMake(20, 20) color:active ? yellow : [UIColor whiteColor] active:active];
    [self showTransientIcon:icon
                      title:@"Đèn pin"
                     detail:active ? @"BẬT" : @"TẮT"
                detailColor:active ? yellow : [UIColor colorWithWhite:0.75 alpha:1.0]];
}

- (void)batteryStateChanged:(NSNotification *)note {
    UIDeviceBatteryState state = [UIDevice currentDevice].batteryState;
    if (state == UIDeviceBatteryStateUnknown) return;
    float lvl = [UIDevice currentDevice].batteryLevel;
    NSInteger pct = (lvl < 0) ? 100 : (NSInteger)roundf(lvl * 100.0f);
    BOOL charging = (state == UIDeviceBatteryStateCharging || state == UIDeviceBatteryStateFull);
    [self showCharging:charging batteryPercent:pct];
}

- (void)updateNowPlaying {
    pm16LoadMediaRemote();
    if (!pm16_MRGetNowPlayingInfo) return;
    pm16_MRGetNowPlayingInfo(dispatch_get_main_queue(), ^(CFDictionaryRef info) {
        NSDictionary *dict = (__bridge NSDictionary *)info;
        NSString *title = dict[@"kMRMediaRemoteNowPlayingInfoTitle"];
        NSString *artist = dict[@"kMRMediaRemoteNowPlayingInfoArtist"];
        NSData *artData = dict[@"kMRMediaRemoteNowPlayingInfoArtworkData"];
        NSNumber *rate = dict[@"kMRMediaRemoteNowPlayingInfoPlaybackRate"];

        self.trackTitle = title;
        self.trackArtist = artist;
        self.trackArtwork = artData ? [UIImage imageWithData:artData] : nil;
        self.hasNowPlaying = (title.length > 0);
        self.isPlaying = (rate && rate.floatValue > 0.01f);

        if (self.hasNowPlaying) {
            self.miniArtView.image = self.trackArtwork ?: [PM16Icons playIconWithSize:CGSizeMake(14, 14) color:[UIColor whiteColor]];
        }

        if (self.mode == PM16IslandModeCompact || self.mode == PM16IslandModeCompactMusic) {
            self.mode = self.hasNowPlaying ? PM16IslandModeCompactMusic : PM16IslandModeCompact;
            [self layoutForCurrentModeAnimated:YES];
        } else if (self.mode == PM16IslandModeExpandedMusic) {
            [self refreshExpandedContent];
        }
    });
}

@end
