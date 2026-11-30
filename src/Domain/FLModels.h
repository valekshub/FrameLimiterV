#import <Foundation/Foundation.h>

@class FLBundleInspectionResult;

NS_ASSUME_NONNULL_BEGIN

NSString *fl_fps_label(NSInteger fps);

/// Represents a single game managed by FrameLimiterV.
@interface FLGameEntry : NSObject
@property (nonatomic, copy) NSString *appPath;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *steamAppId;          // "" if non-Steam
@property (nonatomic, copy) NSString *api;                 // "Metal" or "OpenGL"
@property (nonatomic, copy) NSString *arch;                // "arm64" or "x86_64"
@property (nonatomic, copy) NSString *signStatus;          // "ok", "hardened", "restricted"
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, assign) BOOL wrapperPresent;
@property (nonatomic, assign) BOOL outdated;
@property (nonatomic, assign) BOOL missingOnDisk;
@property (nonatomic, assign) NSInteger fpsPreset;         // 0, 60, 30, 20, 15, or -1 (custom)
@property (nonatomic, copy) NSString *customFps;           // "" when preset is active
@property (nonatomic, assign) BOOL bgLimitEnabled;         // YES = bgFps, NO = 0
@property (nonatomic, assign) NSInteger bgFps;             // 10, 5, or 1
@property (nonatomic, assign) NSInteger batteryFps;        // 0 = Igual que enchufado, 30, 20, 15
@property (nonatomic, assign) BOOL metalHud;
@property (nonatomic, assign) BOOL useCustomHotkeyPair;    // NO = global pair, YES = custom A<->B
@property (nonatomic, assign) NSInteger hotkeyFpsA;        // default 60
@property (nonatomic, assign) NSInteger hotkeyFpsB;        // default 30

- (NSInteger)effectiveFps;
- (NSInteger)effectiveBgFps;
- (void)applyInspectionResult:(FLBundleInspectionResult *)res isNewEntry:(BOOL)isNewEntry;
- (NSDictionary *)toDictionary;
+ (instancetype)fromDictionary:(NSDictionary *)dict;
@end

/// Live telemetry parsed from ~/.framelimiter.status.
@interface FLLiveStatus : NSObject
@property (nonatomic, assign) BOOL active;
@property (nonatomic, assign) int pid;
@property (nonatomic, assign) double measuredFps;
@property (nonatomic, assign) int targetFps;
@property (nonatomic, assign) int fgTargetFps;
@property (nonatomic, assign) int bgFps;
@property (nonatomic, assign) int refreshHz;
@property (nonatomic, assign) BOOL background;
@property (nonatomic, copy, nullable) NSString *backend;
@property (nonatomic, copy, nullable) NSString *appPath;

- (int)effectiveDisplayFps;
@end

/// Data-driven global hotkey binding record.
@interface FLHotkeyBinding : NSObject
@property (nonatomic, copy) NSString *bindingId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, assign) uint16_t keyCode;
@property (nonatomic, assign) NSUInteger modifiers;
@property (nonatomic, copy) NSString *mode;                // "toggle" or "cycle"
@property (nonatomic, assign) NSInteger fpsA;
@property (nonatomic, assign) NSInteger fpsB;
@property (nonatomic, copy) NSArray<NSNumber *> *cyclePresets;

+ (instancetype)defaultFpsBinding;
- (void)resetKeyToDefault;
- (NSDictionary *)toDictionary;
+ (instancetype)fromDictionary:(NSDictionary *)dict;
@end

/// Persisted global application preferences (~/.framelimiter/settings.json).
@interface FLAppSettings : NSObject
@property (nonatomic, assign) BOOL globalHotkeyEnabled;
@property (nonatomic, assign) uint16_t hotkeyKeyCode;      // mirrored with primary binding
@property (nonatomic, assign) NSUInteger hotkeyModifiers;
@property (nonatomic, copy) NSString *hotkeyMode;          // "toggle" or "cycle"
@property (nonatomic, assign) NSInteger globalFpsA;        // default 60
@property (nonatomic, assign) NSInteger globalFpsB;        // default 30
@property (nonatomic, strong) NSMutableArray<FLHotkeyBinding *> *hotkeyBindings;
@property (nonatomic, assign) BOOL autoPowerProfileEnabled;
@property (nonatomic, assign) BOOL thermalGuardEnabled;
@property (nonatomic, copy) NSString *themeId;               // "obsidiana", "luz_de_dia", "bosque", "overdrive", "minimal"
@property (nonatomic, copy) NSString *language;              // "" (unset/first launch), "en", or "es"

- (FLHotkeyBinding *)primaryHotkeyBinding;
- (void)syncPrimaryBindingFromFlatProperties;
- (void)syncFlatPropertiesFromPrimaryBinding;
- (void)resetHotkeyToDefault;
- (NSDictionary *)toDictionary;
+ (instancetype)fromDictionary:(NSDictionary *)dict;
@end

NS_ASSUME_NONNULL_END
