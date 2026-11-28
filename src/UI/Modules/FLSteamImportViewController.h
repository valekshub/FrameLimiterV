#import <Cocoa/Cocoa.h>
#import "FLNavigationModule.h"

@class FLPolicyEngine;

NS_ASSUME_NONNULL_BEGIN

/// Sidebar module 4: Dedicated arm64 Steam library scanner & multi-select importer.
@interface FLSteamImportViewController : NSViewController <FLSidebarModule>

@property (nonatomic, copy, nullable) void (^onImportedGames)(void);

- (instancetype)initWithPolicyEngine:(FLPolicyEngine *)engine;

@end

NS_ASSUME_NONNULL_END
