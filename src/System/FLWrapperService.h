#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, FLAppManagementPermissionState) {
    FLAppManagementPermissionPending = 0,
    FLAppManagementPermissionGranted = 1,
    FLAppManagementPermissionDenied  = 2,
};

extern NSNotificationName const FLAppManagementPermissionDidChangeNotification;

/// Manages installation and removal of the native arm64 fl_wrapper via install-lsenv.sh.
@interface FLWrapperService : NSObject

@property (nonatomic, assign) FLAppManagementPermissionState appManagementPermission;

- (NSString *)installerScriptPath;

- (FLAppManagementPermissionState)checkAppManagementPermissionWithProbePaths:(NSArray<NSString *> *)probePaths;
- (void)markPermissionDenied;

- (void)installForAppPath:(NSString *)appPath
               initialFps:(NSInteger)fps
              allowResign:(BOOL)allowResign
               completion:(nullable void (^)(int status, NSString *output))completion;

- (void)uninstallForAppPath:(NSString *)appPath
                 completion:(nullable void (^)(int status, NSString *output))completion;

- (BOOL)isPermissionErrorOutput:(NSString *)output;

@end

NS_ASSUME_NONNULL_END
