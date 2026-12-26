#import "PM16RootListController.h"
#import <Preferences/PSSpecifier.h>
#import <spawn.h>

extern char **environ;

#define PM16_PREFS_PATH @"/var/mobile/Library/Preferences/com.danpropc.promax16.plist"
#define PM16_RELOAD_NOTIFICATION "com.danpropc.promax16/ReloadPrefs"

@implementation PM16RootListController

- (NSArray *)specifiers {
    if (!_specifiers) {
        _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    }
    return _specifiers;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    UIBarButtonItem *respringItem = [[UIBarButtonItem alloc] initWithTitle:@"Respring"
                                                                     style:UIBarButtonItemStylePlain
                                                                    target:self
                                                                    action:@selector(respringDevice)];
    self.navigationItem.rightBarButtonItem = respringItem;
}

- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSDictionary *settings = [NSDictionary dictionaryWithContentsOfFile:PM16_PREFS_PATH];
    NSString *key = [specifier propertyForKey:@"key"];
    if (!key) return [specifier propertyForKey:@"default"];
    return settings[key] ?: [specifier propertyForKey:@"default"];
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    NSMutableDictionary *settings = [NSMutableDictionary dictionaryWithContentsOfFile:PM16_PREFS_PATH] ?: [NSMutableDictionary dictionary];
    NSString *key = [specifier propertyForKey:@"key"];
    if (key) {
        settings[key] = value;
        [settings writeToFile:PM16_PREFS_PATH atomically:YES];
        CFPreferencesSetAppValue((__bridge CFStringRef)key, (__bridge CFPropertyListRef)value, CFSTR("com.danpropc.promax16"));
        CFPreferencesAppSynchronize(CFSTR("com.danpropc.promax16"));
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                             CFSTR(PM16_RELOAD_NOTIFICATION),
                                             NULL,
                                             NULL,
                                             YES);
    }
}

- (void)respringDevice {
    pid_t pid;
    const char *args[] = {"killall", "-9", "SpringBoard", NULL};
    posix_spawn(&pid, "/usr/bin/killall", NULL, NULL, (char *const *)args, environ);
}

- (void)resetPreferences {
    [[NSFileManager defaultManager] removeItemAtPath:PM16_PREFS_PATH error:nil];
    CFPreferencesAppSynchronize(CFSTR("com.danpropc.promax16"));
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         CFSTR(PM16_RELOAD_NOTIFICATION),
                                         NULL,
                                         NULL,
                                         YES);
    [self reloadSpecifiers];
}

- (void)openGitHub {
    NSURL *url = [NSURL URLWithString:@"https://github.com/danpropc/ProMax16-iOS12"];
    [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
}

@end
