#import <Cocoa/Cocoa.h>
#import "FLNavigationModule.h"
#import "FLModels.h"

NS_ASSUME_NONNULL_BEGIN

/// Hosts the persistent sidebar + declarative module router + transient detail view controller.
@interface FLMainWindowController : NSWindowController

@property (nonatomic, copy, readonly, nullable) NSString *activeModuleId;
@property (nonatomic, strong, readonly, nullable) NSViewController *activeDetailViewController;

@property (nonatomic, copy, nullable) void (^onLivePillClicked)(void);
@property (nonatomic, copy, nullable) void (^onVisibilityChanged)(BOOL visible);
@property (nonatomic, copy, nullable) void (^onSelectLanguage)(NSString *language);

- (instancetype)initWithModules:(NSArray<id<FLSidebarModule>> *)modules;

- (void)selectModuleWithId:(NSString *)moduleId;
- (void)presentDetailViewController:(NSViewController *)detailVC underModuleId:(NSString *)moduleId;
- (void)dismissDetailViewController;

- (void)updateSidebarLiveStatus:(FLLiveStatus *)status activeGame:(nullable FLGameEntry *)game;
- (void)setSidebarActiveIndicator:(BOOL)active forModuleId:(NSString *)moduleId;
- (void)notifyActiveContentLiveRefresh;
- (void)applyTheme;
- (void)applyLanguage;
- (void)showWindowAndActivate;
- (void)hideWindow;

@end

NS_ASSUME_NONNULL_END
