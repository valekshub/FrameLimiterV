#import "FLBundleInspector.h"
#import "FLSystemPrimitives.h"
#include <fcntl.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

static BOOL fl_buffer_contains_ci(const uint8_t *hay, size_t hayLen, const char *needle, size_t needleLen) {
    if (!hay || !needle || needleLen == 0 || hayLen < needleLen) return NO;
    size_t limit = hayLen - needleLen;
    for (size_t i = 0; i <= limit; i++) {
        size_t j = 0;
        for (; j < needleLen; j++) {
            uint8_t c = hay[i + j];
            if (c >= 'A' && c <= 'Z') c = (uint8_t)(c + ('a' - 'A'));
            if (c != (uint8_t)needle[j]) break;
        }
        if (j == needleLen) return YES;
    }
    return NO;
}

@implementation FLBundleInspectionResult

- (instancetype)init {
    self = [super init];
    if (self) {
        _appPath = @"";
        _name = @"";
        _steamAppId = @"";
        _api = @"Metal";
        _arch = @"arm64";
        _signStatus = @"ok";
    }
    return self;
}

@end

@implementation FLBundleInspector

- (nullable NSString *)executablePathForApp:(NSString *)appPath {
    NSString *plistPath = [appPath stringByAppendingPathComponent:@"Contents/Info.plist"];
    NSDictionary *plist = [NSDictionary dictionaryWithContentsOfFile:plistPath];
    NSString *exe = plist[@"CFBundleExecutable"];
    if (![exe isKindOfClass:[NSString class]] || exe.length == 0) return nil;
    return [[appPath stringByAppendingPathComponent:@"Contents/MacOS"] stringByAppendingPathComponent:exe];
}

- (BOOL)isWrapperAtExecutablePath:(NSString *)exePath {
    if (!exePath.length) return NO;
    const char *cpath = exePath.fileSystemRepresentation;
    if (!cpath) return NO;

    struct stat st;
    if (stat(cpath, &st) != 0 || !S_ISREG(st.st_mode)) return NO;
    // fl_wrapper is ~35-60 KB; real game binaries are typically multi-MB.
    // Checking up to 512 KB avoids spawning grep or reading huge binaries.
    static const off_t kMaxWrapperBytes = 512 * 1024;
    if (st.st_size <= 0 || st.st_size > kMaxWrapperBytes) return NO;

    int fd = open(cpath, O_RDONLY);
    if (fd < 0) return NO;

    size_t cap = (size_t)st.st_size;
    uint8_t *buf = (uint8_t *)malloc(cap);
    if (!buf) {
        close(fd);
        return NO;
    }

    size_t total = 0;
    while (total < cap) {
        ssize_t n = read(fd, buf + total, cap - total);
        if (n <= 0) break;
        total += (size_t)n;
    }
    close(fd);

    static const char kWrapperMarker[] = "FRAMELIMITER_WRAPPER_";
    BOOL found = (total >= sizeof(kWrapperMarker) - 1 &&
                  memmem(buf, total, kWrapperMarker, sizeof(kWrapperMarker) - 1) != NULL);
    if (!found) {
        static const char kLegacyNeedle[] = "framelimiter";
        found = fl_buffer_contains_ci(buf, total, kLegacyNeedle, sizeof(kLegacyNeedle) - 1);
    }
    free(buf);
    return found;
}

- (NSString *)detectSteamAppIdForAppPath:(NSString *)appPath {
    NSString *norm = [appPath stringByStandardizingPath];
    NSRange r = [norm rangeOfString:@"/steamapps/common/" options:NSCaseInsensitiveSearch];
    if (r.location == NSNotFound) return @"";

    NSString *steamAppsDir = [norm substringToIndex:r.location + 10];
    NSString *afterCommon = [norm substringFromIndex:NSMaxRange(r)];
    NSArray<NSString *> *parts = [afterCommon pathComponents];
    if (parts.count == 0) return @"";
    NSString *installDir = parts[0];

    NSFileManager *fm = [NSFileManager defaultManager];
    NSArray<NSString *> *files = [fm contentsOfDirectoryAtPath:steamAppsDir error:nil];
    NSRegularExpression *dirRx = [NSRegularExpression regularExpressionWithPattern:@"\"installdir\"\\s+\"([^\"]+)\""
                                                                           options:0 error:nil];
    NSRegularExpression *idRx  = [NSRegularExpression regularExpressionWithPattern:@"\"appid\"\\s+\"([0-9]+)\""
                                                                           options:0 error:nil];

    for (NSString *fname in files) {
        if (![fname hasPrefix:@"appmanifest_"] || ![fname hasSuffix:@".acf"]) continue;
        NSString *full = [steamAppsDir stringByAppendingPathComponent:fname];
        NSString *acf = [NSString stringWithContentsOfFile:full encoding:NSUTF8StringEncoding error:nil];
        if (!acf.length) continue;

        NSTextCheckingResult *dm = [dirRx firstMatchInString:acf options:0 range:NSMakeRange(0, acf.length)];
        if (dm && dm.numberOfRanges > 1) {
            NSString *acfDir = [acf substringWithRange:[dm rangeAtIndex:1]];
            if ([acfDir caseInsensitiveCompare:installDir] == NSOrderedSame) {
                NSTextCheckingResult *im = [idRx firstMatchInString:acf options:0 range:NSMakeRange(0, acf.length)];
                if (im && im.numberOfRanges > 1) {
                    return [acf substringWithRange:[im rangeAtIndex:1]];
                }
            }
        }
    }
    return @"";
}

- (BOOL)isAuxiliaryAppName:(NSString *)appName {
    NSString *low = [appName lowercaseString];
    NSArray<NSString *> *badTokens = @[
        @"helper", @"crash", @"updater", @"uninstal", @"reporter",
        @"webhelper", @"agent", @"plugin", @"daemon", @"bootstrap"
    ];
    for (NSString *tok in badTokens) {
        if ([low containsString:tok]) return YES;
    }
    return NO;
}

- (FLBundleInspectionResult *)inspectAppBundle:(NSString *)appPath {
    NSString *norm = [appPath stringByStandardizingPath];
    FLBundleInspectionResult *res = [[FLBundleInspectionResult alloc] init];
    res.appPath = norm;

    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm fileExistsAtPath:norm]) {
        res.missingOnDisk = YES;
        res.wrapperPresent = NO;
        return res;
    }
    res.missingOnDisk = NO;
    res.steamAppId = [self detectSteamAppIdForAppPath:norm];

    NSString *plistPath = [norm stringByAppendingPathComponent:@"Contents/Info.plist"];
    NSDictionary *plist = [NSDictionary dictionaryWithContentsOfFile:plistPath];
    NSString *displayName = plist[@"CFBundleDisplayName"] ?: plist[@"CFBundleName"];
    if (![displayName isKindOfClass:[NSString class]] || displayName.length == 0) {
        displayName = [[norm lastPathComponent] stringByDeletingPathExtension];
    }
    res.name = displayName ?: @"";

    NSString *exePath = [self executablePathForApp:norm];
    if (!exePath || ![fm fileExistsAtPath:exePath]) {
        res.wrapperPresent = NO;
        res.validMachO = NO;
        return res;
    }

    BOOL wrapped = [self isWrapperAtExecutablePath:exePath];
    NSString *realPath = [exePath stringByAppendingString:@".real"];
    NSString *targetBin = (wrapped && [fm fileExistsAtPath:realPath]) ? realPath : exePath;

    res.wrapperPresent = wrapped;

    NSString *fileOut = fl_run_cmd(@"/usr/bin/file", @[targetBin], nil, NULL);
    res.validMachO = [fileOut containsString:@"Mach-O"];
    BOOL hasArm64 = [fileOut containsString:@"arm64"];
    BOOL hasX86 = [fileOut containsString:@"x86_64"];
    if (hasArm64 && hasX86) {
        res.arch = @"universal";
    } else if (hasArm64) {
        res.arch = @"arm64";
    } else if (hasX86) {
        res.arch = @"x86_64";
    } else {
        res.arch = @"unknown";
    }

    NSString *otoolL = fl_run_cmd(@"/usr/bin/otool", @[@"-L", targetBin], nil, NULL);
    if ([otoolL containsString:@"Metal.framework"] || [otoolL containsString:@"MoltenVK"]) {
        res.api = @"Metal";
    } else if ([otoolL containsString:@"OpenGL.framework"]) {
        res.api = @"OpenGL";
    } else {
        res.api = @"Metal";
    }

    NSString *otoolLoad = fl_run_cmd(@"/usr/bin/otool", @[@"-l", targetBin], nil, NULL);
    if ([otoolLoad containsString:@"__RESTRICT"]) {
        res.signStatus = @"restricted";
    } else {
        NSString *cs = fl_run_cmd(@"/usr/bin/codesign", @[@"-d", @"--verbose=2", targetBin], nil, NULL);
        BOOL hasRuntime = ([cs rangeOfString:@"flags=[^ ]*runtime" options:NSRegularExpressionSearch].location != NSNotFound);
        if (!hasRuntime) {
            res.signStatus = @"ok";
        } else {
            NSString *ent = fl_run_cmd(@"/usr/bin/codesign", @[@"-d", @"--entitlements", @"-", @"--xml", targetBin], nil, NULL);
            BOOL allowDyld = [ent containsString:@"com.apple.security.cs.allow-dyld-environment-variables"];
            BOOL disableLib = [ent containsString:@"com.apple.security.cs.disable-library-validation"];
            res.signStatus = (allowDyld && disableLib) ? @"ok" : @"hardened";
        }
    }

    return res;
}

- (void)inspectAppBundleAsync:(NSString *)appPath
                   completion:(void (^)(FLBundleInspectionResult *result))completion {
    NSString *pathCopy = [appPath copy];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        FLBundleInspectionResult *res = [self inspectAppBundle:pathCopy];
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(res);
            });
        }
    });
}

- (NSArray<NSString *> *)findAppBundlesInPath:(NSString *)path {
    NSString *norm = [path stringByStandardizingPath];
    NSFileManager *fm = [NSFileManager defaultManager];

    if ([[norm pathExtension] isEqualToString:@"app"]) {
        NSString *exe = [self executablePathForApp:norm];
        if (exe && [fm fileExistsAtPath:exe]) {
            NSString *fileOut = fl_run_cmd(@"/usr/bin/file", @[exe], nil, NULL);
            if ([fileOut containsString:@"Mach-O"]) {
                return @[norm];
            }
            // Steam shortcut shim (e.g. ~/Applications/Game.app/Contents/MacOS/run.sh)
            NSString *script = [NSString stringWithContentsOfFile:exe encoding:NSUTF8StringEncoding error:nil];
            if (script.length > 0) {
                NSRegularExpression *rx = [NSRegularExpression regularExpressionWithPattern:@"steam://run(?:gameid)?/([0-9]+)"
                                                                                    options:0 error:nil];
                NSTextCheckingResult *m = [rx firstMatchInString:script options:0 range:NSMakeRange(0, script.length)];
                if (m && m.numberOfRanges > 1) {
                    NSString *appId = [script substringWithRange:[m rangeAtIndex:1]];
                    for (NSString *steamApps in [self allSteamAppsDirectories]) {
                        NSString *manifestPath = [steamApps stringByAppendingPathComponent:
                                                  [NSString stringWithFormat:@"appmanifest_%@.acf", appId]];
                        NSString *acf = [NSString stringWithContentsOfFile:manifestPath encoding:NSUTF8StringEncoding error:nil];
                        if (acf.length > 0) {
                            NSRegularExpression *dirRx = [NSRegularExpression regularExpressionWithPattern:@"\"installdir\"\\s+\"([^\"]+)\""
                                                                                                   options:0 error:nil];
                            NSTextCheckingResult *dm = [dirRx firstMatchInString:acf options:0 range:NSMakeRange(0, acf.length)];
                            if (dm && dm.numberOfRanges > 1) {
                                NSString *installDir = [acf substringWithRange:[dm rangeAtIndex:1]];
                                NSString *gameFolder = [[steamApps stringByAppendingPathComponent:@"common"]
                                                        stringByAppendingPathComponent:installDir];
                                if ([fm fileExistsAtPath:gameFolder]) {
                                    return [self findAppBundlesInPath:gameFolder];
                                }
                            }
                        }
                    }
                }
            }
        }
        return @[];
    }

    NSMutableArray<NSString *> *primary = [NSMutableArray array];
    NSMutableArray<NSString *> *fallback = [NSMutableArray array];

    NSDirectoryEnumerator *en = [fm enumeratorAtURL:[NSURL fileURLWithPath:norm]
                         includingPropertiesForKeys:@[NSURLIsDirectoryKey]
                                            options:NSDirectoryEnumerationSkipsHiddenFiles
                                       errorHandler:nil];
    for (NSURL *url in en) {
        NSString *p = url.path;
        NSString *rel = [p substringFromIndex:norm.length];
        NSUInteger depth = [[rel componentsSeparatedByString:@"/"] count];
        if (depth > 4) {
            [en skipDescendants];
            continue;
        }
        if ([[p pathExtension] isEqualToString:@"app"]) {
            [en skipDescendants];
            NSString *exe = [self executablePathForApp:p];
            if (exe && [fm fileExistsAtPath:exe]) {
                NSString *fileOut = fl_run_cmd(@"/usr/bin/file", @[exe], nil, NULL);
                if ([fileOut containsString:@"Mach-O"]) {
                    if ([self isAuxiliaryAppName:[p lastPathComponent]]) {
                        [fallback addObject:p];
                    } else {
                        [primary addObject:p];
                    }
                }
            }
        }
    }
    return (primary.count > 0) ? primary : fallback;
}

- (NSArray<NSString *> *)allSteamAppsDirectories {
    NSMutableOrderedSet<NSString *> *dirs = [NSMutableOrderedSet orderedSet];
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *defaultSteamApps = [[NSHomeDirectory() stringByAppendingPathComponent:
                                   @"Library/Application Support/Steam/steamapps"] stringByStandardizingPath];
    if ([fm fileExistsAtPath:defaultSteamApps]) {
        [dirs addObject:defaultSteamApps];
    }

    NSString *vdfPath = [defaultSteamApps stringByAppendingPathComponent:@"libraryfolders.vdf"];
    NSString *vdf = [NSString stringWithContentsOfFile:vdfPath encoding:NSUTF8StringEncoding error:nil];
    if (vdf.length > 0) {
        NSRegularExpression *pathRx = [NSRegularExpression regularExpressionWithPattern:@"\"path\"\\s+\"([^\"]+)\""
                                                                                options:0 error:nil];
        NSArray<NSTextCheckingResult *> *matches = [pathRx matchesInString:vdf options:0 range:NSMakeRange(0, vdf.length)];
        for (NSTextCheckingResult *m in matches) {
            if (m.numberOfRanges <= 1) continue;
            NSString *rawPath = [vdf substringWithRange:[m rangeAtIndex:1]];
            NSString *unescaped = [rawPath stringByReplacingOccurrencesOfString:@"\\\\" withString:@"\\"];
            NSString *candidate = [[unescaped stringByAppendingPathComponent:@"steamapps"] stringByStandardizingPath];
            BOOL isDir = NO;
            if ([fm fileExistsAtPath:candidate isDirectory:&isDir] && isDir) {
                [dirs addObject:candidate];
            }
        }
    }
    return [dirs array];
}

- (void)scanSteamLibraryArm64ExcludingPaths:(NSSet<NSString *> *)existingPaths
                                 completion:(void (^)(NSArray<FLBundleInspectionResult *> *candidates))completion {
    NSSet<NSString *> *known = existingPaths ? [existingPaths copy] : [NSSet set];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSMutableArray<FLBundleInspectionResult *> *results = [NSMutableArray array];
        NSMutableSet<NSString *> *seen = [NSMutableSet set];
        NSFileManager *fm = [NSFileManager defaultManager];

        for (NSString *steamApps in [self allSteamAppsDirectories]) {
            NSString *steamCommon = [steamApps stringByAppendingPathComponent:@"common"];
            NSArray<NSString *> *folders = [fm contentsOfDirectoryAtPath:steamCommon error:nil];

            for (NSString *folder in folders) {
                if ([folder hasPrefix:@"."]) continue;
                NSString *fullFolder = [steamCommon stringByAppendingPathComponent:folder];
                BOOL isDir = NO;
                if (![fm fileExistsAtPath:fullFolder isDirectory:&isDir] || !isDir) continue;

                NSArray<NSString *> *apps = [self findAppBundlesInPath:fullFolder];
                for (NSString *appPath in apps) {
                    NSString *norm = [appPath stringByStandardizingPath];
                    if ([known containsObject:norm] || [seen containsObject:norm]) continue;
                    [seen addObject:norm];
                    FLBundleInspectionResult *r = [self inspectAppBundle:norm];
                    BOOL supportedArch = ([r.arch isEqualToString:@"arm64"] ||
                                          [r.arch isEqualToString:@"x86_64"] ||
                                          [r.arch isEqualToString:@"universal"]);
                    if (r.validMachO && supportedArch && ![r.signStatus isEqualToString:@"restricted"]) {
                        [results addObject:r];
                    }
                }
            }
        }

        [results sortUsingComparator:^NSComparisonResult(FLBundleInspectionResult *a, FLBundleInspectionResult *b) {
            return [a.name localizedCaseInsensitiveCompare:b.name];
        }];

        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(results);
            });
        }
    });
}

@end
