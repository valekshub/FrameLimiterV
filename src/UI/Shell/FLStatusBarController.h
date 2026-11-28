#import <Cocoa/Cocoa.h>

@class FLPolicyEngine;
@class FLGameEntry;

NS_ASSUME_NONNULL_BEGIN

/// Controls the NSStatusItem menu bar widget with live FPS presets, background toggle, and focus/navigation.
@interface FLStatusBarController : NSObject

@property (nonatomic, copy, nullable) void (^onOpenLibrary)(void);
@property (nonatomic, copy, nullable) void (^onOpenSettings)(void);
@property (nonatomic, copy, nullable) void (^onOpenGameDetail)(FLGameEntry *game);
@property (nonatomic, copy, nullable) FLGameEntry * _Nullable (^selectedGameProvider)(void);

- (instancetype)initWithPolicyEngine:(FLPolicyEngine *)engine;
- (void)refresh;
- (void)applyTheme;
- (void)applyLanguage;

@end

NS_ASSUME_NONNULL_END
