#import "FLIconCache.h"
#import <CoreGraphics/CoreGraphics.h>

static const size_t kFLIconPixelSize = 232; // 116 pt @ 2x Retina
static const CGFloat kFLIconPointSize = 116.0;

@interface FLIconCache ()
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSImage *> *colorCache;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSImage *> *grayCache;
@property (nonatomic, strong) dispatch_queue_t workerQueue;
@end

@implementation FLIconCache

- (instancetype)init {
    self = [super init];
    if (self) {
        _colorCache = [NSMutableDictionary dictionary];
        _grayCache = [NSMutableDictionary dictionary];
        _workerQueue = dispatch_queue_create("com.valekshub.framelimiterv.iconcache", DISPATCH_QUEUE_CONCURRENT);
    }
    return self;
}

/// Rasterizes both color and grayscale icons into static CGImage-backed NSImages in a single pass.
/// Eliminates live NSCIImageRep filter evaluation during NSCollectionView scrolling.
- (void)rasterizeIconsForStandardizedPath:(NSString *)key
                                 outColor:(NSImage * _Nullable * _Nonnull)outColor
                                  outGray:(NSImage * _Nullable * _Nonnull)outGray {
    *outColor = nil;
    *outGray = nil;

    NSImage *raw = [[NSWorkspace sharedWorkspace] iconForFile:key];
    if (!raw) return;

    NSRect proposed = NSMakeRect(0, 0, kFLIconPixelSize, kFLIconPixelSize);
    CGImageRef srcCG = [raw CGImageForProposedRect:&proposed context:nil hints:nil];
    if (!srcCG) return;

    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    if (!cs) return;

    size_t bytesPerRow = kFLIconPixelSize * 4;
    CGContextRef ctx = CGBitmapContextCreate(NULL,
                                             kFLIconPixelSize,
                                             kFLIconPixelSize,
                                             8,
                                             bytesPerRow,
                                             cs,
                                             kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(cs);
    if (!ctx) return;

    CGContextSetInterpolationQuality(ctx, kCGInterpolationHigh);
    CGContextDrawImage(ctx, CGRectMake(0, 0, kFLIconPixelSize, kFLIconPixelSize), srcCG);

    CGImageRef colorCG = CGBitmapContextCreateImage(ctx);
    if (colorCG) {
        *outColor = [[NSImage alloc] initWithCGImage:colorCG size:NSMakeSize(kFLIconPointSize, kFLIconPointSize)];
        CGImageRelease(colorCG);
    }

    // In-place Rec. 709 luminance conversion preserving premultiplied alpha.
    uint8_t *buf = (uint8_t *)CGBitmapContextGetData(ctx);
    if (buf) {
        size_t pixelCount = kFLIconPixelSize * kFLIconPixelSize;
        for (size_t i = 0; i < pixelCount; i++) {
            uint8_t *p = buf + (i * 4);
            uint8_t lum = (uint8_t)((54u * p[0] + 183u * p[1] + 19u * p[2]) >> 8);
            p[0] = lum;
            p[1] = lum;
            p[2] = lum;
        }
        CGImageRef grayCG = CGBitmapContextCreateImage(ctx);
        if (grayCG) {
            *outGray = [[NSImage alloc] initWithCGImage:grayCG size:NSMakeSize(kFLIconPointSize, kFLIconPointSize)];
            CGImageRelease(grayCG);
        }
    }

    CGContextRelease(ctx);
}

- (void)ensureRasterizedForKey:(NSString *)key {
    @synchronized(self) {
        if (self.colorCache[key] && self.grayCache[key]) return;
    }
    NSImage *color = nil;
    NSImage *gray = nil;
    [self rasterizeIconsForStandardizedPath:key outColor:&color outGray:&gray];
    if (color || gray) {
        @synchronized(self) {
            if (color) self.colorCache[key] = color;
            if (gray) self.grayCache[key] = gray;
        }
    }
}

- (nullable NSImage *)cachedColorIconForAppPath:(NSString *)appPath {
    if (!appPath.length) return nil;
    NSString *key = [appPath stringByStandardizingPath];
    @synchronized(self) {
        return self.colorCache[key];
    }
}

- (nullable NSImage *)cachedGrayIconForAppPath:(NSString *)appPath {
    if (!appPath.length) return nil;
    NSString *key = [appPath stringByStandardizingPath];
    @synchronized(self) {
        return self.grayCache[key];
    }
}

- (nullable NSImage *)colorIconForAppPath:(NSString *)appPath {
    if (!appPath.length) return nil;
    NSString *key = [appPath stringByStandardizingPath];
    [self ensureRasterizedForKey:key];
    @synchronized(self) {
        return self.colorCache[key];
    }
}

- (nullable NSImage *)grayIconForAppPath:(NSString *)appPath {
    if (!appPath.length) return nil;
    NSString *key = [appPath stringByStandardizingPath];
    [self ensureRasterizedForKey:key];
    @synchronized(self) {
        return self.grayCache[key];
    }
}

- (void)loadIconForAppPath:(NSString *)appPath
                 grayscale:(BOOL)grayscale
                completion:(void (^)(NSImage * _Nullable image))completion {
    if (!appPath.length) {
        if (completion) completion(nil);
        return;
    }
    NSString *key = [appPath stringByStandardizingPath];
    NSImage *cached = grayscale ? [self cachedGrayIconForAppPath:key] : [self cachedColorIconForAppPath:key];
    if (cached) {
        if (completion) completion(cached);
        return;
    }

    __weak typeof(self) weakSelf = self;
    dispatch_async(self.workerQueue, ^{
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        [s ensureRasterizedForKey:key];
        NSImage *img = grayscale ? [s cachedGrayIconForAppPath:key] : [s cachedColorIconForAppPath:key];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(img);
        });
    });
}

- (void)prewarmIconsForAppPaths:(NSArray<NSString *> *)appPaths {
    if (appPaths.count == 0) return;
    NSArray<NSString *> *paths = [appPaths copy];
    __weak typeof(self) weakSelf = self;
    dispatch_async(self.workerQueue, ^{
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        for (NSString *p in paths) {
            if (!p.length) continue;
            [s ensureRasterizedForKey:[p stringByStandardizingPath]];
        }
    });
}

- (void)invalidatePath:(NSString *)appPath {
    if (!appPath.length) return;
    NSString *key = [appPath stringByStandardizingPath];
    @synchronized(self) {
        [self.colorCache removeObjectForKey:key];
        [self.grayCache removeObjectForKey:key];
    }
}

@end
