#import "FLAppCoordinator.h"
#import "FLGameStore.h"
#import "FLHardwareMonitor.h"
#import "FLHotkeyService.h"
#import "FLProcessLauncher.h"
#import "FLPolicyEngine.h"

#import "FLMainWindowController.h"
#import "FLStatusBarController.h"
#import "FLLibraryViewController.h"
#import "FLGameDetailViewController.h"
#import "FLHotkeysViewController.h"
#import "FLEnergyThermalViewController.h"
#import "FLThemesViewController.h"
#import "FLSteamImportViewController.h"
#import "FLTheme.h"
#import "FLLocalizer.h"
#import "FLControls.h"

@interface FLAppCoordinator ()
@property (nonatomic, strong) FLGameStore *store;
@property (nonatomic, strong) FLHardwareMonitor *hardware;
@property (nonatomic, strong) FLHotkeyService *hotkeys;
@property (nonatomic, strong) FLProcessLauncher *launcher;
@property (nonatomic, strong) FLPolicyEngine *engine;

@property (nonatomic, strong) FLMainWindowController *windowController;
@property (nonatomic, strong) FLStatusBarController *statusBarController;
@property (nonatomic, strong) NSWindow *langPickerWindow;

@property (nonatomic, strong) FLLibraryViewController *libraryVC;
@property (nonatomic, strong) FLHotkeysViewController *hotkeysVC;
@property (nonatomic, strong) FLEnergyThermalViewController *energyVC;
@property (nonatomic, strong) FLThemesViewController *themesVC;
@property (nonatomic, strong) FLSteamImportViewController *steamImportVC;
@property (nonatomic, strong, nullable) id wakeObserver;
@end

@implementation FLAppCoordinator

- (void)dealloc {
    if (self.wakeObserver) {
        [[[NSWorkspace sharedWorkspace] notificationCenter] removeObserver:self.wakeObserver];
        self.wakeObserver = nil;
    }
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    (void)notification;

    NSArray<NSString *> *args = [[NSProcessInfo processInfo] arguments];
    BOOL ephemeral = [args containsObject:@"--auto"];
    pid_t gamePid = -1;
    NSUInteger idx = [args indexOfObject:@"--gamepid"];
    if (idx != NSNotFound && idx + 1 < args.count) {
        gamePid = [args[idx + 1] intValue];
    }

    self.store = [[FLGameStore alloc] init];
    [self.store load];

    BOOL needsLanguagePicker = (self.store.settings.language.length == 0);
    if (!needsLanguagePicker) {
        [FLLocalizer setCurrentLanguage:self.store.settings.language];
    } else {
        NSArray<NSString *> *pref = [NSLocale preferredLanguages];
        NSString *first = pref.firstObject ?: @"en";
        [FLLocalizer setCurrentLanguage:[first hasPrefix:@"es"] ? @"es" : @"en"];
    }

    self.hardware = [[FLHardwareMonitor alloc] init];
    self.hotkeys = [[FLHotkeyService alloc] init];
    self.launcher = [[FLProcessLauncher alloc] init];

    self.engine = [[FLPolicyEngine alloc] initWithStore:self.store
                                               hardware:self.hardware
                                                hotkeys:self.hotkeys
                                               launcher:self.launcher];
    self.engine.ephemeralMode = ephemeral;
    self.engine.autoGamePid = gamePid;

    [self setupMainMenu];
    [self setupModulesAndShell];
    [self wireEngineAndControllers];

    [self.engine start];
    [self refreshAppManagementPermissionAsync];

    __weak typeof(self) weakSelf = self;
    self.wakeObserver = [[[NSWorkspace sharedWorkspace] notificationCenter]
        addObserverForName:NSWorkspaceDidWakeNotification
                    object:nil
                     queue:[NSOperationQueue mainQueue]
                usingBlock:^(NSNotification * _Nonnull note) {
                    (void)note;
                    __strong typeof(weakSelf) s = weakSelf;
                    if (!s) return;
                    [s.store invalidateLiveStatusCache];
                    [s.engine pollNow];
                    [s.windowController notifyActiveContentLiveRefresh];
                }];

    if (!ephemeral) {
        if (needsLanguagePicker) {
            [self presentFirstLaunchLanguagePicker];
        } else {
            [self.windowController showWindowAndActivate];
        }
    }
}

- (void)refreshAppManagementPermissionAsync {
    NSMutableArray<NSString *> *paths = [NSMutableArray array];
    for (FLGameEntry *g in self.store.games) {
        if (g.appPath.length > 0) [paths addObject:g.appPath];
    }
    FLWrapperService *ws = self.store.wrapperService;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        [ws checkAppManagementPermissionWithProbePaths:paths];
    });
}

- (void)applicationDidBecomeActive:(NSNotification *)notification {
    (void)notification;
    [self.engine refreshHotkeys];
    [self.windowController notifyActiveContentLiveRefresh];
    [self refreshAppManagementPermissionAsync];
}

- (BOOL)applicationShouldHandleReopen:(NSApplication *)sender hasVisibleWindows:(BOOL)flag {
    (void)sender; (void)flag;
    self.engine.ephemeralMode = NO;
    [self.windowController showWindowAndActivate];
    [self.engine updatePollingCadence];
    return YES;
}

- (void)setupMainMenu {
    NSMenu *mainMenu = [[NSMenu alloc] init];

    NSMenuItem *appItem = [[NSMenuItem alloc] init];
    NSMenu *appMenu = [[NSMenu alloc] initWithTitle:@"FrameLimiterV"];
    [appMenu addItemWithTitle:FLLoc(@"menu.shortcuts") action:@selector(openHotkeysFromMenu:) keyEquivalent:@","];
    [appMenu addItem:[NSMenuItem separatorItem]];
    [appMenu addItemWithTitle:FLLoc(@"menu.hide") action:@selector(hide:) keyEquivalent:@"h"];
    [appMenu addItem:[NSMenuItem separatorItem]];
    [appMenu addItemWithTitle:FLLoc(@"menu.quit") action:@selector(terminate:) keyEquivalent:@"q"];
    appItem.submenu = appMenu;
    [mainMenu addItem:appItem];

    NSMenuItem *editItem = [[NSMenuItem alloc] init];
    NSMenu *editMenu = [[NSMenu alloc] initWithTitle:FLLoc(@"menu.edit")];
    [editMenu addItemWithTitle:FLLoc(@"menu.cut") action:@selector(cut:) keyEquivalent:@"x"];
    [editMenu addItemWithTitle:FLLoc(@"menu.copy") action:@selector(copy:) keyEquivalent:@"c"];
    [editMenu addItemWithTitle:FLLoc(@"menu.paste") action:@selector(paste:) keyEquivalent:@"v"];
    [editMenu addItemWithTitle:FLLoc(@"menu.selectall") action:@selector(selectAll:) keyEquivalent:@"a"];
    editItem.submenu = editMenu;
    [mainMenu addItem:editItem];

    NSMenuItem *winItem = [[NSMenuItem alloc] init];
    NSMenu *winMenu = [[NSMenu alloc] initWithTitle:FLLoc(@"menu.window")];
    [winMenu addItemWithTitle:FLLoc(@"menu.close") action:@selector(performClose:) keyEquivalent:@"w"];
    [winMenu addItemWithTitle:FLLoc(@"menu.minimize") action:@selector(performMiniaturize:) keyEquivalent:@"m"];
    winItem.submenu = winMenu;
    [mainMenu addItem:winItem];

    [NSApp setMainMenu:mainMenu];
}

- (void)applyLanguage {
    [self setupMainMenu];
    [self.windowController applyLanguage];
    [self.statusBarController applyLanguage];
}

- (void)presentFirstLaunchLanguagePicker {
    NSWindow *w = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 420, 226)
                                              styleMask:(NSWindowStyleMaskTitled | NSWindowStyleMaskFullSizeContentView)
                                                backing:NSBackingStoreBuffered
                                                  defer:NO];
    w.titlebarAppearsTransparent = YES;
    w.titleVisibility = NSWindowTitleHidden;
    w.appearance = [FLTheme preferredAppearance];
    w.backgroundColor = [FLTheme canvasBackgroundColor];
    [w center];

    NSView *root = w.contentView;

    NSTextField *brand = [NSTextField labelWithString:@"FrameLimiterV"];
    brand.translatesAutoresizingMaskIntoConstraints = NO;
    brand.font = [NSFont systemFontOfSize:13 weight:NSFontWeightSemibold];
    brand.textColor = [FLTheme textSecondaryColor];
    [root addSubview:brand];

    NSTextField *title = [NSTextField labelWithString:@"Choose your language / Elige tu idioma"];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    title.font = [NSFont systemFontOfSize:18 weight:NSFontWeightBold];
    title.textColor = [FLTheme textPrimaryColor];
    title.alignment = NSTextAlignmentCenter;
    [root addSubview:title];

    NSTextField *sub = [NSTextField wrappingLabelWithString:@"You can switch between English and Español anytime.\nPuedes cambiar entre Español e English en cualquier momento."];
    sub.translatesAutoresizingMaskIntoConstraints = NO;
    sub.font = [NSFont systemFontOfSize:12 weight:NSFontWeightRegular];
    sub.textColor = [FLTheme textSecondaryColor];
    sub.alignment = NSTextAlignmentCenter;
    [root addSubview:sub];

    FLActionButton *enBtn = [[FLActionButton alloc] initWithTitle:@"English"];
    enBtn.translatesAutoresizingMaskIntoConstraints = NO;
    enBtn.font = [NSFont systemFontOfSize:14 weight:NSFontWeightSemibold];
    enBtn.bgColor = [FLTheme primaryButtonBgColor];
    enBtn.borderColor = nil;
    enBtn.titleColor = [FLTheme primaryButtonTextColor];
    enBtn.tag = 0;
    [enBtn applyStyle];
    enBtn.target = self;
    enBtn.action = @selector(languagePickerButtonClicked:);
    [root addSubview:enBtn];

    FLActionButton *esBtn = [[FLActionButton alloc] initWithTitle:@"Español"];
    esBtn.translatesAutoresizingMaskIntoConstraints = NO;
    esBtn.font = [NSFont systemFontOfSize:14 weight:NSFontWeightSemibold];
    esBtn.bgColor = [FLTheme secondaryButtonBgColor];
    esBtn.borderColor = [FLTheme secondaryButtonBorderColor];
    esBtn.titleColor = [FLTheme secondaryButtonTextColor];
    esBtn.tag = 1;
    [esBtn applyStyle];
    esBtn.target = self;
    esBtn.action = @selector(languagePickerButtonClicked:);
    [root addSubview:esBtn];

    [NSLayoutConstraint activateConstraints:@[
        [brand.topAnchor constraintEqualToAnchor:root.topAnchor constant:22],
        [brand.centerXAnchor constraintEqualToAnchor:root.centerXAnchor],

        [title.topAnchor constraintEqualToAnchor:brand.bottomAnchor constant:8],
        [title.centerXAnchor constraintEqualToAnchor:root.centerXAnchor],
        [title.leadingAnchor constraintGreaterThanOrEqualToAnchor:root.leadingAnchor constant:24],
        [title.trailingAnchor constraintLessThanOrEqualToAnchor:root.trailingAnchor constant:-24],

        [sub.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:8],
        [sub.leadingAnchor constraintEqualToAnchor:root.leadingAnchor constant:28],
        [sub.trailingAnchor constraintEqualToAnchor:root.trailingAnchor constant:-28],

        [enBtn.topAnchor constraintEqualToAnchor:sub.bottomAnchor constant:20],
        [enBtn.leadingAnchor constraintEqualToAnchor:root.leadingAnchor constant:36],
        [enBtn.heightAnchor constraintEqualToConstant:38],

        [esBtn.topAnchor constraintEqualToAnchor:enBtn.topAnchor],
        [esBtn.leadingAnchor constraintEqualToAnchor:enBtn.trailingAnchor constant:14],
        [esBtn.trailingAnchor constraintEqualToAnchor:root.trailingAnchor constant:-36],
        [esBtn.widthAnchor constraintEqualToAnchor:enBtn.widthAnchor],
        [esBtn.heightAnchor constraintEqualToConstant:38]
    ]];

    self.langPickerWindow = w;
    [w makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];
}

- (void)languagePickerButtonClicked:(FLActionButton *)sender {
    NSString *lang = (sender.tag == 1) ? @"es" : @"en";
    [FLLocalizer setCurrentLanguage:lang];
    self.store.settings.language = lang;
    [self.store saveSettings];

    [self.langPickerWindow orderOut:nil];
    self.langPickerWindow = nil;

    [self applyLanguage];
    [self.windowController showWindowAndActivate];
}

- (void)openHotkeysFromMenu:(id)sender {
    (void)sender;
    self.engine.ephemeralMode = NO;
    [self.windowController selectModuleWithId:@"hotkeys"];
    [self.windowController showWindowAndActivate];
}

- (void)setupModulesAndShell {
    [FLTheme applyThemeWithId:self.store.settings.themeId];
    NSString *resolvedId = [FLTheme currentTheme].themeId;
    if (![resolvedId isEqualToString:self.store.settings.themeId]) {
        self.store.settings.themeId = resolvedId;
        [self.store saveSettings];
    }

    self.libraryVC = [[FLLibraryViewController alloc] initWithPolicyEngine:self.engine];
    self.hotkeysVC = [[FLHotkeysViewController alloc] initWithPolicyEngine:self.engine];
    self.energyVC = [[FLEnergyThermalViewController alloc] initWithPolicyEngine:self.engine];
    self.themesVC = [[FLThemesViewController alloc] init];
    self.themesVC.selectedThemeId = [FLTheme currentTheme].themeId;
    self.steamImportVC = [[FLSteamImportViewController alloc] initWithPolicyEngine:self.engine];

    NSArray<id<FLSidebarModule>> *modules = @[
        self.libraryVC,
        self.hotkeysVC,
        self.energyVC,
        self.themesVC,
        self.steamImportVC
    ];
    self.windowController = [[FLMainWindowController alloc] initWithModules:modules];
    self.statusBarController = [[FLStatusBarController alloc] initWithPolicyEngine:self.engine];
    [self refreshSidebarActiveIndicators];
}

- (void)refreshSidebarActiveIndicators {
    FLAppSettings *s = self.engine.store.settings;
    BOOL hotkeysOn = s.globalHotkeyEnabled;
    BOOL energyOn = (s.autoPowerProfileEnabled || s.thermalGuardEnabled);
    [self.windowController setSidebarActiveIndicator:hotkeysOn forModuleId:@"hotkeys"];
    [self.windowController setSidebarActiveIndicator:energyOn forModuleId:@"energy"];
    [self.windowController setSidebarActiveIndicator:NO forModuleId:@"library"];
    [self.windowController setSidebarActiveIndicator:NO forModuleId:@"themes"];
    [self.windowController setSidebarActiveIndicator:NO forModuleId:@"steam_import"];
}

- (nullable FLGameEntry *)currentlySelectedDetailGame {
    NSViewController *detail = self.windowController.activeDetailViewController;
    if ([detail isKindOfClass:[FLGameDetailViewController class]]) {
        return ((FLGameDetailViewController *)detail).game;
    }
    return nil;
}

- (void)presentDetailForGame:(FLGameEntry *)game {
    FLGameDetailViewController *detailVC = [[FLGameDetailViewController alloc] initWithPolicyEngine:self.engine
                                                                                               game:game];
    __weak typeof(self) weakSelf = self;
    detailVC.onBack = ^{
        [weakSelf.windowController dismissDetailViewController];
    };
    detailVC.onGameRemoved = ^{
        [weakSelf.windowController dismissDetailViewController];
    };
    detailVC.onOpenHotkeysSection = ^{
        [weakSelf.windowController selectModuleWithId:@"hotkeys"];
    };
    detailVC.onOpenEnergySection = ^{
        [weakSelf.windowController selectModuleWithId:@"energy"];
    };
    detailVC.onRequestHideWindowForLaunch = ^{
        [weakSelf.windowController hideWindow];
    };
    [self.windowController presentDetailViewController:detailVC underModuleId:@"library"];
}

- (void)wireEngineAndControllers {
    __weak typeof(self) weakSelf = self;

    self.libraryVC.onSelectGame = ^(FLGameEntry *game) {
        [weakSelf presentDetailForGame:game];
    };
    self.libraryVC.onRequestSteamImport = ^{
        [weakSelf.windowController selectModuleWithId:@"steam_import"];
    };

    self.steamImportVC.onImportedGames = ^{
        [weakSelf.windowController selectModuleWithId:@"library"];
    };

    self.themesVC.onSelectThemeId = ^(NSString *themeId) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        s.store.settings.themeId = themeId;
        [s.store saveSettings];
        [FLTheme applyThemeWithId:themeId];
        [s.windowController applyTheme];
        [s.statusBarController applyTheme];
    };
    self.themesVC.onActiveThemeFallbackToDefault = ^(NSString *fallbackThemeId) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        NSString *safeId = fallbackThemeId.length > 0 ? fallbackThemeId : @"obsidiana";
        [FLTheme applyThemeWithId:safeId];
        s.store.settings.themeId = [FLTheme currentTheme].themeId;
        [s.store saveSettings];
        [s.windowController applyTheme];
        [s.statusBarController applyTheme];
    };

    self.windowController.onLivePillClicked = ^{
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        FLGameEntry *active = [s.engine activeRunningGame];
        if (active) [s presentDetailForGame:active];
    };
    self.windowController.onVisibilityChanged = ^(BOOL visible) {
        (void)visible;
        [weakSelf.engine updatePollingCadence];
    };
    self.windowController.onSelectLanguage = ^(NSString *language) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        [FLLocalizer setCurrentLanguage:language];
        s.store.settings.language = [FLLocalizer currentLanguage];
        [s.store saveSettings];
        [s applyLanguage];
    };

    self.statusBarController.selectedGameProvider = ^FLGameEntry * _Nullable {
        return [weakSelf currentlySelectedDetailGame];
    };
    self.statusBarController.onOpenLibrary = ^{
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        s.engine.ephemeralMode = NO;
        [s.windowController selectModuleWithId:@"library"];
        [s.windowController showWindowAndActivate];
        [s.engine updatePollingCadence];
    };
    self.statusBarController.onOpenSettings = ^{
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        s.engine.ephemeralMode = NO;
        [s.windowController selectModuleWithId:@"hotkeys"];
        [s.windowController showWindowAndActivate];
        [s.engine updatePollingCadence];
    };
    self.statusBarController.onOpenGameDetail = ^(FLGameEntry *game) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        s.engine.ephemeralMode = NO;
        [s presentDetailForGame:game];
        [s.windowController showWindowAndActivate];
        [s.engine updatePollingCadence];
    };

    self.engine.fallbackSelectedGameProvider = ^FLGameEntry * _Nullable {
        return [weakSelf currentlySelectedDetailGame];
    };
    self.engine.windowVisibleProvider = ^BOOL {
        __strong typeof(weakSelf) s = weakSelf;
        return (s && s.windowController.window && s.windowController.window.isVisible);
    };
    self.engine.onLiveStateChanged = ^(FLLiveStatus *status, BOOL pidChanged, BOOL appChanged, BOOL fpsChanged) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        FLGameEntry *active = [s.engine activeRunningGame];
        [s.windowController updateSidebarLiveStatus:status activeGame:active];
        [s.statusBarController refresh];

        if (s.windowController.window.isVisible) {
            if (s.windowController.activeDetailViewController) {
                if (pidChanged || appChanged || fpsChanged) {
                    [s.windowController notifyActiveContentLiveRefresh];
                }
            } else if ([s.windowController.activeModuleId isEqualToString:@"library"]) {
                [s.libraryVC handleLiveUpdateWithPidChanged:pidChanged
                                                  appChanged:appChanged
                                                  fpsChanged:fpsChanged];
            }
        }
    };
    self.engine.onHardwareStateChanged = ^{
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        [s refreshSidebarActiveIndicators];
        [s.statusBarController refresh];
        [s.windowController notifyActiveContentLiveRefresh];
    };
    self.engine.onPolicyApplied = ^{
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        [s refreshSidebarActiveIndicators];
        [s.statusBarController refresh];
        [s.windowController notifyActiveContentLiveRefresh];
    };
    self.engine.onEphemeralGameExited = ^{
        [NSApp terminate:nil];
    };
}

@end
