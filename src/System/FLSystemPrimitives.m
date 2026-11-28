#import "FLSystemPrimitives.h"
#include <sys/sysctl.h>

uint64_t fl_fnv1a_64(const char *s) {
    uint64_t h = 14695981039346656037ULL;
    if (!s) return h;
    while (*s) {
        h ^= (uint8_t)(*s++);
        h *= 1099511628211ULL;
    }
    return h;
}

NSString *fl_config_hash(NSString *appPath) {
    NSString *norm = [appPath stringByStandardizingPath];
    uint64_t h = fl_fnv1a_64([norm UTF8String]);
    return [NSString stringWithFormat:@"%016llx", (unsigned long long)h];
}

NSString *fl_run_cmd(NSString *launchPath,
                     NSArray<NSString *> *args,
                     NSDictionary<NSString *, NSString *> *extraEnv,
                     int *outStatus) {
    NSTask *task = [[NSTask alloc] init];
    task.executableURL = [NSURL fileURLWithPath:launchPath];
    task.arguments = args ?: @[];
    if (extraEnv) {
        NSMutableDictionary *env = [[[NSProcessInfo processInfo] environment] mutableCopy];
        [env addEntriesFromDictionary:extraEnv];
        task.environment = env;
    }
    NSPipe *pipe = [NSPipe pipe];
    task.standardOutput = pipe;
    task.standardError = pipe;

    NSError *err = nil;
    if (![task launchAndReturnError:&err]) {
        if (outStatus) *outStatus = -1;
        return err.localizedDescription ?: @"";
    }
    NSData *data = [[pipe fileHandleForReading] readDataToEndOfFile];
    [task waitUntilExit];
    if (outStatus) *outStatus = task.terminationStatus;
    return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"";
}

BOOL fl_is_apple_silicon(void) {
#if defined(__aarch64__) || defined(__arm64__)
    return YES;
#else
    return NO;
#endif
}

NSString *fl_chip_marketing_name(void) {
    char buf[128] = {0};
    size_t len = sizeof(buf);
    if (sysctlbyname("machdep.cpu.brand_string", buf, &len, NULL, 0) == 0 && buf[0] != '\0') {
        return [NSString stringWithUTF8String:buf] ?: @"Mac";
    }
    return @"Mac";
}
