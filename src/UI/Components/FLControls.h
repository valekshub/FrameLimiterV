#import <Cocoa/Cocoa.h>
#import "FLTheme.h"

NS_ASSUME_NONNULL_BEGIN

@interface FLFlippedView : NSView
@end

@interface FLPillLabel : NSTextField
@property (nonatomic, strong, nullable) NSColor *pillBg;
@property (nonatomic, assign) NSEdgeInsets padding;
@end

@interface FLActionButton : NSButton
@property (nonatomic, strong) NSColor *bgColor;
@property (nonatomic, strong, nullable) NSColor *borderColor;
@property (nonatomic, strong) NSColor *titleColor;
@property (nonatomic, assign) CGFloat cornerRad;
- (instancetype)initWithTitle:(NSString *)title;
- (void)applyStyle;
@end

@interface FLToggleSwitch : NSControl <FLThemeable>
@property (nonatomic, assign) NSControlStateValue state;
@property (nonatomic, assign) BOOL inCooldown;
@property (nonatomic, strong) NSColor *onColor;
- (void)refreshAppearanceAnimated:(BOOL)animated;
@end

@interface FLCooldownSegmentedControl : NSSegmentedControl <FLThemeable>
@property (nonatomic, assign) BOOL inCooldown;
- (void)refreshTint;
@end

/// Large tactile preset button group (e.g. Off / 60 / 30 / 20 / 15) with 2s red cooldown support.
@interface FLPresetButtonGroup : NSView <FLThemeable>
@property (nonatomic, assign) NSInteger selectedTag; // -1 = none selected
@property (nonatomic, assign) BOOL inCooldown;
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, copy, nullable) void (^onSelectTag)(NSInteger tag);

- (instancetype)initWithTitles:(NSArray<NSString *> *)titles tags:(NSArray<NSNumber *> *)tags;
- (void)refreshAppearance;
@end

@interface FLDropView : NSView
@property (nonatomic, copy, nullable) void (^onDropURLs)(NSArray<NSURL *> *urls);
@property (nonatomic, assign) BOOL draggingOver;
@end

/// Manages independent 2.0-second per-control cooldown timers.
@interface FLCooldownManager : NSObject
- (BOOL)isKeyInCooldown:(NSString *)key;
- (void)startCooldownForKey:(NSString *)key
                    onStart:(nullable void (^)(void))onStart
                      onEnd:(nullable void (^)(void))onEnd;
- (void)cancelAll;
@end

NS_ASSUME_NONNULL_END
