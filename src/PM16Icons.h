#import <UIKit/UIKit.h>

@interface PM16Icons : NSObject

+ (UIImage *)flashlightIconWithSize:(CGSize)size color:(UIColor *)color active:(BOOL)active;
+ (UIImage *)cameraIconWithSize:(CGSize)size color:(UIColor *)color;
+ (UIImage *)bellIconWithSize:(CGSize)size color:(UIColor *)color muted:(BOOL)muted;
+ (UIImage *)boltIconWithSize:(CGSize)size color:(UIColor *)color;
+ (UIImage *)lockIconWithSize:(CGSize)size color:(UIColor *)color unlocked:(BOOL)unlocked;
+ (UIImage *)playIconWithSize:(CGSize)size color:(UIColor *)color;
+ (UIImage *)pauseIconWithSize:(CGSize)size color:(UIColor *)color;
+ (UIImage *)nextIconWithSize:(CGSize)size color:(UIColor *)color;
+ (UIImage *)prevIconWithSize:(CGSize)size color:(UIColor *)color;
+ (UIImage *)powerIconWithSize:(CGSize)size color:(UIColor *)color;
+ (UIImage *)searchIconWithSize:(CGSize)size color:(UIColor *)color;
+ (UIImage *)speakerIconWithSize:(CGSize)size color:(UIColor *)color muted:(BOOL)muted;
+ (UIImage *)respringIconWithSize:(CGSize)size color:(UIColor *)color;

@end
