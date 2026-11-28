#import <Cocoa/Cocoa.h>
#import "FLNavigationModule.h"

@class FLPolicyEngine;
@class FLGameEntry;

NS_ASSUME_NONNULL_BEGIN

/// Per-game advanced configuration view (header card, FPS presets + stepper, background, battery, hotkey popover, Metal HUD, diagnostics).
@interface FLGameDetailViewController : NSViewController

@property (nonatomic, strong, readonly) FLGameEntry *game;
@property (nonatomic, copy, nullable) void (^onBack)(void);
@property (nonatomic, copy, nullable) void (^onOpenHotkeysSection)(void);
@property (nonatomic, copy, nullable) void (^onOpenEnergySection)(void);
@property (nonatomic, copy, nullable) void (^onRequestHideWindowForLaunch)(void);
@property (nonatomic, copy, nullable) void (^onGameRemoved)(void);

- (instancetype)initWithPolicyEngine:(FLPolicyEngine *)engine game:(FLGameEntry *)game;

- (void)moduleWillAppear;
- (void)moduleWillDisappear;
- (void)refreshLiveState;
- (BOOL)handleEscapeKey;

@end

NS_ASSUME_NONNULL_END
