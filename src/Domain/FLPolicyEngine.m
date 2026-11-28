#import "FLPolicyEngine.h"
#import "FLGameStore.h"
#import "FLHardwareMonitor.h"
#import "FLHotkeyService.h"
#import "FLProcessLauncher.h"
#include <math.h>

@interface FLPolicyEngine ()
@property (nonatomic, strong, readwrite) FLGameStore *store;
@property (nonatomic, strong, readwrite) FLHardwareMonitor *hardware;
@property (nonatomic, strong, readwrite) FLHotkeyService *hotkeys;
@property (nonatomic, strong, readwrite) FLProcessLauncher *launcher;
@property (nonatomic, strong, readwrite) FLLiveStatus *liveStatus;
@property (nonatomic, assign, readwrite) BOOL thermalThrottleActive;
@property (nonatomic, assign, readwrite) NSInteger thermalEffectiveCap;
@property (nonatomic, assign, readwrite) BOOL userManualOverrideActive;

@property (nonatomic, strong) NSTimer *pollTimer;
@property (nonatomic, assign) NSTimeInterval currentPollInterval;
@property (nonatomic, assign) int lastPollPid;
@property (nonatomic, copy) NSString *lastPollAppPath;
@property (nonatomic, assign) int lastPollFps;
@property (nonatomic, assign) int lastPollTarget;
@property (nonatomic, assign) BOOL lastPollBackground;
@property (nonatomic, assign) BOOL lastPollThermal;
@property (nonatomic, assign) BOOL didInitialLiveEmit;
@property (nonatomic, assign) BOOL lastOnBattery;
@property (nonatomic, assign) NSProcessInfoThermalState lastThermalState;
@end

@implementation FLPolicyEngine

- (instancetype)initWithStore:(FLGameStore *)store
                     hardware:(FLHardwareMonitor *)hardware
                      hotkeys:(FLHotkeyService *)hotkeys
                     launcher:(FLProcessLauncher *)launcher {
    self = [super init];
    if (self) {
        _store = store;
        _hardware = hardware;
        _hotkeys = hotkeys;
        _launcher = launcher;
        _liveStatus = [[FLLiveStatus alloc] init];
        _autoGamePid = -1;
        _lastPollFps = -1;
        _lastPollTarget = -1;
        _lastPollAppPath = @"";
    }
    return self;
}

- (void)dealloc {
    [self stop];
}

- (void)start {
    [self.hardware startMonitoring];
    self.lastOnBattery = self.hardware.onBattery;
    self.lastThermalState = self.hardware.thermalState;

    __weak typeof(self) weakSelf = self;
    self.hardware.onPowerChanged = ^(BOOL onBattery, NSInteger percentage) {
        (void)percentage;
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        BOOL sourceChanged = (onBattery != s.lastOnBattery);
        s.lastOnBattery = onBattery;
        if (sourceChanged && s.store.settings.autoPowerProfileEnabled) {
            s.userManualOverrideActive = NO;
            [s reevaluateAutomaticForegroundPolicyForReason:@"power"];
        }
        if (s.onHardwareStateChanged) s.onHardwareStateChanged();
    };

    self.hardware.onThermalChanged = ^(NSProcessInfoThermalState state) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        if (state != s.lastThermalState) {
            s.lastThermalState = state;
            if (s.store.settings.thermalGuardEnabled) {
                s.userManualOverrideActive = NO;
                [s reevaluateAutomaticForegroundPolicyForReason:@"thermal"];
            }
        }
        if (s.onHardwareStateChanged) s.onHardwareStateChanged();
    };

    self.hotkeys.onBindingTriggered = ^(FLHotkeyBinding *binding) {
        __strong typeof(weakSelf) s = weakSelf;
        if (s) [s triggerHotkeyBinding:binding];
    };

    [self refreshHotkeys];
    [self schedulePollWithInterval:1.0];
    [self pollNow];
}

- (void)stop {
    [self.pollTimer invalidate];
    self.pollTimer = nil;
    [self.hotkeys stop];
    [self.hardware stopMonitoring];
}

- (void)refreshHotkeys {
    [self.store.settings syncPrimaryBindingFromFlatProperties];
    [self.hotkeys configureBindings:self.store.settings.hotkeyBindings
                            enabled:self.store.settings.globalHotkeyEnabled];
}

- (nullable FLGameEntry *)activeRunningGame {
    if (!self.liveStatus.active || !self.liveStatus.appPath.length) return nil;
    return [self.store gameMatchingAppPath:self.liveStatus.appPath];
}

- (BOOL)isGameCurrentlyLive:(nullable FLGameEntry *)game {
    if (!game || game.missingOnDisk || !self.liveStatus.active || !self.liveStatus.appPath.length) return NO;
    return [self.liveStatus.appPath isEqualToString:[game.appPath stringByStandardizingPath]];
}

- (NSInteger)stepDownFpsForThermal:(NSInteger)fps {
    if (fps <= 0 || fps > 60) return 30;
    if (fps > 30) return 30;
    if (fps > 20) return 20;
    return 15;
}

- (void)reevaluateAutomaticForegroundPolicyForReason:(NSString *)reason {
    (void)reason;
    FLGameEntry *g = [self activeRunningGame];
    if (!g) return;

    NSInteger desiredFg = [g effectiveFps];

    if (self.store.settings.autoPowerProfileEnabled && self.hardware.onBattery && g.batteryFps > 0) {
        if (desiredFg == 0 || g.batteryFps < desiredFg) {
            desiredFg = g.batteryFps;
        }
    }

    self.thermalThrottleActive = NO;
    if (self.store.settings.thermalGuardEnabled) {
        NSProcessInfoThermalState ts = self.hardware.thermalState;
        if (ts == NSProcessInfoThermalStateSerious || ts == NSProcessInfoThermalStateCritical) {
            NSInteger stepped = [self stepDownFpsForThermal:desiredFg];
            if (desiredFg == 0 || stepped < desiredFg) {
                desiredFg = stepped;
                self.thermalThrottleActive = YES;
                self.thermalEffectiveCap = desiredFg;
            }
        }
    }

    [self.store writeLiveFps:desiredFg];
    if (self.onPolicyApplied) self.onPolicyApplied();
}

- (void)applyManualFps:(NSInteger)fps forGame:(nullable FLGameEntry *)game {
    self.userManualOverrideActive = YES;
    self.thermalThrottleActive = NO;

    FLGameEntry *target = game ?: [self activeRunningGame];
    BOOL isLive = target ? [self isGameCurrentlyLive:target] : self.liveStatus.active;

    if (target) {
        NSArray<NSNumber *> *presets = @[@0, @60, @30, @20, @15];
        if ([presets containsObject:@(fps)]) {
            target.fpsPreset = fps;
            target.customFps = @"";
        } else {
            target.fpsPreset = -1;
            target.customFps = [NSString stringWithFormat:@"%ld", (long)fps];
        }
        [self.store save];
        [self.store syncPerGameConfig:target alsoWriteLive:isLive];
    } else if (self.liveStatus.active) {
        [self.store writeLiveFps:fps];
    }

    if (self.onPolicyApplied) self.onPolicyApplied();
}

- (void)applyCustomFps:(NSInteger)fps forGame:(FLGameEntry *)game {
    if (fps <= 0 || fps > 1000) return;
    self.userManualOverrideActive = YES;
    self.thermalThrottleActive = NO;
    game.fpsPreset = -1;
    game.customFps = [NSString stringWithFormat:@"%ld", (long)fps];
    [self.store save];
    [self.store syncPerGameConfig:game alsoWriteLive:[self isGameCurrentlyLive:game]];
    if (self.onPolicyApplied) self.onPolicyApplied();
}

- (void)setBackgroundEnabled:(BOOL)enabled fps:(NSInteger)bgFps forGame:(FLGameEntry *)game {
    game.bgLimitEnabled = enabled;
    if (bgFps == 1 || bgFps == 5 || bgFps == 10) {
        game.bgFps = bgFps;
    }
    [self.store save];
    [self.store syncPerGameConfig:game alsoWriteLive:[self isGameCurrentlyLive:game]];
    if (self.onPolicyApplied) self.onPolicyApplied();
}

- (void)setBatteryFps:(NSInteger)batteryFps forGame:(FLGameEntry *)game {
    game.batteryFps = batteryFps;
    [self.store save];
    if ([self isGameCurrentlyLive:game] && self.store.settings.autoPowerProfileEnabled && self.hardware.onBattery) {
        [self reevaluateAutomaticForegroundPolicyForReason:@"battery-edit"];
    } else if (self.onPolicyApplied) {
        self.onPolicyApplied();
    }
}

- (void)setMetalHud:(BOOL)enabled forGame:(FLGameEntry *)game {
    game.metalHud = enabled;
    [self.store save];
    [self.store syncPerGameConfig:game alsoWriteLive:[self isGameCurrentlyLive:game]];
    if (self.onPolicyApplied) self.onPolicyApplied();
}

- (void)prepareForLaunchOfGame:(FLGameEntry *)game {
    self.userManualOverrideActive = NO;
    [self.store syncPerGameConfig:game alsoWriteLive:YES];
    NSInteger desiredFg = [game effectiveFps];
    if (self.store.settings.autoPowerProfileEnabled && self.hardware.onBattery && game.batteryFps > 0) {
        if (desiredFg == 0 || game.batteryFps < desiredFg) {
            desiredFg = game.batteryFps;
            [self.store writeLiveFps:desiredFg];
        }
    }
    if (self.store.settings.thermalGuardEnabled) {
        NSProcessInfoThermalState ts = self.hardware.thermalState;
        if (ts == NSProcessInfoThermalStateSerious || ts == NSProcessInfoThermalStateCritical) {
            NSInteger stepped = [self stepDownFpsForThermal:desiredFg];
            if (desiredFg == 0 || stepped < desiredFg) {
                [self.store writeLiveFps:stepped];
            }
        }
    }
}

- (void)triggerHotkeyBinding:(FLHotkeyBinding *)binding {
    FLGameEntry *active = [self activeRunningGame];
    FLGameEntry *fallback = self.fallbackSelectedGameProvider ? self.fallbackSelectedGameProvider() : nil;
    FLGameEntry *g = active ?: fallback;
    if (!g && !self.liveStatus.active) return;

    // Use the game's foreground target directly (or fgTargetFps when untracked) so
    // background throttling (10/5/1 FPS) or rapid double-presses never break toggle parity.
    NSInteger curFps = g
        ? [g effectiveFps]
        : (self.liveStatus.active ? self.liveStatus.fgTargetFps : 60);
    NSInteger nextFps = 60;

    BOOL useToggle = YES;
    NSInteger fpsA = binding.fpsA;
    NSInteger fpsB = binding.fpsB;

    if (g && g.useCustomHotkeyPair) {
        useToggle = YES;
        fpsA = g.hotkeyFpsA;
        fpsB = g.hotkeyFpsB;
    } else if ([binding.mode isEqualToString:@"cycle"]) {
        useToggle = NO;
    }

    if (useToggle) {
        nextFps = (curFps == fpsA) ? fpsB : fpsA;
    } else {
        NSArray<NSNumber *> *cycle = binding.cyclePresets.count ? binding.cyclePresets : @[@60, @30, @20, @0];
        NSUInteger idx = [cycle indexOfObject:@(curFps)];
        nextFps = (idx == NSNotFound) ? cycle.firstObject.integerValue : cycle[(idx + 1) % cycle.count].integerValue;
    }

    self.userManualOverrideActive = YES;
    self.thermalThrottleActive = NO;
    if (self.liveStatus.active) {
        self.liveStatus.fgTargetFps = (int)nextFps;
        if (!self.liveStatus.background) {
            self.liveStatus.targetFps = (int)nextFps;
        }
        [self.store writeLiveFps:nextFps];
    }

    if (g) {
        NSArray<NSNumber *> *presets = @[@0, @60, @30, @20, @15];
        if ([presets containsObject:@(nextFps)]) {
            g.fpsPreset = nextFps;
            g.customFps = @"";
        } else {
            g.fpsPreset = -1;
            g.customFps = [NSString stringWithFormat:@"%ld", (long)nextFps];
        }
        [self.store save];
        [self.store syncPerGameConfig:g alsoWriteLive:NO];
    }

    if (self.onPolicyApplied) self.onPolicyApplied();
}

- (void)schedulePollWithInterval:(NSTimeInterval)interval {
    if (self.pollTimer && fabs(self.currentPollInterval - interval) < 0.01) return;
    [self.pollTimer invalidate];
    self.currentPollInterval = interval;
    self.pollTimer = [NSTimer scheduledTimerWithTimeInterval:interval
                                                      target:self
                                                    selector:@selector(pollTick:)
                                                    userInfo:nil
                                                     repeats:YES];
}

- (void)updatePollingCadence {
    BOOL visible = self.windowVisibleProvider ? self.windowVisibleProvider() : NO;
    [self schedulePollWithInterval:(visible || self.liveStatus.active) ? 1.0 : 4.0];
}

- (void)pollNow {
    [self pollTick:nil];
}

- (void)pollTick:(NSTimer *)timer {
    (void)timer;
    self.liveStatus = [self.store readLiveStatus];

    int newPid = self.liveStatus.active ? self.liveStatus.pid : 0;
    if (newPid > 0 && newPid != self.lastPollPid) {
        self.userManualOverrideActive = NO;
        [self reevaluateAutomaticForegroundPolicyForReason:@"launch"];
    } else if (newPid == 0 && self.lastPollPid > 0) {
        self.thermalThrottleActive = NO;
    }

    if (self.ephemeralMode && self.autoGamePid > 0 && ![self.launcher isProcessAlive:self.autoGamePid]) {
        if (self.onEphemeralGameExited) {
            self.onEphemeralGameExited();
        }
        return;
    }

    [self updatePollingCadence];

    int newFps = self.liveStatus.active ? (int)llround(self.liveStatus.measuredFps) : -1;
    int newTarget = self.liveStatus.active ? self.liveStatus.targetFps : -1;
    BOOL newBg = self.liveStatus.active ? self.liveStatus.background : NO;
    BOOL newThermal = self.thermalThrottleActive;
    NSString *newApp = self.liveStatus.active ? (self.liveStatus.appPath ?: @"") : @"";

    BOOL pidChanged = (newPid != self.lastPollPid);
    BOOL appChanged = ![newApp isEqualToString:(self.lastPollAppPath ?: @"")];
    BOOL fpsChanged = (newFps != self.lastPollFps);
    BOOL auxChanged = (newTarget != self.lastPollTarget ||
                       newBg != self.lastPollBackground ||
                       newThermal != self.lastPollThermal);

    BOOL shouldNotify = (!self.didInitialLiveEmit || pidChanged || appChanged || fpsChanged || auxChanged);

    self.lastPollPid = newPid;
    self.lastPollFps = newFps;
    self.lastPollTarget = newTarget;
    self.lastPollBackground = newBg;
    self.lastPollThermal = newThermal;
    self.lastPollAppPath = newApp;
    self.didInitialLiveEmit = YES;

    if (shouldNotify && self.onLiveStateChanged) {
        self.onLiveStateChanged(self.liveStatus, pidChanged, appChanged, fpsChanged);
    }
}

@end
