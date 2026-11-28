#import <AppKit/AppKit.h>

NS_ASSUME_NONNULL_BEGIN

/// Caches pre-rasterized 1:1 square app icons in full color and grayscale (CGImage-backed, no live Core Image).
@interface FLIconCache : NSObject

- (nullable NSImage *)cachedColorIconForAppPath:(NSString *)appPath;
- (nullable NSImage *)cachedGrayIconForAppPath:(NSString *)appPath;
- (nullable NSImage *)colorIconForAppPath:(NSString *)appPath;
- (nullable NSImage *)grayIconForAppPath:(NSString *)appPath;
- (void)loadIconForAppPath:(NSString *)appPath
                 grayscale:(BOOL)grayscale
                completion:(void (^)(NSImage * _Nullable image))completion;
- (void)prewarmIconsForAppPaths:(NSArray<NSString *> *)appPaths;
- (void)invalidatePath:(NSString *)appPath;

@end

NS_ASSUME_NONNULL_END
