#import <Cocoa/Cocoa.h>
#import "FLNavigationModule.h"
#import "FLModels.h"

NS_ASSUME_NONNULL_BEGIN

/// Declarative left sidebar with real AppIcon, module list, and pinned live status pill.
@interface FLSidebarView : NSView

@property (nonatomic, copy, nullable) void (^onSelectModule)(NSString *moduleId);
@property (nonatomic, copy, nullable) void (^onLivePillClicked)(void);
@property (nonatomic, copy, nullable) void (^onSelectLanguage)(NSString *language);

- (void)setModules:(NSArray<id<FLSidebarModule>> *)modules;
- (void)setSelectedModuleId:(NSString *)moduleId;
- (void)setActiveIndicator:(BOOL)active forModuleId:(NSString *)moduleId;
- (void)updateLiveStatus:(FLLiveStatus *)status activeGame:(nullable FLGameEntry *)game;
- (void)applyTheme;
- (void)applyLanguage;

@end

NS_ASSUME_NONNULL_END
