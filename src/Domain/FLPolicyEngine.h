#import <Foundation/Foundation.h>
#import "FLModels.h"

@class FLGameStore;
@class FLHardwareMonitor;
@class FLHotkeyService;
@class FLProcessLauncher;

NS_ASSUME_NONNULL_BEGIN

/// Coordinates live status polling, adaptive timers, battery/thermal policies, and hotkey actions.
@interface FLPolicyEngine : NSObject

@property (nonatomic, strong, readonly) FLGameStore *store;
@property (nonatomic, strong, readonly) FLHardwareMonitor *hardware;
@property (nonatomic, strong, readonly) FLHotkeyService *hotkeys;
@property (nonatomic, strong, readonly) FLProcessLauncher *launcher;

@property (nonatomic, strong, readonly) FLLiveStatus *liveStatus;
@property (nonatomic, assign, readonly) BOOL thermalThrottleActive;
@property (nonatomic, assign, readonly) NSInteger thermalEffectiveCap;
@property (nonatomic, assign, readonly) BOOL userManualOverrideActive;

@property (nonatomic, assign) BOOL ephemeralMode;
@property (nonatomic, assign) pid_t autoGamePid;

/// Optional provider for currently selected game in detail view when no game is running.
@property (nonatomic, copy, nullable) FLGameEntry * _Nullable (^fallbackSelectedGameProvider)(void);
/// Optional provider indicating whether main window is visible (for adaptive 1s vs 4s polling).
@property (nonatomic, copy, nullable) BOOL (^windowVisibleProvider)(void);

@property (nonatomic, copy, nullable) void (^onLiveStateChanged)(FLLiveStatus *status, BOOL pidChanged, BOOL appChanged, BOOL fpsChanged);
@property (nonatomic, copy, nullable) void (^onHardwareStateChanged)(void);
@property (nonatomic, copy, nullable) void (^onPolicyApplied)(void);
@property (nonatomic, copy, nullable) void (^onEphemeralGameExited)(void);

- (instancetype)initWithStore:(FLGameStore *)store
                     hardware:(FLHardwareMonitor *)hardware
                      hotkeys:(FLHotkeyService *)hotkeys
                     launcher:(FLProcessLauncher *)launcher;

- (void)start;
- (void)stop;
- (void)pollNow;
- (void)updatePollingCadence;
- (void)refreshHotkeys;

- (nullable FLGameEntry *)activeRunningGame;
- (BOOL)isGameCurrentlyLive:(nullable FLGameEntry *)game;

- (void)applyManualFps:(NSInteger)fps forGame:(nullable FLGameEntry *)game;
- (void)applyCustomFps:(NSInteger)fps forGame:(FLGameEntry *)game;
- (void)setBackgroundEnabled:(BOOL)enabled fps:(NSInteger)bgFps forGame:(FLGameEntry *)game;
- (void)setBatteryFps:(NSInteger)batteryFps forGame:(FLGameEntry *)game;
- (void)setMetalHud:(BOOL)enabled forGame:(FLGameEntry *)game;
- (void)prepareForLaunchOfGame:(FLGameEntry *)game;
- (void)triggerHotkeyBinding:(FLHotkeyBinding *)binding;
- (void)reevaluateAutomaticForegroundPolicyForReason:(NSString *)reason;

@end

NS_ASSUME_NONNULL_END
