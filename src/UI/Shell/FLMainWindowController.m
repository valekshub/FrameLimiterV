#import "FLMainWindowController.h"
#import "FLSidebarView.h"
#import "FLTheme.h"

@interface FLMainWindowController () <NSWindowDelegate>
@property (nonatomic, copy) NSArray<id<FLSidebarModule>> *modules;
@property (nonatomic, strong) NSDictionary<NSString *, id<FLSidebarModule>> *moduleMap;
@property (nonatomic, copy, readwrite, nullable) NSString *activeModuleId;
@property (nonatomic, strong, readwrite, nullable) NSViewController *activeDetailViewController;
@property (nonatomic, strong) FLSidebarView *sidebarView;
@property (nonatomic, strong) NSView *contentContainer;
@property (nonatomic, strong) id localKeyMonitor;
@end

@implementation FLMainWindowController

- (instancetype)initWithModules:(NSArray<id<FLSidebarModule>> *)modules {
    NSWindowStyleMask style = (NSWindowStyleMaskTitled |
                               NSWindowStyleMaskClosable |
                               NSWindowStyleMaskMiniaturizable |
                               NSWindowStyleMaskResizable |
                               NSWindowStyleMaskFullSizeContentView);
    NSWindow *win = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 980, 620)
                                                styleMask:style
                                                  backing:NSBackingStoreBuffered
                                                    defer:NO];
    win.appearance = [FLTheme preferredAppearance];
    win.releasedWhenClosed = NO;
    win.titlebarAppearsTransparent = YES;
    win.titleVisibility = NSWindowTitleHidden;
    win.backgroundColor = [FLTheme canvasBackgroundColor];
    win.minSize = NSMakeSize(840, 540);
    [win center];

    self = [super initWithWindow:win];
    if (self) {
        win.delegate = self;
        _modules = [modules copy];
        NSMutableDictionary *map = [NSMutableDictionary dictionary];
        for (id<FLSidebarModule> m in _modules) {
            map[m.moduleId] = m;
        }
        _moduleMap = [map copy];

        [self buildShellLayout];
        [self installEscapeMonitor];

        if (_modules.count > 0) {
            [self selectModuleWithId:_modules.firstObject.moduleId];
        }
    }
    return self;
}

- (void)dealloc {
    if (self.localKeyMonitor) {
        [NSEvent removeMonitor:self.localKeyMonitor];
        self.localKeyMonitor = nil;
    }
}

- (void)buildShellLayout {
    NSView *root = self.window.contentView;

    self.sidebarView = [[FLSidebarView alloc] initWithFrame:NSZeroRect];
    self.sidebarView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.sidebarView setModules:self.modules];
    __weak typeof(self) weakSelf = self;
    self.sidebarView.onSelectModule = ^(NSString *moduleId) {
        [weakSelf selectModuleWithId:moduleId];
    };
    self.sidebarView.onLivePillClicked = ^{
        if (weakSelf.onLivePillClicked) weakSelf.onLivePillClicked();
    };
    self.sidebarView.onSelectLanguage = ^(NSString *language) {
        if (weakSelf.onSelectLanguage) weakSelf.onSelectLanguage(language);
    };
    [root addSubview:self.sidebarView];

    self.contentContainer = [[NSView alloc] initWithFrame:NSZeroRect];
    self.contentContainer.translatesAutoresizingMaskIntoConstraints = NO;
    self.contentContainer.wantsLayer = YES;
    self.contentContainer.layer.backgroundColor = [FLTheme canvasBackgroundColor].CGColor;
    [root addSubview:self.contentContainer];

    [NSLayoutConstraint activateConstraints:@[
        [self.sidebarView.topAnchor constraintEqualToAnchor:root.topAnchor],
        [self.sidebarView.leadingAnchor constraintEqualToAnchor:root.leadingAnchor],
        [self.sidebarView.bottomAnchor constraintEqualToAnchor:root.bottomAnchor],
        [self.sidebarView.widthAnchor constraintEqualToConstant:216],

        [self.contentContainer.topAnchor constraintEqualToAnchor:root.topAnchor],
        [self.contentContainer.leadingAnchor constraintEqualToAnchor:self.sidebarView.trailingAnchor],
        [self.contentContainer.trailingAnchor constraintEqualToAnchor:root.trailingAnchor],
        [self.contentContainer.bottomAnchor constraintEqualToAnchor:root.bottomAnchor]
    ]];
}

- (void)installEscapeMonitor {
    __weak typeof(self) weakSelf = self;
    self.localKeyMonitor = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown
                                                                 handler:^NSEvent *(NSEvent *event) {
        if (event.keyCode != 53) return event; // Esc
        __strong typeof(weakSelf) s = weakSelf;
        if (!s || !s.window || !s.window.isKeyWindow) return event;

        if (s.activeDetailViewController) {
            if ([s.activeDetailViewController conformsToProtocol:@protocol(FLSidebarModule)] &&
                [s.activeDetailViewController respondsToSelector:@selector(handleEscapeKey)]) {
                if ([(id<FLSidebarModule>)s.activeDetailViewController handleEscapeKey]) {
                    return event;
                }
            } else if ([s.activeDetailViewController respondsToSelector:@selector(handleEscapeKey)]) {
                BOOL consumedByEditor = ((BOOL (*)(id, SEL))[s.activeDetailViewController methodForSelector:@selector(handleEscapeKey)])(s.activeDetailViewController, @selector(handleEscapeKey));
                if (consumedByEditor) return event;
            }
            [s dismissDetailViewController];
            return nil;
        }

        id<FLSidebarModule> mod = s.activeModuleId ? s.moduleMap[s.activeModuleId] : nil;
        if (mod && [mod respondsToSelector:@selector(handleEscapeKey)]) {
            if ([mod handleEscapeKey]) {
                return nil;
            }
        }
        return event;
    }];
}

- (void)mountViewController:(NSViewController *)vc {
    for (NSView *sub in [self.contentContainer.subviews copy]) {
        [sub removeFromSuperview];
    }
    NSView *v = vc.view;
    v.translatesAutoresizingMaskIntoConstraints = NO;
    [self.contentContainer addSubview:v];
    [NSLayoutConstraint activateConstraints:@[
        [v.topAnchor constraintEqualToAnchor:self.contentContainer.topAnchor],
        [v.leadingAnchor constraintEqualToAnchor:self.contentContainer.leadingAnchor],
        [v.trailingAnchor constraintEqualToAnchor:self.contentContainer.trailingAnchor],
        [v.bottomAnchor constraintEqualToAnchor:self.contentContainer.bottomAnchor]
    ]];
}

- (void)selectModuleWithId:(NSString *)moduleId {
    id<FLSidebarModule> next = self.moduleMap[moduleId];
    if (!next) return;

    if (self.activeDetailViewController) {
        if ([self.activeDetailViewController respondsToSelector:@selector(moduleWillDisappear)]) {
            [(id<FLSidebarModule>)self.activeDetailViewController moduleWillDisappear];
        }
        self.activeDetailViewController = nil;
    }

    if (self.activeModuleId && ![self.activeModuleId isEqualToString:moduleId]) {
        id<FLSidebarModule> prev = self.moduleMap[self.activeModuleId];
        if (prev && [prev respondsToSelector:@selector(moduleWillDisappear)]) {
            [prev moduleWillDisappear];
        }
    }

    [self.window makeFirstResponder:nil];
    self.activeModuleId = moduleId;
    [self.sidebarView setSelectedModuleId:moduleId];
    [self mountViewController:next.viewController];

    if ([next respondsToSelector:@selector(moduleWillAppear)]) {
        [next moduleWillAppear];
    }
}

- (void)presentDetailViewController:(NSViewController *)detailVC underModuleId:(NSString *)moduleId {
    if (self.activeDetailViewController &&
        [self.activeDetailViewController respondsToSelector:@selector(moduleWillDisappear)]) {
        [(id<FLSidebarModule>)self.activeDetailViewController moduleWillDisappear];
    }

    if (moduleId.length && ![self.activeModuleId isEqualToString:moduleId]) {
        id<FLSidebarModule> prev = self.activeModuleId ? self.moduleMap[self.activeModuleId] : nil;
        if (prev && [prev respondsToSelector:@selector(moduleWillDisappear)]) {
            [prev moduleWillDisappear];
        }
        self.activeModuleId = moduleId;
        [self.sidebarView setSelectedModuleId:moduleId];
    }

    [self.window makeFirstResponder:nil];
    self.activeDetailViewController = detailVC;
    [self mountViewController:detailVC];

    if ([detailVC respondsToSelector:@selector(moduleWillAppear)]) {
        [(id<FLSidebarModule>)detailVC moduleWillAppear];
    }
}

- (void)dismissDetailViewController {
    if (!self.activeDetailViewController) return;
    if ([self.activeDetailViewController respondsToSelector:@selector(moduleWillDisappear)]) {
        [(id<FLSidebarModule>)self.activeDetailViewController moduleWillDisappear];
    }
    self.activeDetailViewController = nil;
    NSString *modId = self.activeModuleId ?: self.modules.firstObject.moduleId;
    if (modId) {
        [self selectModuleWithId:modId];
    }
}

- (void)updateSidebarLiveStatus:(FLLiveStatus *)status activeGame:(nullable FLGameEntry *)game {
    [self.sidebarView updateLiveStatus:status activeGame:game];
}

- (void)setSidebarActiveIndicator:(BOOL)active forModuleId:(NSString *)moduleId {
    [self.sidebarView setActiveIndicator:active forModuleId:moduleId];
}

- (void)notifyActiveContentLiveRefresh {
    if (self.activeDetailViewController) {
        if ([self.activeDetailViewController respondsToSelector:@selector(refreshLiveState)]) {
            [(id<FLSidebarModule>)self.activeDetailViewController refreshLiveState];
        }
        return;
    }
    id<FLSidebarModule> mod = self.activeModuleId ? self.moduleMap[self.activeModuleId] : nil;
    if (mod && [mod respondsToSelector:@selector(refreshLiveState)]) {
        [mod refreshLiveState];
    }
}

- (void)applyTheme {
    self.window.appearance = [FLTheme preferredAppearance];
    self.window.backgroundColor = [FLTheme canvasBackgroundColor];
    self.contentContainer.layer.backgroundColor = [FLTheme canvasBackgroundColor].CGColor;

    [self.sidebarView applyTheme];

    if (self.activeDetailViewController) {
        if ([self.activeDetailViewController respondsToSelector:@selector(applyTheme)]) {
            [(id<FLSidebarModule>)self.activeDetailViewController applyTheme];
        } else if (self.activeDetailViewController.isViewLoaded) {
            [FLTheme refreshThemedSurfaceHierarchy:self.activeDetailViewController.view];
        }
    }
    for (id<FLSidebarModule> mod in self.modules) {
        if (!mod.viewController.isViewLoaded) continue;
        if ([mod respondsToSelector:@selector(applyTheme)]) {
            [mod applyTheme];
        } else {
            [FLTheme refreshThemedSurfaceHierarchy:mod.viewController.view];
        }
    }
}

- (void)applyLanguage {
    [self.sidebarView applyLanguage];
    if (self.activeDetailViewController &&
        [self.activeDetailViewController respondsToSelector:@selector(applyLanguage)]) {
        [(id<FLSidebarModule>)self.activeDetailViewController applyLanguage];
    }
    for (id<FLSidebarModule> mod in self.modules) {
        if (!mod.viewController.isViewLoaded) continue;
        if ([mod respondsToSelector:@selector(applyLanguage)]) {
            [mod applyLanguage];
        }
    }
}

- (void)showWindowAndActivate {
    [self.window makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];
    if (self.onVisibilityChanged) self.onVisibilityChanged(YES);
}

- (void)hideWindow {
    [self.window orderOut:nil];
    if (self.onVisibilityChanged) self.onVisibilityChanged(NO);
}

- (void)windowWillClose:(NSNotification *)notification {
    (void)notification;
    if (self.onVisibilityChanged) self.onVisibilityChanged(NO);
}

@end
