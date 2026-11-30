#import "FLGameStore.h"
#import "FLSystemPrimitives.h"
#include <libproc.h>
#include <signal.h>
#include <sys/stat.h>
#include <time.h>

static NSString *fl_canonical_app_bundle_path(NSString *rawPath) {
    if (!rawPath.length) return @"";
    NSString *std = [rawPath stringByStandardizingPath];
    NSRange appRange = [std rangeOfString:@".app/" options:NSCaseInsensitiveSearch];
    if (appRange.location != NSNotFound) {
        std = [std substringToIndex:appRange.location + 4];
    } else if ([[std pathExtension] caseInsensitiveCompare:@"app"] != NSOrderedSame) {
        NSString *cur = std;
        while (cur.length > 1) {
            if ([[cur pathExtension] caseInsensitiveCompare:@"app"] == NSOrderedSame) {
                std = cur;
                break;
            }
            NSString *parent = [cur stringByDeletingLastPathComponent];
            if ([parent isEqualToString:cur]) break;
            cur = parent;
        }
    }
    return [std stringByStandardizingPath];
}

static BOOL fl_is_pid_matching_app(int pid, NSString *appPath) {
    if (pid <= 0 || kill(pid, 0) != 0) return NO;
    NSString *expectedBundle = fl_canonical_app_bundle_path(appPath);
    if (!expectedBundle.length) return NO;

    NSRunningApplication *app = [NSRunningApplication runningApplicationWithProcessIdentifier:pid];
    if (app) {
        NSString *cand = app.bundleURL.path ?: app.executableURL.path;
        if (cand.length) {
            return [fl_canonical_app_bundle_path(cand) isEqualToString:expectedBundle];
        }
    }

    char pbuf[PROC_PIDPATHINFO_MAXSIZE];
    int len = proc_pidpath(pid, pbuf, sizeof(pbuf));
    if (len > 0) {
        NSString *procPath = [[NSString alloc] initWithBytes:pbuf length:(NSUInteger)len encoding:NSUTF8StringEncoding];
        NSString *procBundle = fl_canonical_app_bundle_path(procPath);
        if (procBundle.length) {
            return [procBundle isEqualToString:expectedBundle];
        }
    }
    return NO;
}

static BOOL fl_is_live_status_valid(FLLiveStatus *st, long ts, long now) {
    if (!st || st.pid <= 0 || kill(st.pid, 0) != 0) return NO;
    if ((now - ts) <= 4) return YES;
    return fl_is_pid_matching_app(st.pid, st.appPath);
}

@interface FLGameStore ()
@property (nonatomic, strong, readwrite) FLBundleInspector *inspector;
@property (nonatomic, strong, readwrite) FLWrapperService *wrapperService;
@property (nonatomic, strong, readwrite) FLIconCache *iconCache;
@property (nonatomic, assign) BOOL hasStatusStat;
@property (nonatomic, assign) time_t lastStatusMtimeSec;
@property (nonatomic, assign) long lastStatusMtimeNsec;
@property (nonatomic, assign) off_t lastStatusSize;
@property (nonatomic, assign) long lastStatusParsedTs;
@property (nonatomic, strong, nullable) FLLiveStatus *cachedLiveStatus;
@end

@implementation FLGameStore

- (instancetype)init {
    self = [super init];
    if (self) {
        _games = [NSMutableArray array];
        _settings = [[FLAppSettings alloc] init];
        _inspector = [[FLBundleInspector alloc] init];
        _wrapperService = [[FLWrapperService alloc] init];
        _iconCache = [[FLIconCache alloc] init];
    }
    return self;
}

- (NSString *)baseDir {
    return [NSHomeDirectory() stringByAppendingPathComponent:@".framelimiter"];
}

- (NSString *)gamesJsonPath {
    return [[self baseDir] stringByAppendingPathComponent:@"games.json"];
}

- (NSString *)settingsJsonPath {
    return [[self baseDir] stringByAppendingPathComponent:@"settings.json"];
}

- (NSString *)configsDir {
    return [[self baseDir] stringByAppendingPathComponent:@"configs"];
}

- (NSString *)logFilePath {
    return [NSHomeDirectory() stringByAppendingPathComponent:@".framelimiter.log"];
}

- (NSString *)installerScriptPath {
    return [self.wrapperService installerScriptPath];
}

- (void)loadSettings {
    NSData *data = [NSData dataWithContentsOfFile:[self settingsJsonPath]];
    if (!data) {
        self.settings = [[FLAppSettings alloc] init];
        return;
    }
    id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if ([obj isKindOfClass:[NSDictionary class]]) {
        self.settings = [FLAppSettings fromDictionary:obj];
    } else {
        self.settings = [[FLAppSettings alloc] init];
    }
}

- (void)saveSettings {
    NSFileManager *fm = [NSFileManager defaultManager];
    [fm createDirectoryAtPath:[self baseDir] withIntermediateDirectories:YES attributes:nil error:nil];
    NSData *data = [NSJSONSerialization dataWithJSONObject:[self.settings toDictionary]
                                                   options:NSJSONWritingPrettyPrinted
                                                     error:nil];
    if (data) {
        [data writeToFile:[self settingsJsonPath] atomically:YES];
    }
}

- (void)load {
    [self loadSettings];
    [self.games removeAllObjects];
    NSData *data = [NSData dataWithContentsOfFile:[self gamesJsonPath]];
    if (!data) return;
    id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (![obj isKindOfClass:[NSArray class]]) return;
    for (id item in (NSArray *)obj) {
        if ([item isKindOfClass:[NSDictionary class]]) {
            FLGameEntry *g = [FLGameEntry fromDictionary:item];
            if (g.appPath.length > 0) {
                [self.games addObject:g];
            }
        }
    }
    BOOL updatedIds = NO;
    for (FLGameEntry *g in self.games) {
        if (g.steamAppId.length == 0) {
            NSString *foundId = [self.inspector detectSteamAppIdForAppPath:g.appPath];
            if (foundId.length > 0) {
                g.steamAppId = foundId;
                updatedIds = YES;
            }
        }
    }
    if (updatedIds) [self save];

    NSMutableArray<NSString *> *paths = [NSMutableArray arrayWithCapacity:self.games.count];
    for (FLGameEntry *g in self.games) {
        if (g.appPath.length > 0) {
            [paths addObject:g.appPath];
        }
    }
    [self.iconCache prewarmIconsForAppPaths:paths];
}

- (void)save {
    NSFileManager *fm = [NSFileManager defaultManager];
    [fm createDirectoryAtPath:[self baseDir] withIntermediateDirectories:YES attributes:nil error:nil];
    NSMutableArray *arr = [NSMutableArray arrayWithCapacity:self.games.count];
    for (FLGameEntry *g in self.games) {
        [arr addObject:[g toDictionary]];
    }
    NSData *data = [NSJSONSerialization dataWithJSONObject:arr
                                                   options:NSJSONWritingPrettyPrinted
                                                     error:nil];
    if (data) {
        [data writeToFile:[self gamesJsonPath] atomically:YES];
    }
}

- (void)writeLiveFps:(NSInteger)fps {
    NSString *p = [NSHomeDirectory() stringByAppendingPathComponent:@".framelimiter.fps"];
    [[NSString stringWithFormat:@"%ld\n", (long)MAX(0, fps)]
        writeToFile:p atomically:YES encoding:NSUTF8StringEncoding error:nil];
}

- (void)writeLiveBgFps:(NSInteger)bgFps {
    NSString *p = [NSHomeDirectory() stringByAppendingPathComponent:@".framelimiter.bgfps"];
    [[NSString stringWithFormat:@"%ld\n", (long)MAX(0, bgFps)]
        writeToFile:p atomically:YES encoding:NSUTF8StringEncoding error:nil];
}

- (void)writeLiveHud:(BOOL)hud {
    NSString *p = [NSHomeDirectory() stringByAppendingPathComponent:@".framelimiter.hud"];
    [[NSString stringWithFormat:@"%d\n", hud ? 1 : 0]
        writeToFile:p atomically:YES encoding:NSUTF8StringEncoding error:nil];
}

- (void)syncPerGameConfig:(FLGameEntry *)game alsoWriteLive:(BOOL)live {
    NSFileManager *fm = [NSFileManager defaultManager];
    [fm createDirectoryAtPath:[self configsDir] withIntermediateDirectories:YES attributes:nil error:nil];

    NSInteger fps = [game effectiveFps];
    NSInteger bg = [game effectiveBgFps];
    BOOL hud = ([game.api isEqualToString:@"Metal"] && game.metalHud);

    NSString *conf = [NSString stringWithFormat:@"fps=%ld\nbgfps=%ld\nhud=%d\n",
                      (long)fps, (long)bg, hud ? 1 : 0];
    NSString *confPath = [[self configsDir] stringByAppendingPathComponent:
                          [NSString stringWithFormat:@"%@.conf", fl_config_hash(game.appPath)]];
    [conf writeToFile:confPath atomically:YES encoding:NSUTF8StringEncoding error:nil];

    if (live) {
        [self writeLiveFps:fps];
        [self writeLiveBgFps:bg];
        [self writeLiveHud:hud];
    }
}

- (void)refreshDiskStates {
    NSFileManager *fm = [NSFileManager defaultManager];
    for (FLGameEntry *g in self.games) {
        if (![fm fileExistsAtPath:g.appPath]) {
            g.missingOnDisk = YES;
            g.wrapperPresent = NO;
            g.outdated = NO;
            continue;
        }
        g.missingOnDisk = NO;
        NSString *exePath = [self.inspector executablePathForApp:g.appPath];
        if (!exePath) {
            g.wrapperPresent = NO;
            g.outdated = g.enabled;
            continue;
        }
        BOOL wrapped = [self.inspector isWrapperAtExecutablePath:exePath];
        g.wrapperPresent = wrapped;
        g.outdated = (g.enabled && !wrapped);
    }
}

- (void)refreshDiskStatesAsyncWithCompletion:(nullable void (^)(BOOL changed))completion {
    NSMutableArray<NSDictionary *> *snapshots = [NSMutableArray arrayWithCapacity:self.games.count];
    for (FLGameEntry *g in self.games) {
        if (g.appPath.length == 0) continue;
        [snapshots addObject:@{
            @"appPath": [g.appPath copy],
            @"enabled": @(g.enabled)
        }];
    }

    FLBundleInspector *inspector = self.inspector;
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        NSFileManager *fm = [NSFileManager defaultManager];
        NSMutableDictionary<NSString *, NSDictionary *> *results = [NSMutableDictionary dictionaryWithCapacity:snapshots.count];
        for (NSDictionary *snap in snapshots) {
            NSString *path = snap[@"appPath"];
            BOOL enabled = [snap[@"enabled"] boolValue];
            BOOL missing = ![fm fileExistsAtPath:path];
            BOOL wrapped = NO;
            BOOL outdated = NO;
            if (!missing) {
                NSString *exePath = [inspector executablePathForApp:path];
                if (!exePath) {
                    wrapped = NO;
                    outdated = enabled;
                } else {
                    wrapped = [inspector isWrapperAtExecutablePath:exePath];
                    outdated = (enabled && !wrapped);
                }
            }
            results[path] = @{
                @"missing": @(missing),
                @"wrapped": @(wrapped),
                @"outdated": @(outdated)
            };
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) s = weakSelf;
            if (!s) return;
            BOOL anyChanged = NO;
            for (FLGameEntry *g in s.games) {
                NSDictionary *r = results[g.appPath];
                if (!r) continue;
                BOOL missing = [r[@"missing"] boolValue];
                BOOL wrapped = [r[@"wrapped"] boolValue];
                BOOL outdated = [r[@"outdated"] boolValue];
                if (g.missingOnDisk != missing || g.wrapperPresent != wrapped || g.outdated != outdated) {
                    g.missingOnDisk = missing;
                    g.wrapperPresent = wrapped;
                    g.outdated = outdated;
                    anyChanged = YES;
                }
            }
            if (completion) completion(anyChanged);
        });
    });
}

- (void)invalidateLiveStatusCache {
    self.hasStatusStat = NO;
    self.cachedLiveStatus = nil;
}

- (FLLiveStatus *)readLiveStatus {
    NSString *path = [NSHomeDirectory() stringByAppendingPathComponent:@".framelimiter.status"];
    const char *cpath = path.fileSystemRepresentation;
    struct stat stbuf;
    if (!cpath || stat(cpath, &stbuf) != 0) {
        self.hasStatusStat = NO;
        self.cachedLiveStatus = nil;
        return [[FLLiveStatus alloc] init];
    }

    long now = (long)time(NULL);
    if (self.hasStatusStat &&
        self.cachedLiveStatus &&
        stbuf.st_mtimespec.tv_sec == self.lastStatusMtimeSec &&
        stbuf.st_mtimespec.tv_nsec == self.lastStatusMtimeNsec &&
        stbuf.st_size == self.lastStatusSize) {
        self.cachedLiveStatus.active = fl_is_live_status_valid(self.cachedLiveStatus, self.lastStatusParsedTs, now);
        return self.cachedLiveStatus;
    }

    FLLiveStatus *st = [[FLLiveStatus alloc] init];
    NSString *txt = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
    if (!txt.length) {
        self.hasStatusStat = YES;
        self.lastStatusMtimeSec = stbuf.st_mtimespec.tv_sec;
        self.lastStatusMtimeNsec = stbuf.st_mtimespec.tv_nsec;
        self.lastStatusSize = stbuf.st_size;
        self.lastStatusParsedTs = 0;
        self.cachedLiveStatus = st;
        return st;
    }

    long ts = 0;
    for (NSString *line in [txt componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]) {
        NSRange eq = [line rangeOfString:@"="];
        if (eq.location == NSNotFound) continue;
        NSString *k = [line substringToIndex:eq.location];
        NSString *v = [line substringFromIndex:eq.location + 1];
        if ([k isEqualToString:@"pid"]) st.pid = [v intValue];
        else if ([k isEqualToString:@"measured_fps"]) st.measuredFps = [v doubleValue];
        else if ([k isEqualToString:@"target"]) st.targetFps = [v intValue];
        else if ([k isEqualToString:@"fg_target"]) st.fgTargetFps = [v intValue];
        else if ([k isEqualToString:@"bg_fps"]) st.bgFps = [v intValue];
        else if ([k isEqualToString:@"refresh"]) st.refreshHz = [v intValue];
        else if ([k isEqualToString:@"background"]) st.background = [v boolValue];
        else if ([k isEqualToString:@"backend"]) st.backend = v;
        else if ([k isEqualToString:@"app"]) st.appPath = [v stringByStandardizingPath];
        else if ([k isEqualToString:@"ts"]) ts = (long)[v longLongValue];
    }

    st.active = fl_is_live_status_valid(st, ts, now);

    self.hasStatusStat = YES;
    self.lastStatusMtimeSec = stbuf.st_mtimespec.tv_sec;
    self.lastStatusMtimeNsec = stbuf.st_mtimespec.tv_nsec;
    self.lastStatusSize = stbuf.st_size;
    self.lastStatusParsedTs = ts;
    self.cachedLiveStatus = st;
    return st;
}

- (nullable FLGameEntry *)gameMatchingAppPath:(nullable NSString *)appPath {
    if (!appPath.length) return nil;
    NSString *norm = [appPath stringByStandardizingPath];
    for (FLGameEntry *g in self.games) {
        if ([[g.appPath stringByStandardizingPath] isEqualToString:norm]) {
            return g;
        }
    }
    return nil;
}

- (NSSet<NSString *> *)standardizedGamePaths {
    NSMutableSet<NSString *> *s = [NSMutableSet set];
    for (FLGameEntry *g in self.games) {
        if (g.appPath.length) [s addObject:[g.appPath stringByStandardizingPath]];
    }
    return s;
}

- (nullable NSImage *)colorIconForGame:(FLGameEntry *)game {
    return [self.iconCache colorIconForAppPath:game.appPath];
}

- (nullable NSImage *)grayIconForGame:(FLGameEntry *)game {
    return [self.iconCache grayIconForAppPath:game.appPath];
}

- (FLGameEntry *)inspectAppBundle:(NSString *)appPath existing:(nullable FLGameEntry *)existing {
    FLBundleInspectionResult *res = [self.inspector inspectAppBundle:appPath];
    FLGameEntry *target = existing ?: [[FLGameEntry alloc] init];
    [target applyInspectionResult:res isNewEntry:(existing == nil)];
    return target;
}

- (void)inspectAppBundleAsync:(NSString *)appPath
                     existing:(nullable FLGameEntry *)existing
                   completion:(nullable void (^)(FLGameEntry *entry))completion {
    [self.inspector inspectAppBundleAsync:appPath completion:^(FLBundleInspectionResult *res) {
        FLGameEntry *target = existing ?: [[FLGameEntry alloc] init];
        [target applyInspectionResult:res isNewEntry:(existing == nil)];
        if (completion) completion(target);
    }];
}

- (void)runInstallerAsync:(NSArray<NSString *> *)args
                 extraEnv:(nullable NSDictionary<NSString *, NSString *> *)extraEnv
               completion:(nullable void (^)(int status, NSString *output))completion {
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

- (NSArray<NSString *> *)findAppBundlesInPath:(NSString *)path {
    return [self.inspector findAppBundlesInPath:path];
}

- (void)scanSteamLibraryArm64WithCompletion:(void (^)(NSArray<FLGameEntry *> *candidates))completion {
    NSSet<NSString *> *known = [self standardizedGamePaths];
    [self.inspector scanSteamLibraryArm64ExcludingPaths:known completion:^(NSArray<FLBundleInspectionResult *> *results) {
        NSMutableArray<FLGameEntry *> *entries = [NSMutableArray arrayWithCapacity:results.count];
        for (FLBundleInspectionResult *r in results) {
            FLGameEntry *e = [[FLGameEntry alloc] init];
            [e applyInspectionResult:r isNewEntry:YES];
            [entries addObject:e];
        }
        if (completion) completion(entries);
    }];
}

@end
