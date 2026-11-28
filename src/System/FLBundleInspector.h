#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Immutable snapshot produced by inspecting an .app bundle on disk.
@interface FLBundleInspectionResult : NSObject
@property (nonatomic, copy) NSString *appPath;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *steamAppId;
@property (nonatomic, copy) NSString *api;         // "Metal" or "OpenGL"
@property (nonatomic, copy) NSString *arch;        // "arm64" or "x86_64"
@property (nonatomic, copy) NSString *signStatus;  // "ok", "hardened", "restricted"
@property (nonatomic, assign) BOOL missingOnDisk;
@property (nonatomic, assign) BOOL wrapperPresent;
@property (nonatomic, assign) BOOL validMachO;
@end

/// Inspects macOS .app bundles (Mach-O arch, graphics API, codesign, Steam AppID, wrapper).
@interface FLBundleInspector : NSObject

- (nullable NSString *)executablePathForApp:(NSString *)appPath;
- (BOOL)isWrapperAtExecutablePath:(NSString *)exePath;
- (NSString *)detectSteamAppIdForAppPath:(NSString *)appPath;
- (BOOL)isAuxiliaryAppName:(NSString *)appName;

- (FLBundleInspectionResult *)inspectAppBundle:(NSString *)appPath;
- (void)inspectAppBundleAsync:(NSString *)appPath
                   completion:(void (^)(FLBundleInspectionResult *result))completion;

/// Resolves .app bundles inside a file or folder (handles Steam run.sh shims and filters helpers).
- (NSArray<NSString *> *)findAppBundlesInPath:(NSString *)path;

/// Scans ~/Library/Application Support/Steam/steamapps/common for native arm64 bundles.
- (void)scanSteamLibraryArm64ExcludingPaths:(NSSet<NSString *> *)existingPaths
                                 completion:(void (^)(NSArray<FLBundleInspectionResult *> *candidates))completion;

@end

NS_ASSUME_NONNULL_END
