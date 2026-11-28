#import "FLWrapperService.h"
#import "FLSystemPrimitives.h"

@implementation FLWrapperService

- (NSString *)installerScriptPath {
    NSString *bundled = [[[NSBundle mainBundle] resourcePath]
                         stringByAppendingPathComponent:@"install-lsenv.sh"];
    if ([[NSFileManager defaultManager] isExecutableFileAtPath:bundled]) {
        return bundled;
    }
    return [[[[[NSBundle mainBundle] bundlePath]
              stringByDeletingLastPathComponent]
             stringByDeletingLastPathComponent]
            stringByAppendingPathComponent:@"scripts/install-lsenv.sh"];
}

- (void)runInstallerAsync:(NSArray<NSString *> *)args
                 extraEnv:(NSDictionary<NSString *, NSString *> *)extraEnv
               completion:(void (^)(int status, NSString *output))completion {
    NSString *script = [self installerScriptPath];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        int rc = 0;
        NSString *out = fl_run_cmd(script, args, extraEnv, &rc);
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(rc, out);
            });
        }
    });
}

- (void)installForAppPath:(NSString *)appPath
               initialFps:(NSInteger)fps
              allowResign:(BOOL)allowResign
               completion:(void (^)(int status, NSString *output))completion {
    NSString *fpsStr = [NSString stringWithFormat:@"%ld", (long)MAX(0, fps)];
    NSDictionary *env = allowResign ? @{@"FRAMELIMITER_RESIGN": @"1"} : nil;
    [self runInstallerAsync:@[@"install", appPath, fpsStr] extraEnv:env completion:completion];
}

- (void)uninstallForAppPath:(NSString *)appPath
                 completion:(void (^)(int status, NSString *output))completion {
    [self runInstallerAsync:@[@"uninstall", appPath] extraEnv:nil completion:completion];
}

- (BOOL)isPermissionErrorOutput:(NSString *)output {
    return [output containsString:@"Operation not permitted"];
}

@end
