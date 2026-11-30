#import "FLLibraryViewController.h"
#import "FLPolicyEngine.h"
#import "FLGameStore.h"
#import "FLBundleInspector.h"
#import "FLWrapperService.h"
#import "FLControls.h"
#import "FLGameCardItem.h"
#import "FLTheme.h"
#import "FLLocalizer.h"
#import <QuartzCore/QuartzCore.h>

@interface FLDashedCardView : NSView <FLThemeable>
@property (nonatomic, strong) CAShapeLayer *dashBorder;
@end

@implementation FLDashedCardView
- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        self.wantsLayer = YES;
        self.layer.cornerRadius = 16.0;

        _dashBorder = [CAShapeLayer layer];
        _dashBorder.fillColor = [NSColor clearColor].CGColor;
        _dashBorder.lineWidth = 1.5;
        _dashBorder.lineDashPattern = @[@6, @5];
        [self.layer addSublayer:_dashBorder];
        [self applyTheme];
    }
    return self;
}
- (void)applyTheme {
    self.layer.backgroundColor = [FLTheme dashedCardBgColor].CGColor;
    self.dashBorder.strokeColor = [FLTheme dashedCardBorderColor].CGColor;
}
- (void)layout {
    [super layout];
    CGRect inset = CGRectInset(self.bounds, 1.0, 1.0);
    CGPathRef path = CGPathCreateWithRoundedRect(inset, 15.0, 15.0, NULL);
    self.dashBorder.path = path;
    CGPathRelease(path);
    self.dashBorder.frame = self.bounds;
}
@end

@interface FLAddGameCardItem : NSCollectionViewItem
@property (nonatomic, copy) void (^onAddClicked)(void);
@property (nonatomic, strong) NSImageView *plusIcon;
@property (nonatomic, strong) NSTextField *captionLabel;
@end

@implementation FLAddGameCardItem
- (void)loadView {
    NSView *root = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 186, 224)];
    self.view = root;

    FLDashedCardView *box = [[FLDashedCardView alloc] initWithFrame:NSZeroRect];
    box.translatesAutoresizingMaskIntoConstraints = NO;
    [root addSubview:box];

    self.plusIcon = [[NSImageView alloc] init];
    self.plusIcon.translatesAutoresizingMaskIntoConstraints = NO;
    self.plusIcon.image = [NSImage imageWithSystemSymbolName:@"plus.circle" accessibilityDescription:@"Agregar juego"];
    self.plusIcon.symbolConfiguration = [NSImageSymbolConfiguration configurationWithPointSize:32 weight:NSFontWeightLight];
    self.plusIcon.contentTintColor = [FLTheme textSecondaryColor];
    [box addSubview:self.plusIcon];

    self.captionLabel = [NSTextField wrappingLabelWithString:FLLoc(@"lib.drop_card")];
    self.captionLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.captionLabel.font = [NSFont systemFontOfSize:12.5 weight:NSFontWeightMedium];
    self.captionLabel.textColor = [FLTheme textSecondaryColor];
    self.captionLabel.alignment = NSTextAlignmentCenter;
    [box addSubview:self.captionLabel];

    NSClickGestureRecognizer *tap = [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(cardTapped:)];
    [box addGestureRecognizer:tap];

    [NSLayoutConstraint activateConstraints:@[
        [box.leadingAnchor constraintEqualToAnchor:root.leadingAnchor constant:2],
        [box.trailingAnchor constraintEqualToAnchor:root.trailingAnchor constant:-2],
        [box.topAnchor constraintEqualToAnchor:root.topAnchor constant:2],
        [box.bottomAnchor constraintEqualToAnchor:root.bottomAnchor constant:-2],

        [self.plusIcon.centerXAnchor constraintEqualToAnchor:box.centerXAnchor],
        [self.plusIcon.centerYAnchor constraintEqualToAnchor:box.centerYAnchor constant:-22],

        [self.captionLabel.topAnchor constraintEqualToAnchor:self.plusIcon.bottomAnchor constant:10],
        [self.captionLabel.leadingAnchor constraintEqualToAnchor:box.leadingAnchor constant:14],
        [self.captionLabel.trailingAnchor constraintEqualToAnchor:box.trailingAnchor constant:-14]
    ]];
}
- (void)refreshThemeColors {
    self.plusIcon.contentTintColor = [FLTheme textSecondaryColor];
    self.captionLabel.stringValue = FLLoc(@"lib.drop_card");
    self.captionLabel.textColor = [FLTheme textSecondaryColor];
    [FLTheme refreshThemedSurfaceHierarchy:self.view];
}
- (void)cardTapped:(id)sender {
    (void)sender;
    if (self.onAddClicked) self.onAddClicked();
}
@end

@interface FLLibraryViewController () <NSCollectionViewDataSource>
@property (nonatomic, strong) FLPolicyEngine *engine;
@property (nonatomic, assign) BOOL removeMode;
@property (nonatomic, copy, nullable) NSArray<NSString *> *lastAppPaths;
@property (nonatomic, copy, nullable) NSArray<NSString *> *lastItemFingerprints;
@property (nonatomic, assign) BOOL lastShowAddCard;
@property (nonatomic, assign) BOOL diskRefreshInFlight;

@property (nonatomic, strong) NSTextField *titleLabel;
@property (nonatomic, strong) NSTextField *countLabel;
@property (nonatomic, strong) FLActionButton *addBtn;
@property (nonatomic, strong) FLActionButton *removeBtn;
@property (nonatomic, strong) NSCollectionView *collectionView;
@property (nonatomic, strong) NSView *emptyContainer;
@property (nonatomic, strong) NSImageView *emptyIcon;
@property (nonatomic, strong) NSTextField *emptyLabel;
@property (nonatomic, strong) NSView *permBanner;
@property (nonatomic, strong) NSLayoutConstraint *permBannerHeightConstraint;
@property (nonatomic, strong) NSTextField *permBannerLabel;
@property (nonatomic, strong) FLActionButton *permBannerBtn;
@property (nonatomic, strong) FLActionButton *steamBtn;
@end

@implementation FLLibraryViewController

- (instancetype)initWithPolicyEngine:(FLPolicyEngine *)engine {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _engine = engine;
    }
    return self;
}

- (NSString *)moduleId { return @"library"; }
- (NSString *)sidebarTitle { return FLLoc(@"sidebar.library"); }
- (NSString *)sidebarSymbolName { return @"books.vertical"; }
- (NSViewController *)viewController { return self; }

- (void)loadView {
    FLDropView *root = [[FLDropView alloc] initWithFrame:NSMakeRect(0, 0, 760, 620)];
    root.layer.backgroundColor = [FLTheme canvasBackgroundColor].CGColor;
    __weak typeof(self) weakSelf = self;
    root.onDropURLs = ^(NSArray<NSURL *> *urls) {
        [weakSelf addGamesFromURLs:urls];
    };
    self.view = root;
    [self buildUI];
}

- (void)buildUI {
    NSView *v = self.view;

    self.titleLabel = [NSTextField labelWithString:FLLoc(@"lib.title")];
    self.titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.titleLabel.font = [NSFont systemFontOfSize:30 weight:NSFontWeightBold];
    self.titleLabel.textColor = [FLTheme textPrimaryColor];
    [v addSubview:self.titleLabel];

    self.countLabel = [NSTextField labelWithString:[NSString stringWithFormat:FLLoc(@"lib.count_many"), 0UL]];
    self.countLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.countLabel.font = [NSFont systemFontOfSize:13.5 weight:NSFontWeightRegular];
    self.countLabel.textColor = [FLTheme textSecondaryColor];
    [v addSubview:self.countLabel];

    self.addBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"common.add")];
    self.addBtn.translatesAutoresizingMaskIntoConstraints = NO;
    self.addBtn.bgColor = [FLTheme primaryButtonBgColor];
    self.addBtn.borderColor = nil;
    self.addBtn.titleColor = [FLTheme primaryButtonTextColor];
    self.addBtn.font = [NSFont systemFontOfSize:13.5 weight:NSFontWeightSemibold];
    self.addBtn.toolTip = FLLoc(@"lib.add_tip");
    [self.addBtn applyStyle];
    self.addBtn.target = self;
    self.addBtn.action = @selector(addClicked:);
    [v addSubview:self.addBtn];

    self.removeBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"common.remove")];
    self.removeBtn.translatesAutoresizingMaskIntoConstraints = NO;
    self.removeBtn.font = [NSFont systemFontOfSize:13.5 weight:NSFontWeightMedium];
    self.removeBtn.toolTip = FLLoc(@"lib.remove_tip");
    [self.removeBtn applyStyle];
    self.removeBtn.target = self;
    self.removeBtn.action = @selector(toggleRemoveMode:);
    [v addSubview:self.removeBtn];

    NSCollectionViewFlowLayout *layout = [[NSCollectionViewFlowLayout alloc] init];
    layout.itemSize = NSMakeSize(186, 224);
    layout.minimumInteritemSpacing = 18;
    layout.minimumLineSpacing = 18;
    layout.sectionInset = NSEdgeInsetsMake(8, 32, 28, 32);

    self.collectionView = [[NSCollectionView alloc] init];
    self.collectionView.wantsLayer = YES;
    self.collectionView.collectionViewLayout = layout;
    self.collectionView.dataSource = self;
    self.collectionView.backgroundColors = @[[FLTheme canvasBackgroundColor]];
    [self.collectionView registerClass:[FLGameCardItem class] forItemWithIdentifier:@"FLGameCardItem"];
    [self.collectionView registerClass:[FLAddGameCardItem class] forItemWithIdentifier:@"FLAddGameCardItem"];

    NSScrollView *scroll = [[NSScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.documentView = self.collectionView;
    scroll.hasVerticalScroller = YES;
    scroll.autohidesScrollers = YES;
    scroll.drawsBackground = NO;
    [v addSubview:scroll];

    self.emptyContainer = [FLTheme makeCardView];
    [v addSubview:self.emptyContainer];

    self.emptyIcon = [[NSImageView alloc] init];
    self.emptyIcon.translatesAutoresizingMaskIntoConstraints = NO;
    self.emptyIcon.image = [NSImage imageWithSystemSymbolName:@"square.and.arrow.down.on.square"
                                     accessibilityDescription:nil];
    self.emptyIcon.symbolConfiguration = [NSImageSymbolConfiguration configurationWithPointSize:30 weight:NSFontWeightRegular];
    self.emptyIcon.contentTintColor = [FLTheme textSecondaryColor];
    [self.emptyContainer addSubview:self.emptyIcon];

    self.emptyLabel = [NSTextField labelWithString:FLLoc(@"lib.empty")];
    self.emptyLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.emptyLabel.font = [NSFont systemFontOfSize:13.5 weight:NSFontWeightRegular];
    self.emptyLabel.textColor = [FLTheme textSecondaryColor];
    self.emptyLabel.alignment = NSTextAlignmentCenter;
    self.emptyLabel.maximumNumberOfLines = 3;
    [self.emptyContainer addSubview:self.emptyLabel];

    self.steamBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"lib.import_steam_btn")];
    self.steamBtn.translatesAutoresizingMaskIntoConstraints = NO;
    self.steamBtn.font = [NSFont systemFontOfSize:13 weight:NSFontWeightSemibold];
    [self.steamBtn applyStyle];
    self.steamBtn.target = self;
    self.steamBtn.action = @selector(openSteamImportClicked:);
    [self.emptyContainer addSubview:self.steamBtn];

    self.permBanner = [FLTheme makeCardView];
    self.permBanner.translatesAutoresizingMaskIntoConstraints = NO;
    self.permBanner.layer.borderColor = [FLTheme accentAmberColor].CGColor;
    self.permBanner.layer.backgroundColor = [FLTheme pillAmberBgColor].CGColor;
    self.permBanner.hidden = YES;
    [v addSubview:self.permBanner];

    self.permBannerLabel = [NSTextField wrappingLabelWithString:FLLoc(@"perm.banner_msg")];
    self.permBannerLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.permBannerLabel.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    self.permBannerLabel.textColor = [FLTheme accentAmberColor];
    [self.permBanner addSubview:self.permBannerLabel];

    self.permBannerBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"perm.banner_btn")];
    self.permBannerBtn.translatesAutoresizingMaskIntoConstraints = NO;
    self.permBannerBtn.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightSemibold];
    [self.permBannerBtn applyStyle];
    self.permBannerBtn.target = self;
    self.permBannerBtn.action = @selector(openPrivacySettingsClicked:);
    [self.permBanner addSubview:self.permBannerBtn];

    [NSLayoutConstraint activateConstraints:@[
        [self.permBannerLabel.topAnchor constraintEqualToAnchor:self.permBanner.topAnchor constant:10],
        [self.permBannerLabel.leadingAnchor constraintEqualToAnchor:self.permBanner.leadingAnchor constant:14],
        [self.permBannerLabel.trailingAnchor constraintEqualToAnchor:self.permBannerBtn.leadingAnchor constant:-12],
        [self.permBannerLabel.bottomAnchor constraintEqualToAnchor:self.permBanner.bottomAnchor constant:-10],

        [self.permBannerBtn.centerYAnchor constraintEqualToAnchor:self.permBanner.centerYAnchor],
        [self.permBannerBtn.trailingAnchor constraintEqualToAnchor:self.permBanner.trailingAnchor constant:-14],
        [self.permBannerBtn.widthAnchor constraintEqualToConstant:190],
        [self.permBannerBtn.heightAnchor constraintEqualToConstant:28]
    ]];

    self.permBannerHeightConstraint = [self.permBanner.heightAnchor constraintEqualToConstant:0];

    [NSLayoutConstraint activateConstraints:@[
        [self.titleLabel.topAnchor constraintEqualToAnchor:v.topAnchor constant:40],
        [self.titleLabel.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:32],

        [self.countLabel.topAnchor constraintEqualToAnchor:self.titleLabel.bottomAnchor constant:4],
        [self.countLabel.leadingAnchor constraintEqualToAnchor:self.titleLabel.leadingAnchor],

        [self.removeBtn.centerYAnchor constraintEqualToAnchor:self.titleLabel.centerYAnchor constant:4],
        [self.removeBtn.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-32],
        [self.removeBtn.widthAnchor constraintEqualToConstant:100],
        [self.removeBtn.heightAnchor constraintEqualToConstant:34],

        [self.addBtn.centerYAnchor constraintEqualToAnchor:self.removeBtn.centerYAnchor],
        [self.addBtn.trailingAnchor constraintEqualToAnchor:self.removeBtn.leadingAnchor constant:-10],
        [self.addBtn.widthAnchor constraintEqualToConstant:112],
        [self.addBtn.heightAnchor constraintEqualToConstant:34],

        [self.permBanner.topAnchor constraintEqualToAnchor:self.countLabel.bottomAnchor constant:12],
        [self.permBanner.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:28],
        [self.permBanner.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-28],
        self.permBannerHeightConstraint,

        [scroll.topAnchor constraintEqualToAnchor:self.permBanner.bottomAnchor constant:10],
        [scroll.leadingAnchor constraintEqualToAnchor:v.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:v.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:v.bottomAnchor],

        [self.emptyContainer.centerXAnchor constraintEqualToAnchor:scroll.centerXAnchor],
        [self.emptyContainer.centerYAnchor constraintEqualToAnchor:scroll.centerYAnchor constant:-10],
        [self.emptyContainer.widthAnchor constraintEqualToConstant:430],

        [self.emptyIcon.topAnchor constraintEqualToAnchor:self.emptyContainer.topAnchor constant:24],
        [self.emptyIcon.centerXAnchor constraintEqualToAnchor:self.emptyContainer.centerXAnchor],

        [self.emptyLabel.topAnchor constraintEqualToAnchor:self.emptyIcon.bottomAnchor constant:12],
        [self.emptyLabel.leadingAnchor constraintEqualToAnchor:self.emptyContainer.leadingAnchor constant:24],
        [self.emptyLabel.trailingAnchor constraintEqualToAnchor:self.emptyContainer.trailingAnchor constant:-24],

        [self.steamBtn.topAnchor constraintEqualToAnchor:self.emptyLabel.bottomAnchor constant:16],
        [self.steamBtn.centerXAnchor constraintEqualToAnchor:self.emptyContainer.centerXAnchor],
        [self.steamBtn.widthAnchor constraintEqualToConstant:154],
        [self.steamBtn.heightAnchor constraintEqualToConstant:32],
        [self.steamBtn.bottomAnchor constraintEqualToAnchor:self.emptyContainer.bottomAnchor constant:-22]
    ]];

    [self syncCollectionDifferentially];
}

- (void)moduleWillAppear {
    [self syncCollectionDifferentially];

    if (!self.diskRefreshInFlight) {
        self.diskRefreshInFlight = YES;
        __weak typeof(self) weakSelf = self;
        [self.engine.store refreshDiskStatesAsyncWithCompletion:^(BOOL changed) {
            __strong typeof(weakSelf) s = weakSelf;
            if (!s) return;
            s.diskRefreshInFlight = NO;
            if (changed) {
                [s syncCollectionDifferentially];
            }
        }];
    }
}

- (void)moduleWillDisappear {
    if (self.removeMode) {
        self.removeMode = NO;
        [self updateRemoveButtonAppearance];
        [self syncCollectionDifferentially];
    }
}

- (void)refreshLiveState {
    [self syncCollectionDifferentially];
}

- (NSString *)fingerprintForGame:(FLGameEntry *)g live:(FLLiveStatus *)live {
    NSString *stdPath = [g.appPath stringByStandardizingPath] ?: @"";
    BOOL isActive = (!g.missingOnDisk && live.active && live.appPath.length > 0 &&
                     [live.appPath isEqualToString:stdPath]);
    int activeFps = isActive ? [live effectiveDisplayFps] : -1;
    int activeTarget = isActive ? live.targetFps : -1;
    int activeBg = (isActive && live.background) ? 1 : 0;
    NSString *backend = isActive ? (live.backend ?: @"") : @"";
    return [NSString stringWithFormat:@"%@|%@|%@|%ld|%@|%d|%d|%d|%d|%d|%d|%d|%d|%@",
            stdPath,
            g.name ?: @"",
            g.api ?: @"",
            (long)g.fpsPreset,
            g.customFps ?: @"",
            g.wrapperPresent ? 1 : 0,
            g.outdated ? 1 : 0,
            g.missingOnDisk ? 1 : 0,
            self.removeMode ? 1 : 0,
            isActive ? 1 : 0,
            activeFps,
            activeTarget,
            activeBg,
            backend];
}

- (void)syncCollectionDifferentially {
    NSArray<FLGameEntry *> *games = self.engine.store.games;
    NSUInteger count = games.count;
    NSString *countStr = (count == 1) ? FLLoc(@"lib.count_one") : [NSString stringWithFormat:FLLoc(@"lib.count_many"), (unsigned long)count];
    if (![self.countLabel.stringValue isEqualToString:countStr]) {
        self.countLabel.stringValue = countStr;
    }
    self.emptyContainer.hidden = (count > 0);
    self.removeBtn.enabled = (count > 0);
    self.removeBtn.alphaValue = (count > 0) ? 1.0 : 0.45;

    FLLiveStatus *live = self.engine.liveStatus;
    BOOL newShowAdd = [self showsAddPlaceholderCard];
    NSMutableArray<NSString *> *newPaths = [NSMutableArray arrayWithCapacity:count];
    NSMutableArray<NSString *> *newFingerprints = [NSMutableArray arrayWithCapacity:count];
    for (FLGameEntry *g in games) {
        [newPaths addObject:[g.appPath stringByStandardizingPath] ?: @""];
        [newFingerprints addObject:[self fingerprintForGame:g live:live]];
    }

    if (!self.lastAppPaths ||
        ![self.lastAppPaths isEqualToArray:newPaths] ||
        self.lastShowAddCard != newShowAdd) {
        self.lastAppPaths = [newPaths copy];
        self.lastItemFingerprints = [newFingerprints copy];
        self.lastShowAddCard = newShowAdd;
        [self.collectionView reloadData];
        return;
    }

    NSMutableSet<NSIndexPath *> *changedPaths = [NSMutableSet set];
    for (NSUInteger i = 0; i < count; i++) {
        if (![newFingerprints[i] isEqualToString:self.lastItemFingerprints[i]]) {
            [changedPaths addObject:[NSIndexPath indexPathForItem:(NSInteger)i inSection:0]];
        }
    }
    self.lastItemFingerprints = [newFingerprints copy];

    if (changedPaths.count > 0) {
        [self.collectionView reloadItemsAtIndexPaths:changedPaths];
    }
}

- (void)reloadFull {
    [self syncCollectionDifferentially];
}

- (void)handleLiveUpdateWithPidChanged:(BOOL)pidChanged
                             appChanged:(BOOL)appChanged
                             fpsChanged:(BOOL)fpsChanged {
    (void)pidChanged; (void)appChanged; (void)fpsChanged;
    [self syncCollectionDifferentially];
}

- (void)addClicked:(id)sender {
    (void)sender;
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.canChooseFiles = YES;
    panel.canChooseDirectories = YES;
    panel.allowsMultipleSelection = YES;
    panel.message = FLLoc(@"lib.panel_msg");
    NSString *steamDir = [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/Steam/steamapps/common"];
    if ([[NSFileManager defaultManager] fileExistsAtPath:steamDir]) {
        panel.directoryURL = [NSURL fileURLWithPath:steamDir];
    }
    if ([panel runModal] == NSModalResponseOK) {
        [self addGamesFromURLs:panel.URLs];
    }
}

- (void)openSteamImportClicked:(id)sender {
    (void)sender;
    if (self.onRequestSteamImport) self.onRequestSteamImport();
}

- (void)addGamesFromURLs:(NSArray<NSURL *> *)urls {
    FLGameStore *store = self.engine.store;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSMutableArray<NSArray<NSString *> *> *perUrlApps = [NSMutableArray array];
        NSMutableArray<NSString *> *urlNames = [NSMutableArray array];
        for (NSURL *u in urls) {
            [perUrlApps addObject:[store.inspector findAppBundlesInPath:u.path]];
            [urlNames addObject:u.lastPathComponent ?: u.path];
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            NSMutableArray<NSString *> *chosenApps = [NSMutableArray array];
            NSMutableArray<NSString *> *rejected = [NSMutableArray array];

            for (NSUInteger i = 0; i < perUrlApps.count; i++) {
                NSArray<NSString *> *apps = perUrlApps[i];
                if (apps.count == 0) {
                    [rejected addObject:[NSString stringWithFormat:FLLoc(@"lib.reject_not_mac"), urlNames[i]]];
                } else if (apps.count == 1) {
                    [chosenApps addObject:apps[0]];
                } else {
                    NSAlert *pick = [[NSAlert alloc] init];
                    pick.messageText = [NSString stringWithFormat:FLLoc(@"lib.multi_title"), urlNames[i]];
                    pick.informativeText = FLLoc(@"lib.multi_info");
                    [pick addButtonWithTitle:FLLoc(@"lib.add_btn")];
                    [pick addButtonWithTitle:FLLoc(@"lib.skip_btn")];
                    NSPopUpButton *pop = [[NSPopUpButton alloc] initWithFrame:NSMakeRect(0, 0, 320, 26) pullsDown:NO];
                    for (NSString *p in apps) {
                        [pop addItemWithTitle:[p lastPathComponent]];
                    }
                    pick.accessoryView = pop;
                    if ([pick runModal] == NSAlertFirstButtonReturn) {
                        [chosenApps addObject:apps[(NSUInteger)pop.indexOfSelectedItem]];
                    }
                }
            }

            if (chosenApps.count == 0) {
                if (rejected.count > 0) {
                    NSAlert *alert = [[NSAlert alloc] init];
                    alert.messageText = FLLoc(@"lib.reject_title");
                    alert.informativeText = [rejected componentsJoinedByString:@"\n"];
                    [alert runModal];
                }
                return;
            }

            dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
                NSMutableArray<FLBundleInspectionResult *> *inspected = [NSMutableArray array];
                NSMutableArray<NSString *> *archRejected = [NSMutableArray array];
                for (NSString *appPath in chosenApps) {
                    FLBundleInspectionResult *res = [store.inspector inspectAppBundle:appPath];
                    BOOL supportedArch = ([res.arch isEqualToString:@"arm64"] ||
                                          [res.arch isEqualToString:@"x86_64"] ||
                                          [res.arch isEqualToString:@"universal"]);
                    if (!res.validMachO || !supportedArch) {
                        [archRejected addObject:[NSString stringWithFormat:FLLoc(@"lib.reject_arch"), res.name]];
                    } else {
                        [inspected addObject:res];
                    }
                }

                dispatch_async(dispatch_get_main_queue(), ^{
                    BOOL addedAny = NO;
                    for (FLBundleInspectionResult *res in inspected) {
                        if ([store gameMatchingAppPath:res.appPath]) continue;
                        FLGameEntry *entry = [[FLGameEntry alloc] init];
                        [entry applyInspectionResult:res isNewEntry:YES];
                        [store.games addObject:entry];
                        [store syncPerGameConfig:entry alsoWriteLive:NO];
                        addedAny = YES;
                    }
                    [rejected addObjectsFromArray:archRejected];
                    if (addedAny) {
                        [store save];
                        NSMutableArray<NSString *> *newPaths = [NSMutableArray arrayWithCapacity:inspected.count];
                        for (FLBundleInspectionResult *res in inspected) {
                            if (res.appPath.length) [newPaths addObject:res.appPath];
                        }
                        [store.iconCache prewarmIconsForAppPaths:newPaths];
                        [self syncCollectionDifferentially];
                    }
                    if (rejected.count > 0) {
                        NSAlert *alert = [[NSAlert alloc] init];
                        alert.messageText = FLLoc(@"lib.reject_title");
                        alert.informativeText = [rejected componentsJoinedByString:@"\n"];
                        [alert runModal];
                    }
                });
            });
        });
    });
}

- (void)applyLanguage {
    self.titleLabel.stringValue = FLLoc(@"lib.title");
    self.addBtn.title = FLLoc(@"common.add");
    self.addBtn.toolTip = FLLoc(@"lib.add_tip");
    self.removeBtn.toolTip = FLLoc(@"lib.remove_tip");
    self.emptyLabel.stringValue = FLLoc(@"lib.empty");
    self.steamBtn.title = FLLoc(@"lib.import_steam_btn");
    [self updateRemoveButtonAppearance];
    [self syncCollectionDifferentially];
    [self.collectionView reloadData];
}

- (void)applyTheme {
    self.view.layer.backgroundColor = [FLTheme canvasBackgroundColor].CGColor;
    self.titleLabel.textColor = [FLTheme textPrimaryColor];
    self.countLabel.textColor = [FLTheme textSecondaryColor];

    self.addBtn.bgColor = [FLTheme primaryButtonBgColor];
    self.addBtn.borderColor = nil;
    self.addBtn.titleColor = [FLTheme primaryButtonTextColor];
    [self.addBtn applyStyle];

    [self updateRemoveButtonAppearance];

    self.collectionView.backgroundColors = @[[FLTheme canvasBackgroundColor]];

    self.emptyIcon.contentTintColor = [FLTheme textSecondaryColor];
    self.emptyLabel.textColor = [FLTheme textSecondaryColor];
    self.steamBtn.bgColor = [FLTheme secondaryButtonBgColor];
    self.steamBtn.borderColor = [FLTheme secondaryButtonBorderColor];
    self.steamBtn.titleColor = [FLTheme secondaryButtonTextColor];
    [self.steamBtn applyStyle];

    [FLTheme refreshThemedSurfaceHierarchy:self.view];
    [self.collectionView reloadData];
}

- (void)updateRemoveButtonAppearance {
    if (self.removeMode) {
        self.removeBtn.title = FLLoc(@"common.done");
        self.removeBtn.bgColor = [FLTheme accentRedColor];
        self.removeBtn.borderColor = nil;
        self.removeBtn.titleColor = [FLTheme currentTheme].isBuiltIn
            ? [FLTheme accentTextOnFillColor]
            : [FLTheme contrastingTextColorForColor:self.removeBtn.bgColor];
    } else {
        self.removeBtn.title = FLLoc(@"common.remove");
        self.removeBtn.bgColor = [FLTheme secondaryButtonBgColor];
        self.removeBtn.borderColor = [FLTheme secondaryButtonBorderColor];
        self.removeBtn.titleColor = [FLTheme secondaryButtonTextColor];
    }
    [self.removeBtn applyStyle];
}

- (void)toggleRemoveMode:(id)sender {
    (void)sender;
    if (self.engine.store.games.count == 0 && !self.removeMode) return;
    self.removeMode = !self.removeMode;
    [self updateRemoveButtonAppearance];
    [self syncCollectionDifferentially];
}

- (void)removeGame:(FLGameEntry *)game {
    BOOL hadWrapper = (game.wrapperPresent && !game.missingOnDisk);
    NSString *path = [game.appPath copy];
    [self.engine.store.games removeObject:game];
    [self.engine.store save];
    if (self.engine.store.games.count == 0) {
        self.removeMode = NO;
        [self updateRemoveButtonAppearance];
    }
    [self syncCollectionDifferentially];

    if (hadWrapper) {
        [self.engine.store.wrapperService uninstallForAppPath:path completion:nil];
    }
}

#pragma mark - NSCollectionViewDataSource

- (BOOL)showsAddPlaceholderCard {
    NSUInteger count = self.engine.store.games.count;
    return (count > 0 && count < 3 && !self.removeMode);
}

- (NSInteger)collectionView:(NSCollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    (void)collectionView; (void)section;
    NSUInteger count = self.engine.store.games.count;
    return (NSInteger)(count + ([self showsAddPlaceholderCard] ? 1 : 0));
}

- (NSCollectionViewItem *)collectionView:(NSCollectionView *)collectionView
     itemForRepresentedObjectAtIndexPath:(NSIndexPath *)indexPath {
    NSArray<FLGameEntry *> *games = self.engine.store.games;
    if (indexPath.item >= (NSInteger)games.count) {
        FLAddGameCardItem *addItem = [collectionView makeItemWithIdentifier:@"FLAddGameCardItem" forIndexPath:indexPath];
        [addItem refreshThemeColors];
        __weak typeof(self) weakSelf = self;
        addItem.onAddClicked = ^{
            [weakSelf addClicked:nil];
        };
        return addItem;
    }

    FLGameCardItem *item = [collectionView makeItemWithIdentifier:@"FLGameCardItem" forIndexPath:indexPath];
    FLGameEntry *game = games[(NSUInteger)indexPath.item];
    [item configureWithGame:game
                      store:self.engine.store
                 liveStatus:self.engine.liveStatus
                 removeMode:self.removeMode];

    __weak typeof(self) weakSelf = self;
    item.onSelect = ^{
        __strong typeof(weakSelf) s = weakSelf;
        if (s && s.onSelectGame) s.onSelectGame(game);
    };
    item.onDelete = ^{
        [weakSelf removeGame:game];
    };
    return item;
}

@end
