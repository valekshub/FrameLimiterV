#import <Cocoa/Cocoa.h>
#import "FLNavigationModule.h"

@class FLPolicyEngine;

NS_ASSUME_NONNULL_BEGIN

/// Sidebar module 2: Data-driven global hotkeys & Accessibility permission banner.
@interface FLHotkeysViewController : NSViewController <FLSidebarModule>
- (instancetype)initWithPolicyEngine:(FLPolicyEngine *)engine;
@end

NS_ASSUME_NONNULL_END
