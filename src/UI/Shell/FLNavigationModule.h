#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

/// Declarative contract for top-level sections registered in the sidebar.
@protocol FLSidebarModule <NSObject>
@property (nonatomic, copy, readonly) NSString *moduleId;
@property (nonatomic, copy, readonly) NSString *sidebarTitle;
@property (nonatomic, copy, readonly) NSString *sidebarSymbolName;
@property (nonatomic, strong, readonly) NSViewController *viewController;

@optional
- (void)moduleWillAppear;
- (void)moduleWillDisappear;
- (void)refreshLiveState;
- (void)applyTheme;
- (void)applyLanguage;
- (BOOL)handleEscapeKey;
@end

NS_ASSUME_NONNULL_END
