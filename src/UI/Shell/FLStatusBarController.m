#import "FLStatusBarController.h"
#import "FLPolicyEngine.h"
#import "FLGameStore.h"
#import "FLProcessLauncher.h"
#import "FLTheme.h"
#import "FLLocalizer.h"
#include <math.h>

@interface FLStatusBarController ()
@property (nonatomic, strong) FLPolicyEngine *engine;
@property (nonatomic, strong) NSStatusItem *statusItem;
@property (nonatomic, strong) NSMenuItem *infoItem;
@property (nonatomic, strong) NSArray<NSMenuItem *> *fpsItems;
@property (nonatomic, strong) NSMenuItem *customFpsItem;
@property (nonatomic, strong) NSMenuItem *bgToggleItem;
@property (nonatomic, strong) NSMenuItem *openGameConfigItem;
@property (nonatomic, strong) NSMenuItem *focusGameItem;
@property (nonatomic, strong) NSMenuItem *openLibraryItem;
@property (nonatomic, strong) NSMenuItem *openSettingsItem;
@property (nonatomic, strong) NSMenuItem *githubItem;
@property (nonatomic, strong) NSMenuItem *quitItem;
@end

@implementation FLStatusBarController

- (instancetype)initWithPolicyEngine:(FLPolicyEngine *)engine {
    self = [super init];
    if (self) {
        _engine = engine;
        [self buildStatusItem];
        [self refresh];
    }
    return self;
}

- (void)buildStatusItem {
    self.statusItem = [[NSStatusBar systemStatusBar] statusItemWithLength:NSVariableStatusItemLength];
    self.statusItem.button.title = @"FL";

    NSMenu *m = [[NSMenu alloc] init];

    self.infoItem = [[NSMenuItem alloc] initWithTitle:@"Sin juego activo" action:nil keyEquivalent:@""];
    self.infoItem.enabled = NO;
    [m addItem:self.infoItem];
    [m addItem:[NSMenuItem separatorItem]];

    NSArray<NSNumber *> *presets = @[@0, @60, @30, @20, @15];
    NSMutableArray<NSMenuItem *> *items = [NSMutableArray array];
    for (NSNumber *n in presets) {
        NSString *label = (n.integerValue == 0) ? @"Off" : [NSString stringWithFormat:@"%ld FPS", (long)n.integerValue];
        NSMenuItem *it = [[NSMenuItem alloc] initWithTitle:label
                                                    action:@selector(fpsItemClicked:)
                                             keyEquivalent:@""];
        it.target = self;
        it.representedObject = n;
        [m addItem:it];
        [items addObject:it];
    }
    self.fpsItems = items;

    self.customFpsItem = [[NSMenuItem alloc] initWithTitle:@"" action:nil keyEquivalent:@""];
    self.customFpsItem.hidden = YES;
    [m addItem:self.customFpsItem];

    [m addItem:[NSMenuItem separatorItem]];

    self.bgToggleItem = [[NSMenuItem alloc] initWithTitle:@"Límite en segundo plano"
                                                   action:@selector(bgToggleClicked:)
                                            keyEquivalent:@""];
    self.bgToggleItem.target = self;
    [m addItem:self.bgToggleItem];

    [m addItem:[NSMenuItem separatorItem]];

    self.openGameConfigItem = [[NSMenuItem alloc] initWithTitle:FLLoc(@"sb.open_game_cfg_fmt")
                                                         action:@selector(openActiveConfigClicked:)
                                                  keyEquivalent:@""];
    self.openGameConfigItem.target = self;
    self.openGameConfigItem.hidden = YES;
    [m addItem:self.openGameConfigItem];

    self.focusGameItem = [[NSMenuItem alloc] initWithTitle:FLLoc(@"sb.focus_game")
                                                    action:@selector(focusGameClicked:)
                                             keyEquivalent:@""];
    self.focusGameItem.target = self;
    self.focusGameItem.hidden = YES;
    [m addItem:self.focusGameItem];

    self.openLibraryItem = [[NSMenuItem alloc] initWithTitle:FLLoc(@"sb.open_app")
                                                      action:@selector(openLibraryClicked:)
                                               keyEquivalent:@""];
    self.openLibraryItem.target = self;
    [m addItem:self.openLibraryItem];

    self.openSettingsItem = [[NSMenuItem alloc] initWithTitle:FLLoc(@"hk.title")
                                                       action:@selector(openSettingsClicked:)
                                                keyEquivalent:@""];
    self.openSettingsItem.target = self;
    [m addItem:self.openSettingsItem];

    [m addItem:[NSMenuItem separatorItem]];
    self.githubItem = [[NSMenuItem alloc] initWithTitle:FLLoc(@"sb.github")
                                                 action:@selector(openGitHubClicked:)
                                          keyEquivalent:@""];
    self.githubItem.target = self;
    [m addItem:self.githubItem];

    self.quitItem = [[NSMenuItem alloc] initWithTitle:FLLoc(@"sb.quit")
                                               action:@selector(terminate:)
                                        keyEquivalent:@"q"];
    [m addItem:self.quitItem];
    m.appearance = [FLTheme preferredAppearance];
    self.statusItem.menu = m;
}

- (void)applyTheme {
    if (self.statusItem.menu) {
        self.statusItem.menu.appearance = [FLTheme preferredAppearance];
    }
}

- (void)applyLanguage {
    self.focusGameItem.title = FLLoc(@"sb.focus_game");
    self.openLibraryItem.title = FLLoc(@"sb.open_app");
    self.openSettingsItem.title = FLLoc(@"hk.title");
    self.githubItem.title = FLLoc(@"sb.github");
    self.quitItem.title = FLLoc(@"sb.quit");
    [self refresh];
}

- (void)openGitHubClicked:(id)sender {
    (void)sender;
    NSURL *url = [NSURL URLWithString:@"https://github.com/valekshub/FrameLimiterV"];
    if (url) {
        [[NSWorkspace sharedWorkspace] openURL:url];
    }
}

- (void)fpsItemClicked:(NSMenuItem *)sender {
    NSInteger fps = [sender.representedObject integerValue];
    FLGameEntry *selected = self.selectedGameProvider ? self.selectedGameProvider() : nil;
    FLGameEntry *target = [self.engine activeRunningGame] ?: selected;
    [self.engine applyManualFps:fps forGame:target];
}

- (void)bgToggleClicked:(id)sender {
    (void)sender;
    FLGameEntry *selected = self.selectedGameProvider ? self.selectedGameProvider() : nil;
    FLGameEntry *g = [self.engine activeRunningGame] ?: selected;
    if (!g) return;
    [self.engine setBackgroundEnabled:!g.bgLimitEnabled fps:g.bgFps forGame:g];
}

- (void)openActiveConfigClicked:(id)sender {
    (void)sender;
    FLGameEntry *g = [self.engine activeRunningGame];
    if (g && self.onOpenGameDetail) self.onOpenGameDetail(g);
}

- (void)focusGameClicked:(id)sender {
    (void)sender;
    if (self.engine.liveStatus.active && self.engine.liveStatus.pid > 0) {
        [self.engine.launcher focusProcessWithPID:self.engine.liveStatus.pid];
    }
}

- (void)openLibraryClicked:(id)sender {
    (void)sender;
    if (self.onOpenLibrary) self.onOpenLibrary();
}

- (void)openSettingsClicked:(id)sender {
    (void)sender;
    if (self.onOpenSettings) self.onOpenSettings();
}

- (void)refresh {
    FLLiveStatus *live = self.engine.liveStatus;
    FLGameEntry *active = [self.engine activeRunningGame];
    FLGameEntry *selected = self.selectedGameProvider ? self.selectedGameProvider() : nil;
    NSInteger currentTarget = -1;

    if (live.active) {
        int measured = (int)llround(live.measuredFps);
        self.statusItem.button.title = self.engine.thermalThrottleActive
            ? [NSString stringWithFormat:@"🔥 %d FPS", measured]
            : [NSString stringWithFormat:@"%d FPS", measured];
        NSString *gName = active ? active.name : FLLoc(@"sb.active_game_fallback");
        self.infoItem.title = [NSString stringWithFormat:@"%@ · %d FPS", gName, measured];
        currentTarget = live.targetFps;

        self.focusGameItem.hidden = NO;
        if (active) {
            self.openGameConfigItem.title = [NSString stringWithFormat:FLLoc(@"sb.open_game_cfg_fmt"), active.name];
            self.openGameConfigItem.hidden = NO;
        } else {
            self.openGameConfigItem.hidden = YES;
        }
    } else {
        self.statusItem.button.title = @"FL";
        self.infoItem.title = FLLoc(@"sb.no_active_game");
        self.focusGameItem.hidden = YES;
        self.openGameConfigItem.hidden = YES;
        if (selected) {
            currentTarget = [selected effectiveFps];
        }
    }

    BOOL matchedPreset = NO;
    for (NSMenuItem *it in self.fpsItems) {
        NSInteger v = [it.representedObject integerValue];
        BOOL on = (v == currentTarget);
        it.state = on ? NSControlStateValueOn : NSControlStateValueOff;
        if (on) matchedPreset = YES;
    }

    if (!matchedPreset && currentTarget > 0) {
        self.customFpsItem.title = [NSString stringWithFormat:FLLoc(@"sb.fps_custom_fmt"), (long)currentTarget];
        self.customFpsItem.state = NSControlStateValueOn;
        self.customFpsItem.hidden = NO;
    } else {
        self.customFpsItem.hidden = YES;
    }

    FLGameEntry *ref = active ?: selected;
    if (ref) {
        self.bgToggleItem.hidden = NO;
        self.bgToggleItem.title = [NSString stringWithFormat:FLLoc(@"sb.bg_fmt"), (long)ref.bgFps];
        self.bgToggleItem.state = ref.bgLimitEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    } else {
        self.bgToggleItem.hidden = YES;
    }
}

@end
