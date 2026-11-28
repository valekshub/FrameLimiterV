#import <Cocoa/Cocoa.h>
#import "FLNavigationModule.h"

NS_ASSUME_NONNULL_BEGIN

/// Sidebar module allowing instant switching and management of built-in and ~/.framelimiter/themes/*.json themes.
@interface FLThemesViewController : NSViewController <FLSidebarModule>

@property (nonatomic, copy) NSString *selectedThemeId;
@property (nonatomic, copy, nullable) void (^onSelectThemeId)(NSString *themeId);
@property (nonatomic, copy, nullable) void (^onActiveThemeFallbackToDefault)(NSString *fallbackThemeId);

@end

NS_ASSUME_NONNULL_END
