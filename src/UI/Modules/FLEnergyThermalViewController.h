#import <Cocoa/Cocoa.h>
#import "FLNavigationModule.h"

@class FLPolicyEngine;

NS_ASSUME_NONNULL_BEGIN

/// Sidebar module 3: Apple Silicon automatic battery & thermal protection cards.
@interface FLEnergyThermalViewController : NSViewController <FLSidebarModule>
- (instancetype)initWithPolicyEngine:(FLPolicyEngine *)engine;
@end

NS_ASSUME_NONNULL_END
