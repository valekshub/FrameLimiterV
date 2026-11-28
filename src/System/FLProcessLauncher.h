#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Launches games (via Steam URI or NSWorkspace), focuses running apps, and opens macOS settings/paths.
@interface FLProcessLauncher : NSObject

- (void)launchGameAtPath:(NSString *)appPath steamAppId:(nullable NSString *)steamAppId;
- (BOOL)focusProcessWithPID:(pid_t)pid;
- (BOOL)isProcessAlive:(pid_t)pid;

- (void)openAccessibilitySettings;
- (void)openAppManagementSettings;
- (void)openDirectoryInFinder:(NSString *)path;
- (void)openFileInDefaultApp:(NSString *)path;

@end

NS_ASSUME_NONNULL_END
