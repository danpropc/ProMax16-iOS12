#import "PM16Icons.h"

@implementation PM16Icons

+ (UIImage *)renderSize:(CGSize)size block:(void (^)(CGContextRef ctx, CGRect rect))block {
    UIGraphicsBeginImageContextWithOptions(size, NO, [UIScreen mainScreen].scale);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (ctx && block) {
        block(ctx, CGRectMake(0, 0, size.width, size.height));
    }
    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return img;
}

+ (UIImage *)flashlightIconWithSize:(CGSize)size color:(UIColor *)color active:(BOOL)active {
    return [self renderSize:size block:^(CGContextRef ctx, CGRect r) {
        CGFloat w = r.size.width;
        CGFloat h = r.size.height;
        [color setFill];
        [color setStroke];

        // Top head of flashlight
        UIBezierPath *head = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(w * 0.28, h * 0.16, w * 0.44, h * 0.16) cornerRadius:w * 0.06];
        [head fill];

        // Taper neck
        UIBezierPath *neck = [UIBezierPath bezierPath];
        [neck moveToPoint:CGPointMake(w * 0.30, h * 0.32)];
        [neck addLineToPoint:CGPointMake(w * 0.70, h * 0.32)];
        [neck addLineToPoint:CGPointMake(w * 0.60, h * 0.44)];
        [neck addLineToPoint:CGPointMake(w * 0.40, h * 0.44)];
        [neck closePath];
        [neck fill];

        // Handle
        UIBezierPath *handle = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(w * 0.40, h * 0.43, w * 0.20, h * 0.44) cornerRadius:w * 0.06];
        [handle fill];

        // Small power indicator dot
        CGContextSetBlendMode(ctx, kCGBlendModeClear);
        UIBezierPath *dot = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(w * 0.455, h * 0.54, w * 0.09, w * 0.09)];
        [dot fill];
        CGContextSetBlendMode(ctx, kCGBlendModeNormal);

        if (active) {
            // Subtle light rays above head
            UIBezierPath *rays = [UIBezierPath bezierPath];
            rays.lineWidth = MAX(1.5, w * 0.07);
            rays.lineCapStyle = kCGLineCapRound;
            [rays moveToPoint:CGPointMake(w * 0.50, h * 0.09)];
            [rays addLineToPoint:CGPointMake(w * 0.50, h * 0.03)];
            [rays moveToPoint:CGPointMake(w * 0.34, h * 0.11)];
            [rays addLineToPoint:CGPointMake(w * 0.28, h * 0.05)];
            [rays moveToPoint:CGPointMake(w * 0.66, h * 0.11)];
            [rays addLineToPoint:CGPointMake(w * 0.72, h * 0.05)];
            [rays stroke];
        }
    }];
}

+ (UIImage *)cameraIconWithSize:(CGSize)size color:(UIColor *)color {
    return [self renderSize:size block:^(CGContextRef ctx, CGRect r) {
        CGFloat w = r.size.width;
        CGFloat h = r.size.height;
        [color setFill];

        // Camera body
        UIBezierPath *body = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(w * 0.12, h * 0.28, w * 0.76, h * 0.52) cornerRadius:w * 0.12];
        [body fill];

        // Top viewfinder bump
        UIBezierPath *bump = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(w * 0.34, h * 0.18, w * 0.32, h * 0.16) cornerRadius:w * 0.06];
        [bump fill];

        // Lens cutout
        CGContextSetBlendMode(ctx, kCGBlendModeClear);
        UIBezierPath *outerLens = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(w * 0.33, h * 0.37, w * 0.34, w * 0.34)];
        [outerLens fill];
        CGContextSetBlendMode(ctx, kCGBlendModeNormal);

        // Inner lens circle
        UIBezierPath *innerLens = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(w * 0.40, h * 0.44, w * 0.20, w * 0.20)];
        [innerLens fill];
    }];
}

+ (UIImage *)bellIconWithSize:(CGSize)size color:(UIColor *)color muted:(BOOL)muted {
    return [self renderSize:size block:^(CGContextRef ctx, CGRect r) {
        CGFloat w = r.size.width;
        CGFloat h = r.size.height;
        [color setFill];
        [color setStroke];

        UIBezierPath *bell = [UIBezierPath bezierPath];
        [bell moveToPoint:CGPointMake(w * 0.50, h * 0.14)];
        [bell addCurveToPoint:CGPointMake(w * 0.25, h * 0.48)
                controlPoint1:CGPointMake(w * 0.32, h * 0.14)
                controlPoint2:CGPointMake(w * 0.25, h * 0.30)];
        [bell addLineToPoint:CGPointMake(w * 0.18, h * 0.70)];
        [bell addLineToPoint:CGPointMake(w * 0.82, h * 0.70)];
        [bell addLineToPoint:CGPointMake(w * 0.75, h * 0.48)];
        [bell addCurveToPoint:CGPointMake(w * 0.50, h * 0.14)
                controlPoint1:CGPointMake(w * 0.75, h * 0.30)
                controlPoint2:CGPointMake(w * 0.68, h * 0.14)];
        [bell closePath];
        [bell fill];

        // Clapper
        UIBezierPath *clapper = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(w * 0.41, h * 0.74, w * 0.18, h * 0.14)];
        [clapper fill];

        if (muted) {
            UIBezierPath *slash = [UIBezierPath bezierPath];
            slash.lineWidth = MAX(2.0, w * 0.10);
            slash.lineCapStyle = kCGLineCapRound;
            [slash moveToPoint:CGPointMake(w * 0.18, h * 0.18)];
            [slash addLineToPoint:CGPointMake(w * 0.82, h * 0.82)];
            [slash stroke];
        }
    }];
}

+ (UIImage *)boltIconWithSize:(CGSize)size color:(UIColor *)color {
    return [self renderSize:size block:^(CGContextRef ctx, CGRect r) {
        CGFloat w = r.size.width;
        CGFloat h = r.size.height;
        [color setFill];
        UIBezierPath *bolt = [UIBezierPath bezierPath];
        [bolt moveToPoint:CGPointMake(w * 0.58, h * 0.08)];
        [bolt addLineToPoint:CGPointMake(w * 0.22, h * 0.54)];
        [bolt addLineToPoint:CGPointMake(w * 0.48, h * 0.54)];
        [bolt addLineToPoint:CGPointMake(w * 0.40, h * 0.92)];
        [bolt addLineToPoint:CGPointMake(w * 0.78, h * 0.44)];
        [bolt addLineToPoint:CGPointMake(w * 0.52, h * 0.44)];
        [bolt closePath];
        [bolt fill];
    }];
}

+ (UIImage *)lockIconWithSize:(CGSize)size color:(UIColor *)color unlocked:(BOOL)unlocked {
    return [self renderSize:size block:^(CGContextRef ctx, CGRect r) {
        CGFloat w = r.size.width;
        CGFloat h = r.size.height;
        [color setFill];
        [color setStroke];

        // Shackle
        UIBezierPath *shackle = [UIBezierPath bezierPath];
        shackle.lineWidth = MAX(1.8, w * 0.11);
        shackle.lineCapStyle = kCGLineCapRound;
        if (unlocked) {
            [shackle moveToPoint:CGPointMake(w * 0.32, h * 0.45)];
            [shackle addLineToPoint:CGPointMake(w * 0.32, h * 0.28)];
            [shackle addArcWithCenter:CGPointMake(w * 0.50, h * 0.28) radius:w * 0.18 startAngle:M_PI endAngle:0 clockwise:YES];
        } else {
            [shackle moveToPoint:CGPointMake(w * 0.32, h * 0.48)];
            [shackle addLineToPoint:CGPointMake(w * 0.32, h * 0.30)];
            [shackle addArcWithCenter:CGPointMake(w * 0.50, h * 0.30) radius:w * 0.18 startAngle:M_PI endAngle:0 clockwise:YES];
            [shackle addLineToPoint:CGPointMake(w * 0.68, h * 0.48)];
        }
        [shackle stroke];

        // Body
        UIBezierPath *body = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(w * 0.22, h * 0.46, w * 0.56, h * 0.42) cornerRadius:w * 0.10];
        [body fill];
    }];
}

+ (UIImage *)playIconWithSize:(CGSize)size color:(UIColor *)color {
    return [self renderSize:size block:^(CGContextRef ctx, CGRect r) {
        CGFloat w = r.size.width;
        CGFloat h = r.size.height;
        [color setFill];
        UIBezierPath *p = [UIBezierPath bezierPath];
        [p moveToPoint:CGPointMake(w * 0.26, h * 0.16)];
        [p addLineToPoint:CGPointMake(w * 0.84, h * 0.50)];
        [p addLineToPoint:CGPointMake(w * 0.26, h * 0.84)];
        [p closePath];
        [p fill];
    }];
}

+ (UIImage *)pauseIconWithSize:(CGSize)size color:(UIColor *)color {
    return [self renderSize:size block:^(CGContextRef ctx, CGRect r) {
        CGFloat w = r.size.width;
        CGFloat h = r.size.height;
        [color setFill];
        [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(w * 0.24, h * 0.18, w * 0.18, h * 0.64) cornerRadius:w * 0.05] fill];
        [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(w * 0.58, h * 0.18, w * 0.18, h * 0.64) cornerRadius:w * 0.05] fill];
    }];
}

+ (UIImage *)nextIconWithSize:(CGSize)size color:(UIColor *)color {
    return [self renderSize:size block:^(CGContextRef ctx, CGRect r) {
        CGFloat w = r.size.width;
        CGFloat h = r.size.height;
        [color setFill];
        UIBezierPath *t1 = [UIBezierPath bezierPath];
        [t1 moveToPoint:CGPointMake(w * 0.12, h * 0.22)];
        [t1 addLineToPoint:CGPointMake(w * 0.52, h * 0.50)];
        [t1 addLineToPoint:CGPointMake(w * 0.12, h * 0.78)];
        [t1 closePath];
        [t1 fill];

        UIBezierPath *t2 = [UIBezierPath bezierPath];
        [t2 moveToPoint:CGPointMake(w * 0.50, h * 0.22)];
        [t2 addLineToPoint:CGPointMake(w * 0.90, h * 0.50)];
        [t2 addLineToPoint:CGPointMake(w * 0.50, h * 0.78)];
        [t2 closePath];
        [t2 fill];
    }];
}

+ (UIImage *)prevIconWithSize:(CGSize)size color:(UIColor *)color {
    return [self renderSize:size block:^(CGContextRef ctx, CGRect r) {
        CGFloat w = r.size.width;
        CGFloat h = r.size.height;
        [color setFill];
        UIBezierPath *t1 = [UIBezierPath bezierPath];
        [t1 moveToPoint:CGPointMake(w * 0.88, h * 0.22)];
        [t1 addLineToPoint:CGPointMake(w * 0.48, h * 0.50)];
        [t1 addLineToPoint:CGPointMake(w * 0.88, h * 0.78)];
        [t1 closePath];
        [t1 fill];

        UIBezierPath *t2 = [UIBezierPath bezierPath];
        [t2 moveToPoint:CGPointMake(w * 0.50, h * 0.22)];
        [t2 addLineToPoint:CGPointMake(w * 0.10, h * 0.50)];
        [t2 addLineToPoint:CGPointMake(w * 0.50, h * 0.78)];
        [t2 closePath];
        [t2 fill];
    }];
}

+ (UIImage *)powerIconWithSize:(CGSize)size color:(UIColor *)color {
    return [self renderSize:size block:^(CGContextRef ctx, CGRect r) {
        CGFloat w = r.size.width;
        CGFloat h = r.size.height;
        [color setStroke];
        UIBezierPath *arc = [UIBezierPath bezierPathWithArcCenter:CGPointMake(w * 0.5, h * 0.54)
                                                           radius:w * 0.30
                                                       startAngle:-M_PI_2 + 0.55
                                                         endAngle:3 * M_PI_2 - 0.55
                                                        clockwise:YES];
        arc.lineWidth = MAX(1.8, w * 0.11);
        arc.lineCapStyle = kCGLineCapRound;
        [arc stroke];

        UIBezierPath *line = [UIBezierPath bezierPath];
        line.lineWidth = MAX(1.8, w * 0.11);
        line.lineCapStyle = kCGLineCapRound;
        [line moveToPoint:CGPointMake(w * 0.5, h * 0.14)];
        [line addLineToPoint:CGPointMake(w * 0.5, h * 0.48)];
        [line stroke];
    }];
}

+ (UIImage *)searchIconWithSize:(CGSize)size color:(UIColor *)color {
    return [self renderSize:size block:^(CGContextRef ctx, CGRect r) {
        CGFloat w = r.size.width;
        CGFloat h = r.size.height;
        [color setStroke];
        UIBezierPath *circle = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(w * 0.16, h * 0.16, w * 0.50, h * 0.50)];
        circle.lineWidth = MAX(1.5, w * 0.11);
        [circle stroke];

        UIBezierPath *handle = [UIBezierPath bezierPath];
        handle.lineWidth = MAX(1.5, w * 0.11);
        handle.lineCapStyle = kCGLineCapRound;
        [handle moveToPoint:CGPointMake(w * 0.60, h * 0.60)];
        [handle addLineToPoint:CGPointMake(w * 0.84, h * 0.84)];
        [handle stroke];
    }];
}

+ (UIImage *)speakerIconWithSize:(CGSize)size color:(UIColor *)color muted:(BOOL)muted {
    return [self renderSize:size block:^(CGContextRef ctx, CGRect r) {
        CGFloat w = r.size.width;
        CGFloat h = r.size.height;
        [color setFill];
        [color setStroke];

        UIBezierPath *sp = [UIBezierPath bezierPath];
        [sp moveToPoint:CGPointMake(w * 0.16, h * 0.38)];
        [sp addLineToPoint:CGPointMake(w * 0.34, h * 0.38)];
        [sp addLineToPoint:CGPointMake(w * 0.56, h * 0.20)];
        [sp addLineToPoint:CGPointMake(w * 0.56, h * 0.80)];
        [sp addLineToPoint:CGPointMake(w * 0.34, h * 0.62)];
        [sp addLineToPoint:CGPointMake(w * 0.16, h * 0.62)];
        [sp closePath];
        [sp fill];

        if (muted) {
            UIBezierPath *x = [UIBezierPath bezierPath];
            x.lineWidth = MAX(1.5, w * 0.09);
            x.lineCapStyle = kCGLineCapRound;
            [x moveToPoint:CGPointMake(w * 0.66, h * 0.36)];
            [x addLineToPoint:CGPointMake(w * 0.88, h * 0.64)];
            [x moveToPoint:CGPointMake(w * 0.88, h * 0.36)];
            [x addLineToPoint:CGPointMake(w * 0.66, h * 0.64)];
            [x stroke];
        } else {
            UIBezierPath *wave = [UIBezierPath bezierPathWithArcCenter:CGPointMake(w * 0.58, h * 0.50)
                                                                radius:w * 0.16
                                                            startAngle:-0.7
                                                              endAngle:0.7
                                                             clockwise:YES];
            wave.lineWidth = MAX(1.4, w * 0.08);
            wave.lineCapStyle = kCGLineCapRound;
            [wave stroke];
        }
    }];
}

+ (UIImage *)respringIconWithSize:(CGSize)size color:(UIColor *)color {
    return [self renderSize:size block:^(CGContextRef ctx, CGRect r) {
        CGFloat w = r.size.width;
        CGFloat h = r.size.height;
        [color setStroke];
        UIBezierPath *arc = [UIBezierPath bezierPathWithArcCenter:CGPointMake(w * 0.5, h * 0.5)
                                                           radius:w * 0.30
                                                       startAngle:-M_PI_2
                                                         endAngle:M_PI + 0.4
                                                        clockwise:YES];
        arc.lineWidth = MAX(1.8, w * 0.11);
        arc.lineCapStyle = kCGLineCapRound;
        [arc stroke];
    }];
}

@end
