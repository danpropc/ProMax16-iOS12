#import <UIKit/UIKit.h>

@interface PM16VolumeHUD : NSObject

+ (instancetype)sharedInstance;
- (void)showVolume:(float)volume;

@end
