#import <AppKit/AppKit.h>
#import "FLModels.h"
#import "FLBundleInspector.h"
#import "FLWrapperService.h"
#import "FLIconCache.h"

NS_ASSUME_NONNULL_BEGIN

/// Persists library/settings JSON, syncs per-game .conf and live control files, and reads .status telemetry.
@interface FLGameStore : NSObject

@property (nonatomic, strong) NSMutableArray<FLGameEntry *> *games;
@property (nonatomic, strong) FLAppSettings *settings;
@property (nonatomic, strong, readonly) FLBundleInspector *inspector;
@property (nonatomic, strong, readonly) FLWrapperService *wrapperService;
@property (nonatomic, strong, readonly) FLIconCache *iconCache;

- (NSString *)baseDir;
- (NSString *)logFilePath;
- (NSString *)installerScriptPath;

- (void)load;
- (void)save;
- (void)loadSettings;
- (void)saveSettings;

- (void)refreshDiskStates;
- (void)refreshDiskStatesAsyncWithCompletion:(nullable void (^)(BOOL changed))completion;
- (void)syncPerGameConfig:(FLGameEntry *)game alsoWriteLive:(BOOL)live;
- (void)writeLiveFps:(NSInteger)fps;
- (void)writeLiveBgFps:(NSInteger)bgFps;
- (void)writeLiveHud:(BOOL)hud;

- (void)invalidateLiveStatusCache;
- (FLLiveStatus *)readLiveStatus;
- (nullable FLGameEntry *)gameMatchingAppPath:(nullable NSString *)appPath;
- (NSSet<NSString *> *)standardizedGamePaths;

- (nullable NSImage *)colorIconForGame:(FLGameEntry *)game;
- (nullable NSImage *)grayIconForGame:(FLGameEntry *)game;

// Async delegation helpers to System services
- (FLGameEntry *)inspectAppBundle:(NSString *)appPath existing:(nullable FLGameEntry *)existing;
- (void)inspectAppBundleAsync:(NSString *)appPath
                     existing:(nullable FLGameEntry *)existing
                   completion:(nullable void (^)(FLGameEntry *entry))completion;
- (void)runInstallerAsync:(NSArray<NSString *> *)args
                 extraEnv:(nullable NSDictionary<NSString *, NSString *> *)extraEnv
               completion:(nullable void (^)(int status, NSString *output))completion;
- (NSArray<NSString *> *)findAppBundlesInPath:(NSString *)path;
- (void)scanSteamLibraryArm64WithCompletion:(void (^)(NSArray<FLGameEntry *> *candidates))completion;

@end

NS_ASSUME_NONNULL_END
