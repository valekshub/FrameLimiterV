#import "FLEnergyThermalViewController.h"
#import "FLPolicyEngine.h"
#import "FLGameStore.h"
#import "FLHardwareMonitor.h"
#import "FLProcessLauncher.h"
#import "FLControls.h"
#import "FLTheme.h"
#import "FLLocalizer.h"

@interface FLEnergyThermalViewController ()
@property (nonatomic, strong) FLPolicyEngine *engine;
@property (nonatomic, strong) NSTextField *titleLabel;
@property (nonatomic, strong) NSTextField *subtitleLabel;
@property (nonatomic, strong) NSImageView *battIconView;
@property (nonatomic, strong) NSTextField *battTitleLabel;
@property (nonatomic, strong) NSTextField *battDescLabel;
@property (nonatomic, strong) NSImageView *thermIconView;
@property (nonatomic, strong) NSTextField *thermTitleLabel;
@property (nonatomic, strong) NSTextField *thermDescLabel;
@property (nonatomic, strong) NSTextField *prioHeaderLabel;
@property (nonatomic, strong) NSTextField *prioSubLabel;
@property (nonatomic, strong) NSStackView *prioChainStack;
@property (nonatomic, strong) FLActionButton *openConfigBtn;
@property (nonatomic, strong) FLToggleSwitch *batteryAutoSwitch;
@property (nonatomic, strong) FLToggleSwitch *thermalGuardSwitch;
@property (nonatomic, strong) FLPillLabel *powerStatusPill;
@property (nonatomic, strong) FLPillLabel *thermalStatusPill;
@property (nonatomic, strong) FLPillLabel *effectivePolicyPill;
@end

@implementation FLEnergyThermalViewController

- (instancetype)initWithPolicyEngine:(FLPolicyEngine *)engine {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _engine = engine;
    }
    return self;
}

- (NSString *)moduleId { return @"energy"; }
- (NSString *)sidebarTitle { return FLLoc(@"sidebar.energy"); }
- (NSString *)sidebarSymbolName { return @"bolt.batteryblock"; }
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

    NSTextField *title = [NSTextField labelWithString:FLLoc(@"en.title")];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    title.font = [NSFont systemFontOfSize:30 weight:NSFontWeightBold];
    title.textColor = [FLTheme textPrimaryColor];
    [v addSubview:title];
    self.titleLabel = title;

    NSTextField *subtitle = [NSTextField labelWithString:FLLoc(@"en.subtitle")];
    subtitle.translatesAutoresizingMaskIntoConstraints = NO;
    subtitle.font = [NSFont systemFontOfSize:14 weight:NSFontWeightRegular];
    subtitle.textColor = [FLTheme textSecondaryColor];
    [v addSubview:subtitle];
    self.subtitleLabel = subtitle;

    NSScrollView *scroll = [[NSScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.hasVerticalScroller = YES;
    scroll.autohidesScrollers = YES;
    scroll.drawsBackground = NO;
    [v addSubview:scroll];

    FLFlippedView *doc = [[FLFlippedView alloc] initWithFrame:NSMakeRect(0, 0, 760, 500)];
    doc.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.documentView = doc;

    NSView *col = [[NSView alloc] init];
    col.translatesAutoresizingMaskIntoConstraints = NO;
    [doc addSubview:col];

    NSView *cardsRow = [[NSView alloc] init];
    cardsRow.translatesAutoresizingMaskIntoConstraints = NO;
    [col addSubview:cardsRow];

    // ---- Card 1: Modo Batería Automático ----
    NSView *battCard = [FLTheme makeCardView];
    [cardsRow addSubview:battCard];

    NSImageView *battIcon = [[NSImageView alloc] init];
    battIcon.translatesAutoresizingMaskIntoConstraints = NO;
    battIcon.image = [NSImage imageWithSystemSymbolName:@"battery.100" accessibilityDescription:nil];
    battIcon.symbolConfiguration = [NSImageSymbolConfiguration configurationWithPointSize:34 weight:NSFontWeightMedium];
    battIcon.contentTintColor = [FLTheme accentGreenColor];
    [battCard addSubview:battIcon];
    self.battIconView = battIcon;

    self.batteryAutoSwitch = [[FLToggleSwitch alloc] init];
    self.batteryAutoSwitch.translatesAutoresizingMaskIntoConstraints = NO;
    self.batteryAutoSwitch.target = self;
    self.batteryAutoSwitch.action = @selector(batterySwitchChanged:);
    [battCard addSubview:self.batteryAutoSwitch];

    NSTextField *battTitle = [NSTextField labelWithString:FLLoc(@"en.batt_t")];
    battTitle.translatesAutoresizingMaskIntoConstraints = NO;
    battTitle.font = [NSFont systemFontOfSize:17 weight:NSFontWeightSemibold];
    battTitle.textColor = [FLTheme textPrimaryColor];
    [battCard addSubview:battTitle];
    self.battTitleLabel = battTitle;

    NSTextField *battDesc = [NSTextField wrappingLabelWithString:FLLoc(@"en.batt_d")];
    battDesc.translatesAutoresizingMaskIntoConstraints = NO;
    battDesc.font = [NSFont systemFontOfSize:13 weight:NSFontWeightRegular];
    battDesc.textColor = [FLTheme textSecondaryColor];
    [battCard addSubview:battDesc];
    self.battDescLabel = battDesc;

    self.powerStatusPill = [[FLPillLabel alloc] init];
    self.powerStatusPill.translatesAutoresizingMaskIntoConstraints = NO;
    self.powerStatusPill.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    self.powerStatusPill.padding = NSEdgeInsetsMake(4, 12, 4, 12);
    [battCard addSubview:self.powerStatusPill];

    // ---- Card 2: Protección Térmica ----
    NSView *thermCard = [FLTheme makeCardView];
    [cardsRow addSubview:thermCard];

    NSImageView *thermIcon = [[NSImageView alloc] init];
    thermIcon.translatesAutoresizingMaskIntoConstraints = NO;
    thermIcon.image = [NSImage imageWithSystemSymbolName:@"thermometer.medium" accessibilityDescription:nil];
    thermIcon.symbolConfiguration = [NSImageSymbolConfiguration configurationWithPointSize:34 weight:NSFontWeightMedium];
    thermIcon.contentTintColor = [FLTheme accentAmberColor];
    [thermCard addSubview:thermIcon];
    self.thermIconView = thermIcon;

    self.thermalGuardSwitch = [[FLToggleSwitch alloc] init];
    self.thermalGuardSwitch.translatesAutoresizingMaskIntoConstraints = NO;
    self.thermalGuardSwitch.target = self;
    self.thermalGuardSwitch.action = @selector(thermalSwitchChanged:);
    [thermCard addSubview:self.thermalGuardSwitch];

    NSTextField *thermTitle = [NSTextField labelWithString:FLLoc(@"en.therm_t")];
    thermTitle.translatesAutoresizingMaskIntoConstraints = NO;
    thermTitle.font = [NSFont systemFontOfSize:17 weight:NSFontWeightSemibold];
    thermTitle.textColor = [FLTheme textPrimaryColor];
    [thermCard addSubview:thermTitle];
    self.thermTitleLabel = thermTitle;

    NSTextField *thermDesc = [NSTextField wrappingLabelWithString:FLLoc(@"en.therm_d")];
    thermDesc.translatesAutoresizingMaskIntoConstraints = NO;
    thermDesc.font = [NSFont systemFontOfSize:13 weight:NSFontWeightRegular];
    thermDesc.textColor = [FLTheme textSecondaryColor];
    [thermCard addSubview:thermDesc];
    self.thermDescLabel = thermDesc;

    self.thermalStatusPill = [[FLPillLabel alloc] init];
    self.thermalStatusPill.translatesAutoresizingMaskIntoConstraints = NO;
    self.thermalStatusPill.font = [NSFont systemFontOfSize:12 weight:NSFontWeightSemibold];
    self.thermalStatusPill.padding = NSEdgeInsetsMake(4, 12, 4, 12);
    [thermCard addSubview:self.thermalStatusPill];

    // ---- Card 3: Prioridad y estado efectivo ----
    NSView *priorityCard = [FLTheme makeCardView];
    [col addSubview:priorityCard];

    NSTextField *prioHeader = [NSTextField labelWithString:FLLoc(@"en.prio_h")];
    prioHeader.translatesAutoresizingMaskIntoConstraints = NO;
    prioHeader.font = [NSFont systemFontOfSize:11 weight:NSFontWeightBold];
    prioHeader.textColor = [FLTheme textSecondaryColor];
    [priorityCard addSubview:prioHeader];
    self.prioHeaderLabel = prioHeader;

    NSTextField *prioSub = [NSTextField wrappingLabelWithString:FLLoc(@"en.prio_sub")];
    prioSub.translatesAutoresizingMaskIntoConstraints = NO;
    prioSub.font = [NSFont systemFontOfSize:12 weight:NSFontWeightRegular];
    prioSub.textColor = [FLTheme textSecondaryColor];
    [priorityCard addSubview:prioSub];
    self.prioSubLabel = prioSub;

    NSStackView *prioChain = [[NSStackView alloc] init];
    prioChain.translatesAutoresizingMaskIntoConstraints = NO;
    prioChain.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    prioChain.alignment = NSLayoutAttributeCenterY;
    prioChain.spacing = 6.0;
    [priorityCard addSubview:prioChain];
    self.prioChainStack = prioChain;

    NSArray<NSString *> *steps = @[FLLoc(@"en.step1"), FLLoc(@"en.step2"), FLLoc(@"en.step3"), FLLoc(@"en.step4")];
    for (NSUInteger i = 0; i < steps.count; i++) {
        if (i > 0) {
            NSTextField *arr = [NSTextField labelWithString:@"→"];
            arr.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightMedium];
            arr.textColor = [FLTheme textMutedColor];
            [prioChain addArrangedSubview:arr];
        }
        FLPillLabel *chip = [[FLPillLabel alloc] init];
        chip.stringValue = steps[i];
        chip.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightMedium];
        chip.textColor = [FLTheme textPrimaryColor];
        chip.pillBg = [FLTheme pillNeutralBgColor];
        chip.padding = NSEdgeInsetsMake(3, 8, 3, 8);
        [prioChain addArrangedSubview:chip];
    }

    self.effectivePolicyPill = [[FLPillLabel alloc] init];
    self.effectivePolicyPill.translatesAutoresizingMaskIntoConstraints = NO;
    self.effectivePolicyPill.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    self.effectivePolicyPill.padding = NSEdgeInsetsMake(4, 12, 4, 12);
    [priorityCard addSubview:self.effectivePolicyPill];

    FLActionButton *openConfigBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"en.open_cfg")];
    openConfigBtn.translatesAutoresizingMaskIntoConstraints = NO;
    openConfigBtn.font = [NSFont systemFontOfSize:12.5 weight:NSFontWeightMedium];
    [openConfigBtn applyStyle];
    openConfigBtn.target = self;
    openConfigBtn.action = @selector(openConfigFolderClicked:);
    [col addSubview:openConfigBtn];
    self.openConfigBtn = openConfigBtn;

    NSLayoutConstraint *colPrefWidth = [col.widthAnchor constraintEqualToAnchor:doc.widthAnchor constant:-64];
    colPrefWidth.priority = NSLayoutPriorityDefaultHigh;

    [NSLayoutConstraint activateConstraints:@[
        [title.topAnchor constraintEqualToAnchor:v.topAnchor constant:40],
        [title.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:32],

        [subtitle.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:6],
        [subtitle.leadingAnchor constraintEqualToAnchor:title.leadingAnchor],

        [scroll.topAnchor constraintEqualToAnchor:subtitle.bottomAnchor constant:20],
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
        [col.bottomAnchor constraintEqualToAnchor:doc.bottomAnchor constant:-24],

        [cardsRow.topAnchor constraintEqualToAnchor:col.topAnchor],
        [cardsRow.leadingAnchor constraintEqualToAnchor:col.leadingAnchor],
        [cardsRow.trailingAnchor constraintEqualToAnchor:col.trailingAnchor],

        [battCard.topAnchor constraintEqualToAnchor:cardsRow.topAnchor],
        [battCard.leadingAnchor constraintEqualToAnchor:cardsRow.leadingAnchor],
        [battCard.bottomAnchor constraintEqualToAnchor:cardsRow.bottomAnchor],

        [thermCard.topAnchor constraintEqualToAnchor:cardsRow.topAnchor],
        [thermCard.leadingAnchor constraintEqualToAnchor:battCard.trailingAnchor constant:18],
        [thermCard.trailingAnchor constraintEqualToAnchor:cardsRow.trailingAnchor],
        [thermCard.bottomAnchor constraintEqualToAnchor:cardsRow.bottomAnchor],
        [battCard.widthAnchor constraintEqualToAnchor:thermCard.widthAnchor],

        // Battery card internals
        [battIcon.topAnchor constraintEqualToAnchor:battCard.topAnchor constant:22],
        [battIcon.leadingAnchor constraintEqualToAnchor:battCard.leadingAnchor constant:22],
        [battIcon.widthAnchor constraintEqualToConstant:48],
        [battIcon.heightAnchor constraintEqualToConstant:40],

        [self.batteryAutoSwitch.centerYAnchor constraintEqualToAnchor:battIcon.centerYAnchor],
        [self.batteryAutoSwitch.trailingAnchor constraintEqualToAnchor:battCard.trailingAnchor constant:-22],

        [battTitle.topAnchor constraintEqualToAnchor:battIcon.bottomAnchor constant:20],
        [battTitle.leadingAnchor constraintEqualToAnchor:battCard.leadingAnchor constant:22],
        [battTitle.trailingAnchor constraintEqualToAnchor:battCard.trailingAnchor constant:-22],

        [battDesc.topAnchor constraintEqualToAnchor:battTitle.bottomAnchor constant:8],
        [battDesc.leadingAnchor constraintEqualToAnchor:battTitle.leadingAnchor],
        [battDesc.trailingAnchor constraintEqualToAnchor:battTitle.trailingAnchor],

        [self.powerStatusPill.topAnchor constraintEqualToAnchor:battDesc.bottomAnchor constant:18],
        [self.powerStatusPill.leadingAnchor constraintEqualToAnchor:battTitle.leadingAnchor],
        [self.powerStatusPill.bottomAnchor constraintEqualToAnchor:battCard.bottomAnchor constant:-22],

        // Thermal card internals
        [thermIcon.topAnchor constraintEqualToAnchor:thermCard.topAnchor constant:22],
        [thermIcon.leadingAnchor constraintEqualToAnchor:thermCard.leadingAnchor constant:22],
        [thermIcon.widthAnchor constraintEqualToConstant:40],
        [thermIcon.heightAnchor constraintEqualToConstant:40],

        [self.thermalGuardSwitch.centerYAnchor constraintEqualToAnchor:thermIcon.centerYAnchor],
        [self.thermalGuardSwitch.trailingAnchor constraintEqualToAnchor:thermCard.trailingAnchor constant:-22],

        [thermTitle.topAnchor constraintEqualToAnchor:thermIcon.bottomAnchor constant:20],
        [thermTitle.leadingAnchor constraintEqualToAnchor:thermCard.leadingAnchor constant:22],
        [thermTitle.trailingAnchor constraintEqualToAnchor:thermCard.trailingAnchor constant:-22],

        [thermDesc.topAnchor constraintEqualToAnchor:thermTitle.bottomAnchor constant:8],
        [thermDesc.leadingAnchor constraintEqualToAnchor:thermTitle.leadingAnchor],
        [thermDesc.trailingAnchor constraintEqualToAnchor:thermTitle.trailingAnchor],

        [self.thermalStatusPill.topAnchor constraintEqualToAnchor:thermDesc.bottomAnchor constant:18],
        [self.thermalStatusPill.leadingAnchor constraintEqualToAnchor:thermTitle.leadingAnchor],
        [self.thermalStatusPill.bottomAnchor constraintEqualToAnchor:thermCard.bottomAnchor constant:-22],

        // Priority & Effective Status Card
        [priorityCard.topAnchor constraintEqualToAnchor:cardsRow.bottomAnchor constant:16],
        [priorityCard.leadingAnchor constraintEqualToAnchor:col.leadingAnchor],
        [priorityCard.trailingAnchor constraintEqualToAnchor:col.trailingAnchor],

        [prioHeader.topAnchor constraintEqualToAnchor:priorityCard.topAnchor constant:16],
        [prioHeader.leadingAnchor constraintEqualToAnchor:priorityCard.leadingAnchor constant:20],

        [prioSub.topAnchor constraintEqualToAnchor:prioHeader.bottomAnchor constant:4],
        [prioSub.leadingAnchor constraintEqualToAnchor:priorityCard.leadingAnchor constant:20],
        [prioSub.trailingAnchor constraintEqualToAnchor:priorityCard.trailingAnchor constant:-20],

        [prioChain.topAnchor constraintEqualToAnchor:prioSub.bottomAnchor constant:10],
        [prioChain.leadingAnchor constraintEqualToAnchor:priorityCard.leadingAnchor constant:20],
        [prioChain.trailingAnchor constraintLessThanOrEqualToAnchor:priorityCard.trailingAnchor constant:-20],

        [self.effectivePolicyPill.topAnchor constraintEqualToAnchor:prioChain.bottomAnchor constant:12],
        [self.effectivePolicyPill.leadingAnchor constraintEqualToAnchor:priorityCard.leadingAnchor constant:20],
        [self.effectivePolicyPill.bottomAnchor constraintEqualToAnchor:priorityCard.bottomAnchor constant:-16],

        [openConfigBtn.topAnchor constraintEqualToAnchor:priorityCard.bottomAnchor constant:18],
        [openConfigBtn.trailingAnchor constraintEqualToAnchor:col.trailingAnchor],
        [openConfigBtn.bottomAnchor constraintEqualToAnchor:col.bottomAnchor],
        [openConfigBtn.widthAnchor constraintEqualToConstant:218],
        [openConfigBtn.heightAnchor constraintEqualToConstant:32]
    ]];

    [self refreshUI];
}

- (void)moduleWillAppear {
    [self.engine.hardware refreshNow];
    [self refreshUI];
}

- (void)refreshLiveState {
    [self refreshUI];
}

- (void)applyTheme {
    self.view.layer.backgroundColor = [FLTheme canvasBackgroundColor].CGColor;
    self.titleLabel.textColor = [FLTheme textPrimaryColor];
    self.subtitleLabel.textColor = [FLTheme textSecondaryColor];

    self.battIconView.contentTintColor = [FLTheme accentGreenColor];
    self.battTitleLabel.textColor = [FLTheme textPrimaryColor];
    self.battDescLabel.textColor = [FLTheme textSecondaryColor];

    self.thermIconView.contentTintColor = [FLTheme accentAmberColor];
    self.thermTitleLabel.textColor = [FLTheme textPrimaryColor];
    self.thermDescLabel.textColor = [FLTheme textSecondaryColor];

    self.prioHeaderLabel.textColor = [FLTheme textSecondaryColor];
    self.prioSubLabel.textColor = [FLTheme textSecondaryColor];
    for (NSView *sub in self.prioChainStack.arrangedSubviews) {
        if ([sub isKindOfClass:[FLPillLabel class]]) {
            FLPillLabel *chip = (FLPillLabel *)sub;
            chip.textColor = [FLTheme textPrimaryColor];
            chip.pillBg = [FLTheme pillNeutralBgColor];
            [chip setNeedsDisplay:YES];
        } else if ([sub isKindOfClass:[NSTextField class]]) {
            ((NSTextField *)sub).textColor = [FLTheme textMutedColor];
        }
    }

    self.openConfigBtn.bgColor = [FLTheme secondaryButtonBgColor];
    self.openConfigBtn.borderColor = [FLTheme secondaryButtonBorderColor];
    self.openConfigBtn.titleColor = [FLTheme secondaryButtonTextColor];
    [self.openConfigBtn applyStyle];

    [FLTheme refreshThemedSurfaceHierarchy:self.view];
    [self refreshUI];
}

- (void)applyLanguage {
    self.titleLabel.stringValue = FLLoc(@"en.title");
    self.subtitleLabel.stringValue = FLLoc(@"en.subtitle");
    self.battTitleLabel.stringValue = FLLoc(@"en.batt_t");
    self.battDescLabel.stringValue = FLLoc(@"en.batt_d");
    self.thermTitleLabel.stringValue = FLLoc(@"en.therm_t");
    self.thermDescLabel.stringValue = FLLoc(@"en.therm_d");
    self.prioHeaderLabel.stringValue = FLLoc(@"en.prio_h");
    self.prioSubLabel.stringValue = FLLoc(@"en.prio_sub");
    NSArray<NSString *> *steps = @[FLLoc(@"en.step1"), FLLoc(@"en.step2"), FLLoc(@"en.step3"), FLLoc(@"en.step4")];
    NSUInteger stepIdx = 0;
    for (NSView *sub in self.prioChainStack.arrangedSubviews) {
        if ([sub isKindOfClass:[FLPillLabel class]] && stepIdx < steps.count) {
            FLPillLabel *chip = (FLPillLabel *)sub;
            chip.stringValue = steps[stepIdx++];
            [chip invalidateIntrinsicContentSize];
            [chip setNeedsDisplay:YES];
        }
    }
    self.openConfigBtn.title = FLLoc(@"en.open_cfg");
    [self refreshUI];
}

- (void)refreshUI {
    FLAppSettings *s = self.engine.store.settings;
    self.batteryAutoSwitch.state = s.autoPowerProfileEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    self.thermalGuardSwitch.state = s.thermalGuardEnabled ? NSControlStateValueOn : NSControlStateValueOff;

    FLHardwareMonitor *hw = self.engine.hardware;
    self.powerStatusPill.stringValue = [NSString stringWithFormat:FLLoc(@"en.power_fmt"), [hw powerStatusDescription]];
    if (hw.onBattery) {
        self.powerStatusPill.pillBg = [FLTheme pillAmberBgColor];
        self.powerStatusPill.textColor = [FLTheme accentAmberColor];
    } else {
        self.powerStatusPill.pillBg = [FLTheme pillNeutralBgColor];
        self.powerStatusPill.textColor = [FLTheme textPrimaryColor];
    }
    [self.powerStatusPill setNeedsDisplay:YES];

    self.thermalStatusPill.stringValue = [NSString stringWithFormat:FLLoc(@"en.therm_fmt"), [hw thermalStatusDescription]];
    switch (hw.thermalState) {
        case NSProcessInfoThermalStateNominal:
            self.thermalStatusPill.pillBg = [FLTheme pillGreenBgColor];
            self.thermalStatusPill.textColor = [FLTheme accentGreenColor];
            break;
        case NSProcessInfoThermalStateFair:
            self.thermalStatusPill.pillBg = [FLTheme pillYellowBgColor];
            self.thermalStatusPill.textColor = [FLTheme pillYellowTextColor];
            break;
        case NSProcessInfoThermalStateSerious:
            self.thermalStatusPill.pillBg = [FLTheme pillAmberBgColor];
            self.thermalStatusPill.textColor = [FLTheme accentAmberColor];
            break;
        case NSProcessInfoThermalStateCritical:
            self.thermalStatusPill.pillBg = [FLTheme pillRedBgColor];
            self.thermalStatusPill.textColor = [FLTheme pillRedTextColor];
            break;
    }
    [self.thermalStatusPill setNeedsDisplay:YES];

    // Effective intervention summary
    if (self.engine.thermalThrottleActive) {
        self.effectivePolicyPill.stringValue = [NSString stringWithFormat:FLLoc(@"en.eff_thermal"),
                                                (long)self.engine.thermalEffectiveCap];
        self.effectivePolicyPill.pillBg = [FLTheme pillAmberBgColor];
        self.effectivePolicyPill.textColor = [FLTheme accentAmberColor];
    } else if (s.autoPowerProfileEnabled && hw.onBattery) {
        self.effectivePolicyPill.stringValue = FLLoc(@"en.eff_battery");
        self.effectivePolicyPill.pillBg = [FLTheme pillAmberBgColor];
        self.effectivePolicyPill.textColor = [FLTheme accentAmberColor];
    } else if (!s.autoPowerProfileEnabled && !s.thermalGuardEnabled) {
        self.effectivePolicyPill.stringValue = FLLoc(@"en.eff_off");
        self.effectivePolicyPill.pillBg = [FLTheme pillNeutralBgColor];
        self.effectivePolicyPill.textColor = [FLTheme textSecondaryColor];
    } else {
        self.effectivePolicyPill.stringValue = FLLoc(@"en.eff_idle");
        self.effectivePolicyPill.pillBg = [FLTheme pillGreenBgColor];
        self.effectivePolicyPill.textColor = [FLTheme accentGreenColor];
    }
    [self.effectivePolicyPill setNeedsDisplay:YES];
}

- (void)batterySwitchChanged:(FLToggleSwitch *)sender {
    self.engine.store.settings.autoPowerProfileEnabled = (sender.state == NSControlStateValueOn);
    [self.engine.store saveSettings];
    [self.engine reevaluateAutomaticForegroundPolicyForReason:@"settings-battery"];
}

- (void)thermalSwitchChanged:(FLToggleSwitch *)sender {
    self.engine.store.settings.thermalGuardEnabled = (sender.state == NSControlStateValueOn);
    [self.engine.store saveSettings];
    [self.engine reevaluateAutomaticForegroundPolicyForReason:@"settings-thermal"];
}

- (void)openConfigFolderClicked:(id)sender {
    (void)sender;
    NSString *base = [self.engine.store baseDir];
    [[NSFileManager defaultManager] createDirectoryAtPath:base withIntermediateDirectories:YES attributes:nil error:nil];
    [self.engine.launcher openDirectoryInFinder:base];
}

@end
