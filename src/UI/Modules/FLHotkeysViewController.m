#import "FLHotkeysViewController.h"
#import "FLPolicyEngine.h"
#import "FLGameStore.h"
#import "FLHotkeyService.h"
#import "FLProcessLauncher.h"
#import "FLControls.h"
#import "FLHotkeyRecorderField.h"
#import "FLTheme.h"
#import "FLLocalizer.h"
#import <QuartzCore/QuartzCore.h>

@interface FLHotkeysViewController ()
@property (nonatomic, strong) FLPolicyEngine *engine;
@property (nonatomic, strong) NSTextField *titleLabel;
@property (nonatomic, strong) NSTextField *subtitleLabel;
@property (nonatomic, strong) FLToggleSwitch *masterSwitch;
@property (nonatomic, strong) FLPillLabel *axGrantedPill;

@property (nonatomic, strong) NSView *axBanner;
@property (nonatomic, strong) NSImageView *axIcon;
@property (nonatomic, strong) NSTextField *axTitle;
@property (nonatomic, strong) NSTextField *axSub;
@property (nonatomic, strong) FLActionButton *axBtn;

@property (nonatomic, strong) NSStackView *bindingsStack;
@property (nonatomic, strong) NSMutableArray<FLHotkeyRecorderField *> *recorders;
@property (nonatomic, strong) NSTextField *conflictLabel;

@property (nonatomic, strong) NSView *modesRow;
@property (nonatomic, strong) NSView *toggleModeCard;
@property (nonatomic, strong) NSView *cycleModeCard;
@property (nonatomic, strong) NSPopUpButton *fpsAPopup;
@property (nonatomic, strong) NSPopUpButton *fpsBPopup;
@property (nonatomic, strong) NSTextField *swapLabel;
@property (nonatomic, strong) NSStackView *cycleRowStack;
@property (nonatomic, strong) NSTextField *toggleTitleLbl;
@property (nonatomic, strong) NSTextField *toggleDescLbl;
@property (nonatomic, strong) NSTextField *cycleTitleLbl;
@property (nonatomic, strong) NSTextField *cycleDescLbl;
@property (nonatomic, strong) NSTextField *perGameSummaryLbl;
@property (nonatomic, strong) NSTextField *escTipLbl;
@end

@implementation FLHotkeysViewController

- (instancetype)initWithPolicyEngine:(FLPolicyEngine *)engine {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _engine = engine;
        _recorders = [NSMutableArray array];
    }
    return self;
}

- (NSString *)moduleId { return @"hotkeys"; }
- (NSString *)sidebarTitle { return FLLoc(@"sidebar.hotkeys"); }
- (NSString *)sidebarSymbolName { return @"keyboard"; }
- (NSViewController *)viewController { return self; }

- (void)loadView {
    NSView *root = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 760, 620)];
    root.wantsLayer = YES;
    root.layer.backgroundColor = [FLTheme canvasBackgroundColor].CGColor;
    self.view = root;
    [self buildUI];
}

- (NSPopUpButton *)makeFpsPopup {
    NSPopUpButton *p = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
    p.translatesAutoresizingMaskIntoConstraints = NO;
    [p addItemsWithTitles:@[@"60 FPS", @"30 FPS", @"20 FPS", @"15 FPS", @"Off"]];
    NSArray<NSNumber *> *tags = @[@60, @30, @20, @15, @0];
    for (NSUInteger i = 0; i < tags.count; i++) {
        [p itemAtIndex:(NSInteger)i].tag = tags[i].integerValue;
    }
    p.target = self;
    p.action = @selector(pairPopupChanged:);
    return p;
}

- (void)buildUI {
    NSView *v = self.view;

    NSTextField *title = [NSTextField labelWithString:FLLoc(@"hk.title")];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    title.font = [NSFont systemFontOfSize:30 weight:NSFontWeightBold];
    title.textColor = [FLTheme textPrimaryColor];
    [v addSubview:title];
    self.titleLabel = title;

    NSTextField *subtitle = [NSTextField labelWithString:FLLoc(@"hk.subtitle")];
    subtitle.translatesAutoresizingMaskIntoConstraints = NO;
    subtitle.font = [NSFont systemFontOfSize:13.5 weight:NSFontWeightRegular];
    subtitle.textColor = [FLTheme textSecondaryColor];
    [v addSubview:subtitle];
    self.subtitleLabel = subtitle;

    self.axGrantedPill = [[FLPillLabel alloc] init];
    self.axGrantedPill.translatesAutoresizingMaskIntoConstraints = NO;
    self.axGrantedPill.stringValue = FLLoc(@"hk.native_ok");
    self.axGrantedPill.font = [NSFont systemFontOfSize:11 weight:NSFontWeightSemibold];
    self.axGrantedPill.textColor = [FLTheme accentGreenColor];
    self.axGrantedPill.pillBg = [FLTheme pillGreenBgColor];
    self.axGrantedPill.padding = NSEdgeInsetsMake(3, 10, 3, 10);
    self.axGrantedPill.hidden = YES;
    [v addSubview:self.axGrantedPill];

    self.masterSwitch = [[FLToggleSwitch alloc] init];
    self.masterSwitch.translatesAutoresizingMaskIntoConstraints = NO;
    self.masterSwitch.target = self;
    self.masterSwitch.action = @selector(masterSwitchChanged:);
    [v addSubview:self.masterSwitch];

    NSScrollView *scroll = [[NSScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.hasVerticalScroller = YES;
    scroll.autohidesScrollers = YES;
    scroll.drawsBackground = NO;
    [v addSubview:scroll];

    FLFlippedView *doc = [[FLFlippedView alloc] initWithFrame:NSMakeRect(0, 0, 760, 520)];
    doc.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.documentView = doc;

    NSStackView *col = [[NSStackView alloc] init];
    col.translatesAutoresizingMaskIntoConstraints = NO;
    col.orientation = NSUserInterfaceLayoutOrientationVertical;
    col.alignment = NSLayoutAttributeLeading;
    col.spacing = 14.0;
    col.detachesHiddenViews = YES;
    [doc addSubview:col];

    // ---- Accessibility Banner (collapsed cleanly via NSStackView when granted) ----
    self.axBanner = [FLTheme makeCardView];
    [col addArrangedSubview:self.axBanner];

    self.axIcon = [[NSImageView alloc] init];
    self.axIcon.translatesAutoresizingMaskIntoConstraints = NO;
    self.axIcon.symbolConfiguration = [NSImageSymbolConfiguration configurationWithPointSize:20 weight:NSFontWeightSemibold];
    [self.axBanner addSubview:self.axIcon];

    self.axTitle = [NSTextField labelWithString:@""];
    self.axTitle.translatesAutoresizingMaskIntoConstraints = NO;
    self.axTitle.font = [NSFont systemFontOfSize:14 weight:NSFontWeightSemibold];
    [self.axBanner addSubview:self.axTitle];

    self.axSub = [NSTextField labelWithString:@""];
    self.axSub.translatesAutoresizingMaskIntoConstraints = NO;
    self.axSub.font = [NSFont systemFontOfSize:12 weight:NSFontWeightRegular];
    self.axSub.textColor = [FLTheme textSecondaryColor];
    [self.axBanner addSubview:self.axSub];

    self.axBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"hk.open_ax")];
    self.axBtn.translatesAutoresizingMaskIntoConstraints = NO;
    self.axBtn.font = [NSFont systemFontOfSize:12 weight:NSFontWeightSemibold];
    self.axBtn.bgColor = [FLTheme pillAmberBgColor];
    self.axBtn.borderColor = [FLTheme warningBannerBorderColor];
    self.axBtn.titleColor = [FLTheme accentAmberColor];
    [self.axBtn applyStyle];
    self.axBtn.target = self;
    self.axBtn.action = @selector(grantAccessibilityClicked:);
    [self.axBanner addSubview:self.axBtn];

    // ---- Data-driven Bindings Stack ----
    self.bindingsStack = [[NSStackView alloc] init];
    self.bindingsStack.translatesAutoresizingMaskIntoConstraints = NO;
    self.bindingsStack.orientation = NSUserInterfaceLayoutOrientationVertical;
    self.bindingsStack.spacing = 12.0;
    [col addArrangedSubview:self.bindingsStack];

    self.conflictLabel = [NSTextField labelWithString:@""];
    self.conflictLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.conflictLabel.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightMedium];
    self.conflictLabel.textColor = [FLTheme accentAmberColor];
    self.conflictLabel.hidden = YES;
    [col addArrangedSubview:self.conflictLabel];

    // ---- Two Action Mode Cards ----
    NSView *modesRow = [[NSView alloc] init];
    modesRow.translatesAutoresizingMaskIntoConstraints = NO;
    self.modesRow = modesRow;
    [col addArrangedSubview:modesRow];

    self.toggleModeCard = [FLTheme makeCardView];
    [modesRow addSubview:self.toggleModeCard];
    NSClickGestureRecognizer *toggleTap = [[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                                    action:@selector(selectToggleMode:)];
    [self.toggleModeCard addGestureRecognizer:toggleTap];

    self.toggleTitleLbl = [NSTextField labelWithString:FLLoc(@"hk.toggle_t")];
    self.toggleTitleLbl.translatesAutoresizingMaskIntoConstraints = NO;
    self.toggleTitleLbl.font = [NSFont systemFontOfSize:14.5 weight:NSFontWeightSemibold];
    self.toggleTitleLbl.textColor = [FLTheme textPrimaryColor];
    self.toggleTitleLbl.alignment = NSTextAlignmentCenter;
    [self.toggleModeCard addSubview:self.toggleTitleLbl];

    self.toggleDescLbl = [NSTextField labelWithString:FLLoc(@"hk.toggle_d")];
    self.toggleDescLbl.translatesAutoresizingMaskIntoConstraints = NO;
    self.toggleDescLbl.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightRegular];
    self.toggleDescLbl.textColor = [FLTheme textSecondaryColor];
    self.toggleDescLbl.alignment = NSTextAlignmentCenter;
    [self.toggleModeCard addSubview:self.toggleDescLbl];

    NSView *pairBox = [[NSView alloc] init];
    pairBox.translatesAutoresizingMaskIntoConstraints = NO;
    [self.toggleModeCard addSubview:pairBox];

    self.fpsAPopup = [self makeFpsPopup];
    [pairBox addSubview:self.fpsAPopup];

    NSTextField *swapLbl = [NSTextField labelWithString:@"⇄"];
    swapLbl.translatesAutoresizingMaskIntoConstraints = NO;
    swapLbl.font = [NSFont systemFontOfSize:15 weight:NSFontWeightSemibold];
    swapLbl.textColor = [FLTheme textSecondaryColor];
    [pairBox addSubview:swapLbl];
    self.swapLabel = swapLbl;

    self.fpsBPopup = [self makeFpsPopup];
    [pairBox addSubview:self.fpsBPopup];

    self.cycleModeCard = [FLTheme makeCardView];
    [modesRow addSubview:self.cycleModeCard];
    NSClickGestureRecognizer *cycleTap = [[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                                   action:@selector(selectCycleMode:)];
    [self.cycleModeCard addGestureRecognizer:cycleTap];

    self.cycleTitleLbl = [NSTextField labelWithString:FLLoc(@"hk.cycle_t")];
    self.cycleTitleLbl.translatesAutoresizingMaskIntoConstraints = NO;
    self.cycleTitleLbl.font = [NSFont systemFontOfSize:14.5 weight:NSFontWeightSemibold];
    self.cycleTitleLbl.textColor = [FLTheme textPrimaryColor];
    self.cycleTitleLbl.alignment = NSTextAlignmentCenter;
    [self.cycleModeCard addSubview:self.cycleTitleLbl];

    self.cycleDescLbl = [NSTextField labelWithString:FLLoc(@"hk.cycle_d")];
    self.cycleDescLbl.translatesAutoresizingMaskIntoConstraints = NO;
    self.cycleDescLbl.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightRegular];
    self.cycleDescLbl.textColor = [FLTheme textSecondaryColor];
    self.cycleDescLbl.alignment = NSTextAlignmentCenter;
    [self.cycleModeCard addSubview:self.cycleDescLbl];

    NSStackView *cycleRow = [[NSStackView alloc] init];
    cycleRow.translatesAutoresizingMaskIntoConstraints = NO;
    cycleRow.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    cycleRow.alignment = NSLayoutAttributeCenterY;
    cycleRow.spacing = 6.0;
    [self.cycleModeCard addSubview:cycleRow];
    self.cycleRowStack = cycleRow;

    NSArray<NSString *> *cycleTokens = @[@"60", @"30", @"20", @"Off"];
    for (NSUInteger i = 0; i < cycleTokens.count; i++) {
        if (i > 0) {
            NSTextField *arr = [NSTextField labelWithString:@"→"];
            arr.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
            arr.textColor = [FLTheme textMutedColor];
            [cycleRow addArrangedSubview:arr];
        }
        FLPillLabel *chip = [[FLPillLabel alloc] init];
        chip.stringValue = cycleTokens[i];
        chip.font = [NSFont systemFontOfSize:12.5 weight:NSFontWeightSemibold];
        chip.textColor = [FLTheme textPrimaryColor];
        chip.pillBg = [FLTheme pillNeutralBgColor];
        chip.padding = NSEdgeInsetsMake(4, 10, 4, 10);
        [cycleRow addArrangedSubview:chip];
    }

    // ---- Compact Per-Game Summary & Esc Tip Card ----
    NSView *summaryCard = [FLTheme makeCardView];
    [col addArrangedSubview:summaryCard];

    self.perGameSummaryLbl = [NSTextField wrappingLabelWithString:@""];
    self.perGameSummaryLbl.translatesAutoresizingMaskIntoConstraints = NO;
    self.perGameSummaryLbl.font = [NSFont systemFontOfSize:12.5 weight:NSFontWeightMedium];
    self.perGameSummaryLbl.textColor = [FLTheme textPrimaryColor];
    [summaryCard addSubview:self.perGameSummaryLbl];

    NSTextField *escTipLbl = [NSTextField labelWithString:FLLoc(@"hk.esc_tip")];
    escTipLbl.translatesAutoresizingMaskIntoConstraints = NO;
    escTipLbl.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightRegular];
    escTipLbl.textColor = [FLTheme textSecondaryColor];
    [summaryCard addSubview:escTipLbl];
    self.escTipLbl = escTipLbl;

    NSLayoutConstraint *colPrefWidth = [col.widthAnchor constraintEqualToAnchor:doc.widthAnchor constant:-56];
    colPrefWidth.priority = NSLayoutPriorityDefaultHigh;

    [NSLayoutConstraint activateConstraints:@[
        [title.topAnchor constraintEqualToAnchor:v.topAnchor constant:40],
        [title.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:32],
        [self.axGrantedPill.centerYAnchor constraintEqualToAnchor:title.centerYAnchor constant:2],
        [self.axGrantedPill.leadingAnchor constraintEqualToAnchor:title.trailingAnchor constant:14],
        [self.masterSwitch.centerYAnchor constraintEqualToAnchor:title.centerYAnchor],
        [self.masterSwitch.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-32],

        [subtitle.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:6],
        [subtitle.leadingAnchor constraintEqualToAnchor:title.leadingAnchor],

        [scroll.topAnchor constraintEqualToAnchor:subtitle.bottomAnchor constant:18],
        [scroll.leadingAnchor constraintEqualToAnchor:v.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:v.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:v.bottomAnchor],

        [doc.leadingAnchor constraintEqualToAnchor:scroll.contentView.leadingAnchor],
        [doc.trailingAnchor constraintEqualToAnchor:scroll.contentView.trailingAnchor],
        [doc.topAnchor constraintEqualToAnchor:scroll.contentView.topAnchor],

        [col.centerXAnchor constraintEqualToAnchor:doc.centerXAnchor],
        [col.topAnchor constraintEqualToAnchor:doc.topAnchor constant:4],
        colPrefWidth,
        [col.widthAnchor constraintLessThanOrEqualToConstant:920],
        [col.widthAnchor constraintGreaterThanOrEqualToConstant:520],
        [col.leadingAnchor constraintGreaterThanOrEqualToAnchor:doc.leadingAnchor constant:28],
        [col.trailingAnchor constraintLessThanOrEqualToAnchor:doc.trailingAnchor constant:-28],
        [col.bottomAnchor constraintEqualToAnchor:doc.bottomAnchor constant:-28],

        // Banner (width matches stack)
        [self.axBanner.widthAnchor constraintEqualToAnchor:col.widthAnchor],

        [self.axIcon.leadingAnchor constraintEqualToAnchor:self.axBanner.leadingAnchor constant:16],
        [self.axIcon.centerYAnchor constraintEqualToAnchor:self.axBanner.centerYAnchor],
        [self.axIcon.widthAnchor constraintEqualToConstant:28],
        [self.axIcon.heightAnchor constraintEqualToConstant:28],

        [self.axBtn.centerYAnchor constraintEqualToAnchor:self.axBanner.centerYAnchor],
        [self.axBtn.trailingAnchor constraintEqualToAnchor:self.axBanner.trailingAnchor constant:-16],
        [self.axBtn.widthAnchor constraintEqualToConstant:136],
        [self.axBtn.heightAnchor constraintEqualToConstant:30],

        [self.axTitle.topAnchor constraintEqualToAnchor:self.axBanner.topAnchor constant:14],
        [self.axTitle.leadingAnchor constraintEqualToAnchor:self.axIcon.trailingAnchor constant:12],
        [self.axTitle.trailingAnchor constraintLessThanOrEqualToAnchor:self.axBtn.leadingAnchor constant:-12],

        [self.axSub.topAnchor constraintEqualToAnchor:self.axTitle.bottomAnchor constant:2],
        [self.axSub.leadingAnchor constraintEqualToAnchor:self.axTitle.leadingAnchor],
        [self.axSub.trailingAnchor constraintLessThanOrEqualToAnchor:self.axBtn.leadingAnchor constant:-12],
        [self.axSub.bottomAnchor constraintEqualToAnchor:self.axBanner.bottomAnchor constant:-14],

        // Bindings, Mode cards & Summary card (width matches stack)
        [self.bindingsStack.widthAnchor constraintEqualToAnchor:col.widthAnchor],
        [modesRow.widthAnchor constraintEqualToAnchor:col.widthAnchor],
        [summaryCard.widthAnchor constraintEqualToAnchor:col.widthAnchor],

        [self.perGameSummaryLbl.topAnchor constraintEqualToAnchor:summaryCard.topAnchor constant:12],
        [self.perGameSummaryLbl.leadingAnchor constraintEqualToAnchor:summaryCard.leadingAnchor constant:16],
        [self.perGameSummaryLbl.trailingAnchor constraintEqualToAnchor:summaryCard.trailingAnchor constant:-16],
        [escTipLbl.topAnchor constraintEqualToAnchor:self.perGameSummaryLbl.bottomAnchor constant:4],
        [escTipLbl.leadingAnchor constraintEqualToAnchor:summaryCard.leadingAnchor constant:16],
        [escTipLbl.trailingAnchor constraintEqualToAnchor:summaryCard.trailingAnchor constant:-16],
        [escTipLbl.bottomAnchor constraintEqualToAnchor:summaryCard.bottomAnchor constant:-12],

        [self.toggleModeCard.topAnchor constraintEqualToAnchor:modesRow.topAnchor],
        [self.toggleModeCard.leadingAnchor constraintEqualToAnchor:modesRow.leadingAnchor],
        [self.toggleModeCard.bottomAnchor constraintEqualToAnchor:modesRow.bottomAnchor],

        [self.cycleModeCard.topAnchor constraintEqualToAnchor:modesRow.topAnchor],
        [self.cycleModeCard.leadingAnchor constraintEqualToAnchor:self.toggleModeCard.trailingAnchor constant:14],
        [self.cycleModeCard.trailingAnchor constraintEqualToAnchor:modesRow.trailingAnchor],
        [self.cycleModeCard.bottomAnchor constraintEqualToAnchor:modesRow.bottomAnchor],
        [self.toggleModeCard.widthAnchor constraintEqualToAnchor:self.cycleModeCard.widthAnchor],

        [self.toggleTitleLbl.topAnchor constraintEqualToAnchor:self.toggleModeCard.topAnchor constant:16],
        [self.toggleTitleLbl.centerXAnchor constraintEqualToAnchor:self.toggleModeCard.centerXAnchor],

        [self.toggleDescLbl.topAnchor constraintEqualToAnchor:self.toggleTitleLbl.bottomAnchor constant:4],
        [self.toggleDescLbl.centerXAnchor constraintEqualToAnchor:self.toggleModeCard.centerXAnchor],

        [pairBox.topAnchor constraintEqualToAnchor:self.toggleDescLbl.bottomAnchor constant:12],
        [pairBox.centerXAnchor constraintEqualToAnchor:self.toggleModeCard.centerXAnchor],
        [pairBox.bottomAnchor constraintEqualToAnchor:self.toggleModeCard.bottomAnchor constant:-18],
        [pairBox.heightAnchor constraintEqualToConstant:30],

        [self.fpsAPopup.leadingAnchor constraintEqualToAnchor:pairBox.leadingAnchor],
        [self.fpsAPopup.centerYAnchor constraintEqualToAnchor:pairBox.centerYAnchor],
        [swapLbl.leadingAnchor constraintEqualToAnchor:self.fpsAPopup.trailingAnchor constant:10],
        [swapLbl.centerYAnchor constraintEqualToAnchor:pairBox.centerYAnchor],
        [self.fpsBPopup.leadingAnchor constraintEqualToAnchor:swapLbl.trailingAnchor constant:10],
        [self.fpsBPopup.trailingAnchor constraintEqualToAnchor:pairBox.trailingAnchor],
        [self.fpsBPopup.centerYAnchor constraintEqualToAnchor:pairBox.centerYAnchor],

        [self.cycleTitleLbl.topAnchor constraintEqualToAnchor:self.cycleModeCard.topAnchor constant:16],
        [self.cycleTitleLbl.centerXAnchor constraintEqualToAnchor:self.cycleModeCard.centerXAnchor],

        [self.cycleDescLbl.topAnchor constraintEqualToAnchor:self.cycleTitleLbl.bottomAnchor constant:4],
        [self.cycleDescLbl.centerXAnchor constraintEqualToAnchor:self.cycleModeCard.centerXAnchor],

        [cycleRow.topAnchor constraintEqualToAnchor:self.cycleDescLbl.bottomAnchor constant:12],
        [cycleRow.centerXAnchor constraintEqualToAnchor:self.cycleModeCard.centerXAnchor],
        [cycleRow.bottomAnchor constraintEqualToAnchor:self.cycleModeCard.bottomAnchor constant:-18]
    ]];

    [self rebuildBindingCards];
    [self refreshUI];
}

- (void)rebuildBindingCards {
    for (NSView *sub in [self.bindingsStack.arrangedSubviews copy]) {
        [self.bindingsStack removeArrangedSubview:sub];
        [sub removeFromSuperview];
    }
    [self.recorders removeAllObjects];

    NSArray<FLHotkeyBinding *> *bindings = self.engine.store.settings.hotkeyBindings;
    for (FLHotkeyBinding *binding in bindings) {
        NSView *card = [FLTheme makeCardView];
        [self.bindingsStack addArrangedSubview:card];
        [card.widthAnchor constraintEqualToAnchor:self.bindingsStack.widthAnchor].active = YES;

        NSTextField *lbl = [NSTextField labelWithString:(bindings.count == 1)
                            ? FLLoc(@"hk.quick_lbl")
                            : [binding.title uppercaseString]];
        lbl.translatesAutoresizingMaskIntoConstraints = NO;
        lbl.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightBold];
        lbl.textColor = [FLTheme textSecondaryColor];
        [card addSubview:lbl];

        FLHotkeyRecorderField *rec = [[FLHotkeyRecorderField alloc] initWithFrame:NSZeroRect];
        rec.translatesAutoresizingMaskIntoConstraints = NO;
        rec.keyCode = binding.keyCode;
        rec.modifiers = binding.modifiers;
        [rec refreshDisplay];
        __weak typeof(self) weakSelf = self;
        rec.onHotkeyChanged = ^(uint16_t kc, NSUInteger mods) {
            __strong typeof(weakSelf) s = weakSelf;
            if (!s) return;
            binding.keyCode = kc;
            binding.modifiers = mods;
            [s.engine.store.settings syncFlatPropertiesFromPrimaryBinding];
            [s.engine.store saveSettings];
            [s.engine refreshHotkeys];
            s.conflictLabel.hidden = YES;
        };
        rec.onConflict = ^(NSString *reason) {
            __strong typeof(weakSelf) s = weakSelf;
            if (!s) return;
            s.conflictLabel.stringValue = reason;
            s.conflictLabel.hidden = NO;
        };
        rec.onRecordingChanged = ^(BOOL recording) {
            __strong typeof(weakSelf) s = weakSelf;
            if (!s) return;
            if (recording) {
                [s.engine.hotkeys stop];
            } else {
                [s.engine refreshHotkeys];
            }
        };
        [card addSubview:rec];
        [self.recorders addObject:rec];

        FLActionButton *changeBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"hk.change")];
        changeBtn.translatesAutoresizingMaskIntoConstraints = NO;
        changeBtn.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
        [changeBtn applyStyle];
        changeBtn.target = rec;
        changeBtn.action = @selector(startRecording);
        [card addSubview:changeBtn];

        FLActionButton *resetBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"hk.reset")];
        resetBtn.translatesAutoresizingMaskIntoConstraints = NO;
        resetBtn.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
        [resetBtn applyStyle];
        resetBtn.tag = (NSInteger)[bindings indexOfObject:binding];
        resetBtn.target = self;
        resetBtn.action = @selector(resetBindingClicked:);
        [card addSubview:resetBtn];

        [NSLayoutConstraint activateConstraints:@[
            [card.heightAnchor constraintEqualToConstant:78],
            [lbl.centerYAnchor constraintEqualToAnchor:card.centerYAnchor],
            [lbl.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:20],

            [resetBtn.centerYAnchor constraintEqualToAnchor:card.centerYAnchor],
            [resetBtn.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-18],
            [resetBtn.widthAnchor constraintEqualToConstant:92],
            [resetBtn.heightAnchor constraintEqualToConstant:30],

            [changeBtn.centerYAnchor constraintEqualToAnchor:card.centerYAnchor],
            [changeBtn.trailingAnchor constraintEqualToAnchor:resetBtn.leadingAnchor constant:-8],
            [changeBtn.widthAnchor constraintEqualToConstant:78],
            [changeBtn.heightAnchor constraintEqualToConstant:30],

            [rec.centerYAnchor constraintEqualToAnchor:card.centerYAnchor],
            [rec.leadingAnchor constraintGreaterThanOrEqualToAnchor:lbl.trailingAnchor constant:16],
            [rec.trailingAnchor constraintEqualToAnchor:changeBtn.leadingAnchor constant:-18],
            [rec.widthAnchor constraintGreaterThanOrEqualToConstant:190]
        ]];
    }
}

#pragma mark - Lifecycle

- (void)moduleWillAppear {
    [self refreshUI];
}

- (void)moduleWillDisappear {
    for (FLHotkeyRecorderField *r in self.recorders) {
        [r stopRecording];
    }
}

- (void)refreshLiveState {
    [self refreshUI];
}

- (void)applyTheme {
    self.view.layer.backgroundColor = [FLTheme canvasBackgroundColor].CGColor;
    self.titleLabel.textColor = [FLTheme textPrimaryColor];
    self.subtitleLabel.textColor = [FLTheme textSecondaryColor];
    self.toggleDescLbl.textColor = [FLTheme textSecondaryColor];
    self.cycleDescLbl.textColor = [FLTheme textSecondaryColor];
    self.axGrantedPill.textColor = [FLTheme accentGreenColor];
    self.axGrantedPill.pillBg = [FLTheme pillGreenBgColor];
    [self.axGrantedPill setNeedsDisplay:YES];

    self.axSub.textColor = [FLTheme textSecondaryColor];
    self.axBtn.bgColor = [FLTheme pillAmberBgColor];
    self.axBtn.borderColor = [FLTheme warningBannerBorderColor];
    self.axBtn.titleColor = [FLTheme accentAmberColor];
    [self.axBtn applyStyle];

    self.conflictLabel.textColor = [FLTheme accentAmberColor];
    self.swapLabel.textColor = [FLTheme textSecondaryColor];
    self.perGameSummaryLbl.textColor = [FLTheme textPrimaryColor];
    self.escTipLbl.textColor = [FLTheme textSecondaryColor];

    for (NSView *sub in self.cycleRowStack.arrangedSubviews) {
        if ([sub isKindOfClass:[FLPillLabel class]]) {
            FLPillLabel *chip = (FLPillLabel *)sub;
            chip.textColor = [FLTheme textPrimaryColor];
            chip.pillBg = [FLTheme pillNeutralBgColor];
            [chip setNeedsDisplay:YES];
        } else if ([sub isKindOfClass:[NSTextField class]]) {
            ((NSTextField *)sub).textColor = [FLTheme textMutedColor];
        }
    }

    for (NSView *card in self.bindingsStack.arrangedSubviews) {
        for (NSView *sub in card.subviews) {
            if ([sub isKindOfClass:[FLActionButton class]]) {
                FLActionButton *btn = (FLActionButton *)sub;
                btn.bgColor = [FLTheme secondaryButtonBgColor];
                btn.borderColor = [FLTheme secondaryButtonBorderColor];
                btn.titleColor = [FLTheme secondaryButtonTextColor];
                [btn applyStyle];
            } else if ([sub isKindOfClass:[NSTextField class]]) {
                ((NSTextField *)sub).textColor = [FLTheme textSecondaryColor];
            }
        }
    }

    [FLTheme refreshThemedSurfaceHierarchy:self.view];
    [self refreshUI];
}

- (BOOL)handleEscapeKey {
    for (FLHotkeyRecorderField *r in self.recorders) {
        if (r.recording) {
            [r stopRecording];
            return YES;
        }
    }
    return NO;
}

#pragma mark - Refresh & Actions

- (void)applyLanguage {
    self.titleLabel.stringValue = FLLoc(@"hk.title");
    self.subtitleLabel.stringValue = FLLoc(@"hk.subtitle");
    self.axGrantedPill.stringValue = FLLoc(@"hk.native_ok");
    self.axBtn.title = FLLoc(@"hk.open_ax");
    self.toggleTitleLbl.stringValue = FLLoc(@"hk.toggle_t");
    self.toggleDescLbl.stringValue = FLLoc(@"hk.toggle_d");
    self.cycleTitleLbl.stringValue = FLLoc(@"hk.cycle_t");
    self.cycleDescLbl.stringValue = FLLoc(@"hk.cycle_d");
    self.escTipLbl.stringValue = FLLoc(@"hk.esc_tip");
    [self rebuildBindingCards];
    [self refreshUI];
}

- (void)refreshUI {
    FLAppSettings *s = self.engine.store.settings;
    self.masterSwitch.state = s.globalHotkeyEnabled ? NSControlStateValueOn : NSControlStateValueOff;

    BOOL masterOn = s.globalHotkeyEnabled;
    NSString *warning = self.engine.hotkeys.registrationWarning;
    BOOL showWarning = (masterOn && warning.length > 0);
    self.axGrantedPill.hidden = !(masterOn && !showWarning);
    self.axBanner.hidden = !showWarning;
    if (showWarning) {
        self.axBanner.layer.backgroundColor = [FLTheme warningBannerBgColor].CGColor;
        self.axBanner.layer.borderColor = [FLTheme warningBannerBorderColor].CGColor;
        self.axIcon.image = [NSImage imageWithSystemSymbolName:@"exclamationmark.shield.fill" accessibilityDescription:nil];
        self.axIcon.contentTintColor = [FLTheme accentAmberColor];
        self.axTitle.stringValue = FLLoc(@"hk.reserved_t");
        self.axTitle.textColor = [FLTheme textPrimaryColor];
        self.axSub.stringValue = warning;
        self.axBtn.hidden = NO;
    }

    NSArray<FLHotkeyBinding *> *bindings = s.hotkeyBindings;
    for (NSUInteger i = 0; i < bindings.count && i < self.recorders.count; i++) {
        FLHotkeyRecorderField *r = self.recorders[i];
        if (!r.recording) {
            r.keyCode = bindings[i].keyCode;
            r.modifiers = bindings[i].modifiers;
            [r refreshDisplay];
        }
    }

    self.bindingsStack.alphaValue = masterOn ? 1.0 : 0.45;
    self.modesRow.alphaValue = masterOn ? 1.0 : 0.45;

    BOOL isCycle = [s.hotkeyMode isEqualToString:@"cycle"];
    self.toggleModeCard.layer.borderWidth = isCycle ? 1.0 : 2.0;
    self.toggleModeCard.layer.borderColor = isCycle
        ? [FLTheme cardBorderColor].CGColor
        : (masterOn ? [FLTheme accentBlueColor].CGColor : [FLTheme mutedSelectedBorderColor].CGColor);
    self.toggleModeCard.layer.backgroundColor = isCycle
        ? [FLTheme cardBackgroundColor].CGColor
        : (masterOn ? [FLTheme infoCardBgColor].CGColor : [FLTheme cardBackgroundColor].CGColor);

    // Per-game custom pair summary
    NSMutableArray<NSString *> *customGames = [NSMutableArray array];
    for (FLGameEntry *g in self.engine.store.games) {
        if (g.useCustomHotkeyPair) {
            [customGames addObject:[NSString stringWithFormat:@"%@ (%@↔%@)",
                                    g.name, fl_fps_label(g.hotkeyFpsA), fl_fps_label(g.hotkeyFpsB)]];
        }
    }
    NSString *combo = fl_hotkey_display_string(s.hotkeyKeyCode, s.hotkeyModifiers);
    if (customGames.count > 0) {
        self.perGameSummaryLbl.stringValue = [NSString stringWithFormat:FLLoc(@"hk.custom_pairs"),
                                              [customGames componentsJoinedByString:@" · "]];
    } else {
        self.perGameSummaryLbl.stringValue = [NSString stringWithFormat:FLLoc(@"hk.all_global"), combo];
    }

    self.cycleModeCard.layer.borderWidth = isCycle ? 2.0 : 1.0;
    self.cycleModeCard.layer.borderColor = isCycle
        ? (masterOn ? [FLTheme accentBlueColor].CGColor : [FLTheme mutedSelectedBorderColor].CGColor)
        : [FLTheme cardBorderColor].CGColor;
    self.cycleModeCard.layer.backgroundColor = isCycle
        ? (masterOn ? [FLTheme infoCardBgColor].CGColor : [FLTheme cardBackgroundColor].CGColor)
        : [FLTheme cardBackgroundColor].CGColor;

    self.toggleTitleLbl.textColor = isCycle ? [FLTheme textSecondaryColor] : [FLTheme textPrimaryColor];
    self.cycleTitleLbl.textColor = isCycle ? [FLTheme textPrimaryColor] : [FLTheme textSecondaryColor];

    self.fpsAPopup.enabled = !isCycle;
    self.fpsBPopup.enabled = !isCycle;
    [self.fpsAPopup selectItemWithTag:s.globalFpsA];
    [self.fpsBPopup selectItemWithTag:s.globalFpsB];
}

- (void)masterSwitchChanged:(FLToggleSwitch *)sender {
    self.engine.store.settings.globalHotkeyEnabled = (sender.state == NSControlStateValueOn);
    [self.engine.store saveSettings];
    [self.engine refreshHotkeys];
    [self refreshUI];
    if (self.engine.onPolicyApplied) self.engine.onPolicyApplied();
}

- (void)grantAccessibilityClicked:(id)sender {
    (void)sender;
    [self.engine.launcher openAccessibilitySettings];
}

- (void)resetBindingClicked:(FLActionButton *)sender {
    NSInteger idx = sender.tag;
    NSArray<FLHotkeyBinding *> *bindings = self.engine.store.settings.hotkeyBindings;
    if (idx < 0 || idx >= (NSInteger)bindings.count) return;
    [bindings[(NSUInteger)idx] resetKeyToDefault];
    [self.engine.store.settings syncFlatPropertiesFromPrimaryBinding];
    [self.engine.store saveSettings];
    [self.engine refreshHotkeys];
    self.conflictLabel.hidden = YES;
    [self refreshUI];
}

- (void)selectToggleMode:(id)sender {
    (void)sender;
    self.engine.store.settings.hotkeyMode = @"toggle";
    [self.engine.store.settings syncPrimaryBindingFromFlatProperties];
    [self.engine.store saveSettings];
    [self.engine refreshHotkeys];
    [self refreshUI];
}

- (void)selectCycleMode:(id)sender {
    (void)sender;
    self.engine.store.settings.hotkeyMode = @"cycle";
    [self.engine.store.settings syncPrimaryBindingFromFlatProperties];
    [self.engine.store saveSettings];
    [self.engine refreshHotkeys];
    [self refreshUI];
}

- (void)pairPopupChanged:(id)sender {
    (void)sender;
    self.engine.store.settings.globalFpsA = self.fpsAPopup.selectedItem.tag;
    self.engine.store.settings.globalFpsB = self.fpsBPopup.selectedItem.tag;
    [self.engine.store.settings syncPrimaryBindingFromFlatProperties];
    [self.engine.store saveSettings];
    [self.engine refreshHotkeys];
}

@end
