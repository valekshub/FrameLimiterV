#import "FLWrapperService.h"
#import "FLSystemPrimitives.h"
#import <errno.h>

NSNotificationName const FLAppManagementPermissionDidChangeNotification = @"FLAppManagementPermissionDidChangeNotification";

@implementation FLWrapperService

- (void)setAppManagementPermissionAndNotify:(FLAppManagementPermissionState)state {
    BOOL changed = (_appManagementPermission != state);
    _appManagementPermission = state;
    if (changed) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [[NSNotificationCenter defaultCenter] postNotificationName:FLAppManagementPermissionDidChangeNotification object:self];
        });
    }
}

- (void)markPermissionDenied {
    [self setAppManagementPermissionAndNotify:FLAppManagementPermissionDenied];
}

- (FLAppManagementPermissionState)checkAppManagementPermissionWithProbePaths:(NSArray<NSString *> *)probePaths {
    NSMutableArray<NSString *> *candidates = [NSMutableArray arrayWithArray:probePaths ?: @[]];
    [candidates addObject:@"/Applications/Steam.app"];

    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *target = nil;
    for (NSString *p in candidates) {
        if (p.length == 0) continue;
        NSString *macOSDir = [p stringByAppendingPathComponent:@"Contents/MacOS"];
        if ([fm fileExistsAtPath:macOSDir]) {
            target = macOSDir;
            break;
        }
        if ([fm fileExistsAtPath:p]) {
            target = p;
            break;
        }
    }
    if (!target) {
        [self setAppManagementPermissionAndNotify:FLAppManagementPermissionPending];
        return FLAppManagementPermissionPending;
    }

    NSError *attrErr = nil;
    NSDictionary *attrs = [fm attributesOfItemAtPath:target error:&attrErr];
    NSDate *origDate = attrs[NSFileModificationDate];
    if (!origDate) {
        return _appManagementPermission;
    }

    NSError *writeErr = nil;
    BOOL ok = [fm setAttributes:@{NSFileModificationDate: origDate} ofItemAtPath:target error:&writeErr];
    if (ok) {
        [self setAppManagementPermissionAndNotify:FLAppManagementPermissionGranted];
        return FLAppManagementPermissionGranted;
    }

    BOOL isPerm = (writeErr.code == NSFileWriteNoPermissionError) ||
                  ([writeErr.domain isEqualToString:NSPOSIXErrorDomain] && writeErr.code == EPERM) ||
                  ([writeErr.localizedDescription containsString:@"Operation not permitted"]);
    if (isPerm) {
        [self setAppManagementPermissionAndNotify:FLAppManagementPermissionDenied];
        return FLAppManagementPermissionDenied;
    }
    return _appManagementPermission;
}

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
        NSTask *task = [[NSTask alloc] init];
        task.executableURL = [NSURL fileURLWithPath:script];
        task.arguments = args ?: @[];
        if (extraEnv.count > 0) {
            NSMutableDictionary *env = [NSMutableDictionary dictionaryWithDictionary:NSProcessInfo.processInfo.environment];
            [env addEntriesFromDictionary:extraEnv];
            task.environment = env;
        }
        NSPipe *pipe = [NSPipe pipe];
        task.standardOutput = pipe;
        task.standardError = pipe;

        dispatch_semaphore_t done = dispatch_semaphore_create(0);
        task.terminationHandler = ^(NSTask *t) {
            (void)t;
            dispatch_semaphore_signal(done);
        };

        NSError *launchErr = nil;
        int rc = -1;
        NSString *out = @"";
        if (![task launchAndReturnError:&launchErr]) {
            out = launchErr.localizedDescription ?: @"Failed to launch installer";
        } else {
            long waitRes = dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 20 * NSEC_PER_SEC));
            if (waitRes != 0) {
                [task terminate];
                rc = -1;
                out = @"Timeout after 20s waiting for installer";
            } else {
                rc = task.terminationStatus;
                NSData *data = [[pipe fileHandleForReading] readDataToEndOfFile];
                out = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"";
            }
        }

        if (rc != 0 && [self isPermissionErrorOutput:out]) {
            [self markPermissionDenied];
        } else if (rc == 0 && args.count >= 2 && args[1].length > 0) {
            [self setAppManagementPermissionAndNotify:FLAppManagementPermissionGranted];
            NSString *appToRegister = args[1];
            dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
                int lsRc = 0;
                fl_run_cmd(@"/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister",
                           @[@"-f", appToRegister], nil, &lsRc);
            });
        }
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
