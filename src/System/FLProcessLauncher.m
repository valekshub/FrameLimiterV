#import "FLProcessLauncher.h"
#import <AppKit/AppKit.h>
#include <signal.h>

@implementation FLProcessLauncher

- (void)launchGameAtPath:(NSString *)appPath steamAppId:(nullable NSString *)steamAppId {
    if (steamAppId.length > 0) {
        NSURL *steamURL = [NSURL URLWithString:[NSString stringWithFormat:@"steam://run/%@", steamAppId]];
        if (steamURL) {
            [[NSWorkspace sharedWorkspace] openURL:steamURL];
            return;
        }
    }
    NSURL *appURL = [NSURL fileURLWithPath:appPath];
    NSWorkspaceOpenConfiguration *cfg = [NSWorkspaceOpenConfiguration configuration];
    [[NSWorkspace sharedWorkspace] openApplicationAtURL:appURL configuration:cfg completionHandler:nil];
}

- (BOOL)focusProcessWithPID:(pid_t)pid {
    if (pid <= 0) return NO;
    NSRunningApplication *app = [NSRunningApplication runningApplicationWithProcessIdentifier:pid];
    if (!app) return NO;
    return [app activateWithOptions:0];
}

- (BOOL)isProcessAlive:(pid_t)pid {
    if (pid <= 0) return NO;
    return (kill(pid, 0) == 0);
}

- (void)openAccessibilitySettings {
    NSURL *u = [NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"];
    if (u) [[NSWorkspace sharedWorkspace] openURL:u];
}

- (void)openAppManagementSettings {
    NSURL *u = [NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_AppManagement"];
    if (u) [[NSWorkspace sharedWorkspace] openURL:u];
}

- (void)openDirectoryInFinder:(NSString *)path {
    if (!path.length) return;
    [[NSWorkspace sharedWorkspace] selectFile:nil inFileViewerRootedAtPath:path];
}

- (void)openFileInDefaultApp:(NSString *)path {
    if (!path.length) return;
    [[NSWorkspace sharedWorkspace] openURL:[NSURL fileURLWithPath:path]];
}

@end
