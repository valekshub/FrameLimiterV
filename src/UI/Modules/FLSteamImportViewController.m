#import "FLSteamImportViewController.h"
#import "FLPolicyEngine.h"
#import "FLGameStore.h"
#import "FLControls.h"
#import "FLTheme.h"
#import "FLLocalizer.h"

@interface FLSteamCandidateRowView : NSView <FLThemeable>
@property (nonatomic, strong) NSTextField *nameLabel;
@property (nonatomic, strong) NSTextField *metaLabel;
@property (nonatomic, strong) FLPillLabel *signPill;
@property (nonatomic, assign) BOOL hardened;
@end

@implementation FLSteamCandidateRowView
- (void)applyTheme {
    self.layer.backgroundColor = [FLTheme cardElevatedColor].CGColor;
    self.nameLabel.textColor = [FLTheme textPrimaryColor];
    self.metaLabel.textColor = [FLTheme textSecondaryColor];
    self.signPill.pillBg = self.hardened ? [FLTheme pillAmberBgColor] : [FLTheme pillGreenBgColor];
    self.signPill.textColor = self.hardened ? [FLTheme accentAmberColor] : [FLTheme accentGreenColor];
    [self.signPill setNeedsDisplay:YES];
}
@end

@interface FLSteamImportViewController ()
@property (nonatomic, strong) FLPolicyEngine *engine;
@property (nonatomic, strong) NSArray<FLGameEntry *> *candidates;
@property (nonatomic, strong) NSMutableArray<NSButton *> *checkboxes;
@property (nonatomic, assign) BOOL scanning;
@property (nonatomic, assign) BOOL hasScannedOnce;

@property (nonatomic, strong) NSTextField *titleLabel;
@property (nonatomic, strong) NSTextField *subLabel;
@property (nonatomic, strong) FLActionButton *scanBtn;
@property (nonatomic, strong) NSProgressIndicator *spinner;
@property (nonatomic, strong) NSTextField *statusLabel;
@property (nonatomic, strong) NSStackView *listStack;
@property (nonatomic, strong) FLActionButton *selectAllBtn;
@property (nonatomic, strong) FLActionButton *importBtn;
@end

@implementation FLSteamImportViewController

- (instancetype)initWithPolicyEngine:(FLPolicyEngine *)engine {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _engine = engine;
        _candidates = @[];
        _checkboxes = [NSMutableArray array];
    }
    return self;
}

- (NSString *)moduleId { return @"steam_import"; }
- (NSString *)sidebarTitle { return FLLoc(@"sidebar.steam"); }
- (NSString *)sidebarSymbolName { return @"square.and.arrow.down"; }
- (NSViewController *)viewController { return self; }

- (void)loadView {
    NSView *root = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 760, 620)];
    root.wantsLayer = YES;
    root.layer.backgroundColor = [FLTheme canvasBackgroundColor].CGColor;
    self.view = root;
    [self buildUI];
}

- (void)buildUI {
    NSView *v = self.view;

    self.titleLabel = [NSTextField labelWithString:FLLoc(@"st.title")];
    self.titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.titleLabel.font = [NSFont systemFontOfSize:30 weight:NSFontWeightBold];
    self.titleLabel.textColor = [FLTheme textPrimaryColor];
    [v addSubview:self.titleLabel];

    self.subLabel = [NSTextField labelWithString:FLLoc(@"st.subtitle")];
    self.subLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.subLabel.font = [NSFont systemFontOfSize:13.5 weight:NSFontWeightRegular];
    self.subLabel.textColor = [FLTheme textSecondaryColor];
    [v addSubview:self.subLabel];

    self.scanBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"st.scan")];
    self.scanBtn.translatesAutoresizingMaskIntoConstraints = NO;
    self.scanBtn.font = [NSFont systemFontOfSize:13 weight:NSFontWeightSemibold];
    [self.scanBtn applyStyle];
    self.scanBtn.target = self;
    self.scanBtn.action = @selector(scanClicked:);
    [v addSubview:self.scanBtn];

    self.spinner = [[NSProgressIndicator alloc] init];
    self.spinner.translatesAutoresizingMaskIntoConstraints = NO;
    self.spinner.style = NSProgressIndicatorStyleSpinning;
    self.spinner.controlSize = NSControlSizeSmall;
    self.spinner.displayedWhenStopped = NO;
    [v addSubview:self.spinner];

    NSView *card = [FLTheme makeCardView];
    [v addSubview:card];

    self.statusLabel = [NSTextField labelWithString:@""];
    self.statusLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.statusLabel.font = [NSFont systemFontOfSize:13 weight:NSFontWeightMedium];
    self.statusLabel.textColor = [FLTheme textSecondaryColor];
    [card addSubview:self.statusLabel];

    NSScrollView *scroll = [[NSScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.hasVerticalScroller = YES;
    scroll.drawsBackground = NO;
    [card addSubview:scroll];

    FLFlippedView *doc = [[FLFlippedView alloc] initWithFrame:NSMakeRect(0, 0, 680, 320)];
    doc.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.documentView = doc;

    self.listStack = [[NSStackView alloc] init];
    self.listStack.translatesAutoresizingMaskIntoConstraints = NO;
    self.listStack.orientation = NSUserInterfaceLayoutOrientationVertical;
    self.listStack.alignment = NSLayoutAttributeLeading;
    self.listStack.spacing = 8.0;
    [doc addSubview:self.listStack];

    self.selectAllBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"st.select_all")];
    self.selectAllBtn.translatesAutoresizingMaskIntoConstraints = NO;
    self.selectAllBtn.font = [NSFont systemFontOfSize:12.5 weight:NSFontWeightMedium];
    [self.selectAllBtn applyStyle];
    self.selectAllBtn.target = self;
    self.selectAllBtn.action = @selector(toggleSelectAllClicked:);
    [v addSubview:self.selectAllBtn];

    self.importBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"st.import_sel")];
    self.importBtn.translatesAutoresizingMaskIntoConstraints = NO;
    self.importBtn.bgColor = [FLTheme accentGreenColor];
    self.importBtn.borderColor = nil;
    self.importBtn.titleColor = [FLTheme accentTextOnFillColor];
    self.importBtn.font = [NSFont systemFontOfSize:13.5 weight:NSFontWeightSemibold];
    [self.importBtn applyStyle];
    self.importBtn.target = self;
    self.importBtn.action = @selector(importSelectedClicked:);
    [v addSubview:self.importBtn];

    [NSLayoutConstraint activateConstraints:@[
        [self.titleLabel.topAnchor constraintEqualToAnchor:v.topAnchor constant:40],
        [self.titleLabel.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:32],

        [self.subLabel.topAnchor constraintEqualToAnchor:self.titleLabel.bottomAnchor constant:6],
        [self.subLabel.leadingAnchor constraintEqualToAnchor:self.titleLabel.leadingAnchor],

        [self.scanBtn.centerYAnchor constraintEqualToAnchor:self.titleLabel.centerYAnchor],
        [self.scanBtn.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-32],
        [self.scanBtn.widthAnchor constraintEqualToConstant:106],
        [self.scanBtn.heightAnchor constraintEqualToConstant:32],

        [self.spinner.centerYAnchor constraintEqualToAnchor:self.scanBtn.centerYAnchor],
        [self.spinner.trailingAnchor constraintEqualToAnchor:self.scanBtn.leadingAnchor constant:-10],

        [card.topAnchor constraintEqualToAnchor:self.subLabel.bottomAnchor constant:20],
        [card.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:32],
        [card.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-32],
        [card.bottomAnchor constraintEqualToAnchor:self.importBtn.topAnchor constant:-16],

        [self.statusLabel.topAnchor constraintEqualToAnchor:card.topAnchor constant:16],
        [self.statusLabel.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:18],

        [scroll.topAnchor constraintEqualToAnchor:self.statusLabel.bottomAnchor constant:12],
        [scroll.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:12],
        [scroll.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-12],
        [scroll.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-12],

        [doc.leadingAnchor constraintEqualToAnchor:scroll.contentView.leadingAnchor],
        [doc.trailingAnchor constraintEqualToAnchor:scroll.contentView.trailingAnchor],
        [doc.topAnchor constraintEqualToAnchor:scroll.contentView.topAnchor],

        [self.listStack.topAnchor constraintEqualToAnchor:doc.topAnchor constant:4],
        [self.listStack.leadingAnchor constraintEqualToAnchor:doc.leadingAnchor constant:4],
        [self.listStack.trailingAnchor constraintEqualToAnchor:doc.trailingAnchor constant:-4],
        [self.listStack.bottomAnchor constraintEqualToAnchor:doc.bottomAnchor constant:-8],

        [self.selectAllBtn.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:32],
        [self.selectAllBtn.bottomAnchor constraintEqualToAnchor:v.bottomAnchor constant:-24],
        [self.selectAllBtn.widthAnchor constraintEqualToConstant:124],
        [self.selectAllBtn.heightAnchor constraintEqualToConstant:34],

        [self.importBtn.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-32],
        [self.importBtn.bottomAnchor constraintEqualToAnchor:v.bottomAnchor constant:-24],
        [self.importBtn.widthAnchor constraintEqualToConstant:192],
        [self.importBtn.heightAnchor constraintEqualToConstant:34]
    ]];
}

- (void)moduleWillAppear {
    if (!self.hasScannedOnce) {
        [self runScan];
        return;
    }
    NSSet<NSString *> *known = [self.engine.store standardizedGamePaths];
    NSMutableArray<FLGameEntry *> *filtered = [NSMutableArray arrayWithCapacity:self.candidates.count];
    for (FLGameEntry *e in self.candidates) {
        NSString *std = [e.appPath stringByStandardizingPath];
        if (std.length && ![known containsObject:std]) {
            [filtered addObject:e];
        }
    }
    if (filtered.count != self.candidates.count) {
        self.candidates = filtered;
        [self reloadCandidateRows];
    }
}

- (void)scanClicked:(id)sender {
    (void)sender;
    [self runScan];
}

- (void)runScan {
    if (self.scanning) return;
    self.scanning = YES;
    self.scanBtn.enabled = NO;
    [self.spinner startAnimation:nil];
    self.statusLabel.stringValue = FLLoc(@"st.scanning");

    __weak typeof(self) weakSelf = self;
    [self.engine.store scanSteamLibraryArm64WithCompletion:^(NSArray<FLGameEntry *> *candidates) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        s.scanning = NO;
        s.hasScannedOnce = YES;
        s.scanBtn.enabled = YES;
        [s.spinner stopAnimation:nil];
        s.candidates = candidates;
        [s reloadCandidateRows];
    }];
}

- (void)reloadCandidateRows {
    for (NSView *sub in [self.listStack.arrangedSubviews copy]) {
        [self.listStack removeArrangedSubview:sub];
        [sub removeFromSuperview];
    }
    [self.checkboxes removeAllObjects];

    if (self.candidates.count == 0) {
        self.statusLabel.stringValue = FLLoc(@"st.none_found");
        self.selectAllBtn.enabled = NO;
        self.importBtn.enabled = NO;
        self.importBtn.alphaValue = 0.45;
        return;
    }

    self.statusLabel.stringValue = [NSString stringWithFormat:FLLoc(@"st.found_fmt"),
                                    (unsigned long)self.candidates.count];
    self.selectAllBtn.enabled = YES;

    for (FLGameEntry *e in self.candidates) {
        FLSteamCandidateRowView *row = [[FLSteamCandidateRowView alloc] init];
        row.translatesAutoresizingMaskIntoConstraints = NO;
        row.wantsLayer = YES;
        row.layer.cornerRadius = 10.0;
        [self.listStack addArrangedSubview:row];
        [row.widthAnchor constraintEqualToAnchor:self.listStack.widthAnchor].active = YES;
        [row.heightAnchor constraintEqualToConstant:52].active = YES;

        NSButton *cb = [NSButton checkboxWithTitle:@"" target:self action:@selector(checkboxToggled:)];
        cb.translatesAutoresizingMaskIntoConstraints = NO;
        cb.state = NSControlStateValueOn;
        [row addSubview:cb];
        [self.checkboxes addObject:cb];

        NSImageView *iv = [[NSImageView alloc] init];
        iv.translatesAutoresizingMaskIntoConstraints = NO;
        iv.image = [self.engine.store.iconCache cachedColorIconForAppPath:e.appPath];
        if (!iv.image) {
            __weak NSImageView *weakIV = iv;
            [self.engine.store.iconCache loadIconForAppPath:e.appPath grayscale:NO completion:^(NSImage * _Nullable image) {
                if (weakIV && image) weakIV.image = image;
            }];
        }
        iv.imageScaling = NSImageScaleProportionallyUpOrDown;
        iv.wantsLayer = YES;
        iv.layer.cornerRadius = 7.0;
        iv.layer.masksToBounds = YES;
        [row addSubview:iv];

        NSTextField *nameLbl = [NSTextField labelWithString:e.name ?: @""];
        nameLbl.translatesAutoresizingMaskIntoConstraints = NO;
        nameLbl.font = [NSFont systemFontOfSize:13.5 weight:NSFontWeightSemibold];
        nameLbl.lineBreakMode = NSLineBreakByTruncatingTail;
        [row addSubview:nameLbl];
        row.nameLabel = nameLbl;

        NSString *metaStr = e.steamAppId.length
            ? [NSString stringWithFormat:@"%@ · %@ · AppID %@", e.api, e.arch, e.steamAppId]
            : [NSString stringWithFormat:@"%@ · %@", e.api, e.arch];
        NSTextField *metaLbl = [NSTextField labelWithString:metaStr];
        metaLbl.translatesAutoresizingMaskIntoConstraints = NO;
        metaLbl.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightRegular];
        [row addSubview:metaLbl];
        row.metaLabel = metaLbl;

        FLPillLabel *signPill = [[FLPillLabel alloc] init];
        signPill.translatesAutoresizingMaskIntoConstraints = NO;
        signPill.font = [NSFont systemFontOfSize:11 weight:NSFontWeightSemibold];
        BOOL hardened = [e.signStatus isEqualToString:@"hardened"];
        signPill.stringValue = hardened ? FLLoc(@"st.hardened") : FLLoc(@"st.sign_ok");
        signPill.toolTip = hardened ? FLLoc(@"st.hardened_tip") : FLLoc(@"st.sign_ok_tip");
        [row addSubview:signPill];
        row.signPill = signPill;
        row.hardened = hardened;
        [row applyTheme];

        [NSLayoutConstraint activateConstraints:@[
            [cb.leadingAnchor constraintEqualToAnchor:row.leadingAnchor constant:14],
            [cb.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],

            [iv.leadingAnchor constraintEqualToAnchor:cb.trailingAnchor constant:10],
            [iv.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
            [iv.widthAnchor constraintEqualToConstant:34],
            [iv.heightAnchor constraintEqualToConstant:34],

            [signPill.trailingAnchor constraintEqualToAnchor:row.trailingAnchor constant:-14],
            [signPill.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],

            [nameLbl.topAnchor constraintEqualToAnchor:row.topAnchor constant:8],
            [nameLbl.leadingAnchor constraintEqualToAnchor:iv.trailingAnchor constant:12],
            [nameLbl.trailingAnchor constraintLessThanOrEqualToAnchor:signPill.leadingAnchor constant:-12],

            [metaLbl.topAnchor constraintEqualToAnchor:nameLbl.bottomAnchor constant:2],
            [metaLbl.leadingAnchor constraintEqualToAnchor:nameLbl.leadingAnchor]
        ]];
    }

    [self updateImportButtonState];
}

- (void)applyLanguage {
    self.titleLabel.stringValue = FLLoc(@"st.title");
    self.subLabel.stringValue = FLLoc(@"st.subtitle");
    self.scanBtn.title = FLLoc(@"st.scan");
    self.selectAllBtn.title = FLLoc(@"st.select_all");
    self.importBtn.title = FLLoc(@"st.import_sel");
    if (self.scanning) {
        self.statusLabel.stringValue = FLLoc(@"st.scanning");
    } else if (self.hasScannedOnce) {
        [self reloadCandidateRows];
    }
}

- (void)applyTheme {
    self.view.layer.backgroundColor = [FLTheme canvasBackgroundColor].CGColor;
    self.titleLabel.textColor = [FLTheme textPrimaryColor];
    self.subLabel.textColor = [FLTheme textSecondaryColor];
    self.statusLabel.textColor = [FLTheme textSecondaryColor];

    for (FLActionButton *btn in @[self.scanBtn, self.selectAllBtn]) {
        btn.bgColor = [FLTheme secondaryButtonBgColor];
        btn.borderColor = [FLTheme secondaryButtonBorderColor];
        btn.titleColor = [FLTheme secondaryButtonTextColor];
        [btn applyStyle];
    }

    self.importBtn.bgColor = [FLTheme accentGreenColor];
    self.importBtn.borderColor = nil;
    self.importBtn.titleColor = [FLTheme currentTheme].isBuiltIn
        ? [FLTheme accentTextOnFillColor]
        : [FLTheme contrastingTextColorForColor:self.importBtn.bgColor];
    [self.importBtn applyStyle];

    [FLTheme refreshThemedSurfaceHierarchy:self.view];
}

- (void)checkboxToggled:(id)sender {
    (void)sender;
    [self updateImportButtonState];
}

- (void)updateImportButtonState {
    NSUInteger checked = 0;
    for (NSButton *cb in self.checkboxes) {
        if (cb.state == NSControlStateValueOn) checked++;
    }
    self.importBtn.enabled = (checked > 0);
    self.importBtn.alphaValue = (checked > 0) ? 1.0 : 0.45;
    self.selectAllBtn.title = (checked == self.checkboxes.count && checked > 0)
        ? @"Desmarcar todos"
        : @"Marcar todos";
    [self.selectAllBtn applyStyle];
}

- (void)toggleSelectAllClicked:(id)sender {
    (void)sender;
    BOOL allChecked = YES;
    for (NSButton *cb in self.checkboxes) {
        if (cb.state != NSControlStateValueOn) { allChecked = NO; break; }
    }
    NSControlStateValue next = allChecked ? NSControlStateValueOff : NSControlStateValueOn;
    for (NSButton *cb in self.checkboxes) {
        cb.state = next;
    }
    [self updateImportButtonState];
}

- (void)importSelectedClicked:(id)sender {
    (void)sender;
    BOOL added = NO;
    NSMutableArray<FLGameEntry *> *remaining = [NSMutableArray array];
    NSMutableArray<NSString *> *addedPaths = [NSMutableArray array];
    for (NSUInteger i = 0; i < self.candidates.count && i < self.checkboxes.count; i++) {
        FLGameEntry *e = self.candidates[i];
        if (self.checkboxes[i].state == NSControlStateValueOn) {
            if (![self.engine.store gameMatchingAppPath:e.appPath]) {
                [self.engine.store.games addObject:e];
                [self.engine.store syncPerGameConfig:e alsoWriteLive:NO];
                if (e.appPath.length) [addedPaths addObject:e.appPath];
                added = YES;
            }
        } else {
            [remaining addObject:e];
        }
    }
    if (added) {
        [self.engine.store save];
        [self.engine.store.iconCache prewarmIconsForAppPaths:addedPaths];
        self.candidates = remaining;
        [self reloadCandidateRows];
        if (self.onImportedGames) self.onImportedGames();
    }
}

@end
