#import "PM16VolumeHUD.h"
#import "PM16Prefs.h"
#import "PM16Icons.h"

@interface PM16VolumeWindow : UIWindow
@end

@implementation PM16VolumeWindow
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    return nil; // Always pass touches through
}
@end

@interface PM16VolumeHUD ()
@property (nonatomic, strong) PM16VolumeWindow *window;
@property (nonatomic, strong) UIVisualEffectView *pillBlur;
@property (nonatomic, strong) UIView *fillView;
@property (nonatomic, strong) UIImageView *speakerIcon;
@property (nonatomic, strong) NSTimer *slimTimer;
@property (nonatomic, strong) NSTimer *hideTimer;
@property (nonatomic, assign) float currentVolume;
@property (nonatomic, assign) BOOL isSlim;
@end

@implementation PM16VolumeHUD

+ (instancetype)sharedInstance {
    static PM16VolumeHUD *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[PM16VolumeHUD alloc] init];
    });
    return instance;
}

- (void)setupIfNeeded {
    if (self.window) return;

    CGRect screenBounds = [UIScreen mainScreen].bounds;
    self.window = [[PM16VolumeWindow alloc] initWithFrame:screenBounds];
    self.window.windowLevel = UIWindowLevelAlert + 50.0;
    self.window.backgroundColor = [UIColor clearColor];
    self.window.userInteractionEnabled = NO;
    self.window.hidden = YES;

    // Clean iOS 18 frosted dark pill (NO Liquid Glass distortion!)
    UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleDark];
    self.pillBlur = [[UIVisualEffectView alloc] initWithEffect:blur];
    self.pillBlur.frame = CGRectMake(-24, 150, 16, 148);
    self.pillBlur.layer.cornerRadius = 8.0;
    self.pillBlur.clipsToBounds = YES;
    self.pillBlur.layer.borderWidth = 0.5;
    self.pillBlur.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.14].CGColor;
    [self.window addSubview:self.pillBlur];

    self.fillView = [[UIView alloc] initWithFrame:CGRectZero];
    self.fillView.backgroundColor = [UIColor colorWithWhite:0.97 alpha:0.95];
    [self.pillBlur.contentView addSubview:self.fillView];

    self.speakerIcon = [[UIImageView alloc] initWithFrame:CGRectMake(1, 128, 14, 14)];
    self.speakerIcon.contentMode = UIViewContentModeScaleAspectFit;
    [self.pillBlur.contentView addSubview:self.speakerIcon];
}

- (void)showVolume:(float)volume {
    if (![PM16Prefs sharedPrefs].enabled || ![PM16Prefs sharedPrefs].sideVolumeHUDEnabled) return;

    float clamped = MAX(0.0f, MIN(1.0f, volume));
    self.currentVolume = clamped;

    dispatch_async(dispatch_get_main_queue(), ^{
        [self setupIfNeeded];

        BOOL wasHidden = self.window.hidden;
        self.window.hidden = NO;
        self.isSlim = NO;

        CGFloat yPos = 148.0; // Aligned with iPhone 6 physical volume buttons
        CGFloat fullW = 16.0;
        CGFloat fullH = 148.0;

        if (wasHidden) {
            self.pillBlur.frame = CGRectMake(-20.0, yPos, fullW, fullH);
            self.pillBlur.alpha = 0.0;
        }

        BOOL muted = (clamped <= 0.005f);
        UIColor *iconColor = (clamped > 0.16f) ? [UIColor colorWithWhite:0.15 alpha:0.9] : [UIColor whiteColor];
        self.speakerIcon.image = [PM16Icons speakerIconWithSize:CGSizeMake(12, 12) color:iconColor muted:muted];

        [UIView animateWithDuration:0.24
                              delay:0
             usingSpringWithDamping:0.82
              initialSpringVelocity:0.5
                            options:UIViewAnimationOptionBeginFromCurrentState
                         animations:^{
            self.pillBlur.alpha = 1.0;
            self.pillBlur.frame = CGRectMake(10.0, yPos, fullW, fullH);
            self.pillBlur.layer.cornerRadius = fullW / 2.0;
            CGFloat fillH = fullH * clamped;
            self.fillView.frame = CGRectMake(0, fullH - fillH, fullW, fillH);
            self.speakerIcon.frame = CGRectMake(2, fullH - 18, 12, 12);
            self.speakerIcon.alpha = 1.0;
        } completion:nil];

        [self.slimTimer invalidate];
        self.slimTimer = [NSTimer scheduledTimerWithTimeInterval:0.75 repeats:NO block:^(NSTimer *timer) {
            self.isSlim = YES;
            CGFloat slimW = 8.0;
            [UIView animateWithDuration:0.28 animations:^{
                self.pillBlur.frame = CGRectMake(10.0, yPos, slimW, fullH);
                self.pillBlur.layer.cornerRadius = slimW / 2.0;
                CGFloat fillH = fullH * self.currentVolume;
                self.fillView.frame = CGRectMake(0, fullH - fillH, slimW, fillH);
                self.speakerIcon.alpha = 0.0;
            }];
        }];

        [self.hideTimer invalidate];
        self.hideTimer = [NSTimer scheduledTimerWithTimeInterval:2.1 repeats:NO block:^(NSTimer *timer) {
            [UIView animateWithDuration:0.25 animations:^{
                self.pillBlur.frame = CGRectMake(-18.0, yPos, 8.0, fullH);
                self.pillBlur.alpha = 0.0;
            } completion:^(BOOL finished) {
                if (finished && self.pillBlur.alpha < 0.05) {
                    self.window.hidden = YES;
                }
            }];
        }];
    });
}

@end
