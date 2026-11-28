#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Manages installation and removal of the native arm64 fl_wrapper via install-lsenv.sh.
@interface FLWrapperService : NSObject

- (NSString *)installerScriptPath;

- (void)installForAppPath:(NSString *)appPath
               initialFps:(NSInteger)fps
              allowResign:(BOOL)allowResign
               completion:(nullable void (^)(int status, NSString *output))completion;

- (void)uninstallForAppPath:(NSString *)appPath
                 completion:(nullable void (^)(int status, NSString *output))completion;

- (BOOL)isPermissionErrorOutput:(NSString *)output;

@end

NS_ASSUME_NONNULL_END
