#import <Cocoa/Cocoa.h>
#import "FLNavigationModule.h"

@class FLPolicyEngine;
@class FLGameEntry;

NS_ASSUME_NONNULL_BEGIN

/// Sidebar module 1: Game library grid with drag-and-drop, add/remove, and live status cards.
@interface FLLibraryViewController : NSViewController <FLSidebarModule>

@property (nonatomic, copy, nullable) void (^onSelectGame)(FLGameEntry *game);
@property (nonatomic, copy, nullable) void (^onRequestSteamImport)(void);

- (instancetype)initWithPolicyEngine:(FLPolicyEngine *)engine;
- (void)reloadFull;
- (void)handleLiveUpdateWithPidChanged:(BOOL)pidChanged
                             appChanged:(BOOL)appChanged
                             fpsChanged:(BOOL)fpsChanged;

@end

NS_ASSUME_NONNULL_END
