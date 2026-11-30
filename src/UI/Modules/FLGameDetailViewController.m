#import "FLGameDetailViewController.h"
#import "FLPolicyEngine.h"
#import "FLGameStore.h"
#import "FLBundleInspector.h"
#import "FLWrapperService.h"
#import "FLProcessLauncher.h"
#import "FLHardwareMonitor.h"
#import "FLHotkeyService.h"
#import "FLSystemPrimitives.h"
#import "FLControls.h"
#import "FLTheme.h"
#import "FLLocalizer.h"
#import <QuartzCore/QuartzCore.h>
#include <math.h>

@interface FLGameDetailViewController () <NSTextFieldDelegate, NSPopoverDelegate>
@property (nonatomic, strong) FLPolicyEngine *engine;
@property (nonatomic, strong, readwrite) FLGameEntry *game;
@property (nonatomic, strong) FLCooldownManager *cooldowns;

@property (nonatomic, assign) BOOL leavingView;
@property (nonatomic, assign) BOOL customInCooldown;
@property (nonatomic, assign) BOOL hotkeyInCooldown;

// Themeable labels/buttons/badges
@property (nonatomic, strong) FLActionButton *backBtn;
@property (nonatomic, strong) NSTextField *missLabel;
@property (nonatomic, strong) FLActionButton *relocateBtn;
@property (nonatomic, strong) FLActionButton *removeMissBtn;
@property (nonatomic, strong) NSTextField *switchCaptionLabel;
@property (nonatomic, strong) NSTextField *fpsHeaderLabel;
@property (nonatomic, strong) NSTextField *customFpsLabel;
@property (nonatomic, strong) NSImageView *bgIconView;
@property (nonatomic, strong) NSTextField *bgTitleLabel;
@property (nonatomic, strong) NSTextField *bgSubLabel;
@property (nonatomic, strong) NSTextField *bgUnitLabel;
@property (nonatomic, strong) NSImageView *battIconView;
@property (nonatomic, strong) NSTextField *battTitleLabel;
@property (nonatomic, strong) NSTextField *battSubLabel;
@property (nonatomic, strong) NSMutableArray<FLPillLabel *> *liveBadges;
@property (nonatomic, strong) NSMutableArray<FLPillLabel *> *restartBadges;

// Header & missing banner
@property (nonatomic, strong) NSView *missingBanner;
@property (nonatomic, strong) NSLayoutConstraint *missingBannerHeightConstraint;
@property (nonatomic, strong) NSView *permBanner;
@property (nonatomic, strong) NSLayoutConstraint *permBannerHeightConstraint;
@property (nonatomic, strong) NSTextField *permBannerLabel;
@property (nonatomic, strong) FLActionButton *permBannerBtn;
@property (nonatomic, strong) NSLayoutConstraint *headerTopSpacingConstraint;
@property (nonatomic, strong) NSImageView *iconView;
@property (nonatomic, strong) NSTextField *titleLabel;
@property (nonatomic, strong) NSTextField *metaLabel;
@property (nonatomic, strong) FLPillLabel *livePill;
@property (nonatomic, strong) NSTextField *signStatusLabel;
@property (nonatomic, strong) FLActionButton *reactivateBtn;
@property (nonatomic, strong) NSTextField *restartNoticeLabel;
@property (nonatomic, strong) FLToggleSwitch *enableSwitch;
@property (nonatomic, strong) FLActionButton *playBtn;
@property (nonatomic, strong, nullable) NSTimer *playStabilizeTimer;
@property (nonatomic, assign) int capturedLivePid;
@property (nonatomic, assign) BOOL liveInitialWrapperState;
@property (nonatomic, assign) BOOL liveInitialHudState;

// FPS block
@property (nonatomic, strong) FLPresetButtonGroup *fpsPresets;
@property (nonatomic, strong) NSTextField *customFpsField;
@property (nonatomic, strong) NSStepper *customStepper;
@property (nonatomic, strong) FLPillLabel *fluidityBadge;
@property (nonatomic, assign) NSInteger lastPresetFps;

// Background & Battery
@property (nonatomic, strong) FLToggleSwitch *bgLimitSwitch;
@property (nonatomic, strong) FLCooldownSegmentedControl *bgFpsSegment;
@property (nonatomic, strong) FLToggleSwitch *batterySwitch;
@property (nonatomic, strong) FLCooldownSegmentedControl *batteryFpsSegment;
@property (nonatomic, strong) FLPillLabel *batteryLivePill;
@property (nonatomic, strong) NSButton *batteryHintBtn;
@property (nonatomic, assign) NSInteger lastNonZeroBatteryFps;

// Bottom bar
@property (nonatomic, strong) FLActionButton *hotkeyChipBtn;
@property (nonatomic, strong) FLToggleSwitch *metalHudSwitch;
@property (nonatomic, strong) NSTextField *metalHudLabel;
@property (nonatomic, strong) FLPillLabel *metalHudRestartPill;
@property (nonatomic, strong) FLActionButton *diagBtn;

// Popovers
@property (nonatomic, strong) NSPopover *activePopover;
@property (nonatomic, strong) FLToggleSwitch *popoverCustomPairSwitch;
@property (nonatomic, strong) NSPopUpButton *popoverFpsAPopup;
@property (nonatomic, strong) NSPopUpButton *popoverFpsBPopup;
@property (nonatomic, strong) NSView *popoverPairRow;
@end

static NSMutableSet<NSString *> *fl_playPreparingPaths(void) {
    static NSMutableSet<NSString *> *s = nil;
    if (!s) s = [NSMutableSet set];
    return s;
}

static NSMutableDictionary<NSString *, NSNumber *> *fl_playStabilizeUntilByPath(void) {
    static NSMutableDictionary<NSString *, NSNumber *> *d = nil;
    if (!d) d = [NSMutableDictionary dictionary];
    return d;
}

@implementation FLGameDetailViewController

- (instancetype)initWithPolicyEngine:(FLPolicyEngine *)engine game:(FLGameEntry *)game {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _engine = engine;
        _game = game;
        _cooldowns = [[FLCooldownManager alloc] init];
        _lastNonZeroBatteryFps = (game.batteryFps > 0) ? game.batteryFps : 30;
        _lastPresetFps = (game.fpsPreset >= 0) ? game.fpsPreset : 60;
        _liveBadges = [NSMutableArray array];
        _restartBadges = [NSMutableArray array];
    }
    return self;
}

- (void)loadView {
    NSView *root = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 760, 620)];
    root.wantsLayer = YES;
    root.layer.backgroundColor = [FLTheme canvasBackgroundColor].CGColor;
    self.view = root;
    [self buildUI];
}

- (FLPillLabel *)makeLiveBadge {
    FLPillLabel *p = [[FLPillLabel alloc] init];
    p.translatesAutoresizingMaskIntoConstraints = NO;
    p.stringValue = FLLoc(@"common.live");
    p.font = [NSFont systemFontOfSize:9.5 weight:NSFontWeightSemibold];
    p.textColor = [FLTheme accentGreenColor];
    p.pillBg = [FLTheme pillGreenBgColor];
    p.padding = NSEdgeInsetsMake(1.5, 6, 1.5, 6);
    [self.liveBadges addObject:p];
    return p;
}

- (FLPillLabel *)makeRestartBadge {
    FLPillLabel *p = [[FLPillLabel alloc] init];
    p.translatesAutoresizingMaskIntoConstraints = NO;
    p.stringValue = FLLoc(@"common.restart_req");
    p.font = [NSFont systemFontOfSize:9.5 weight:NSFontWeightSemibold];
    p.textColor = [FLTheme accentAmberColor];
    p.pillBg = [FLTheme pillAmberBgColor];
    p.padding = NSEdgeInsetsMake(1.5, 6, 1.5, 6);
    p.toolTip = FLLoc(@"detail.restart_tip");
    [self.restartBadges addObject:p];
    return p;
}

- (void)buildUI {
    NSView *v = self.view;

    FLActionButton *backBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"detail.back")];
    backBtn.translatesAutoresizingMaskIntoConstraints = NO;
    backBtn.font = [NSFont systemFontOfSize:13 weight:NSFontWeightMedium];
    [backBtn applyStyle];
    backBtn.target = self;
    backBtn.action = @selector(backClicked:);
    [v addSubview:backBtn];
    self.backBtn = backBtn;

    NSScrollView *scroll = [[NSScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.hasVerticalScroller = YES;
    scroll.autohidesScrollers = YES;
    scroll.drawsBackground = NO;
    [v addSubview:scroll];

    FLFlippedView *doc = [[FLFlippedView alloc] initWithFrame:NSMakeRect(0, 0, 760, 560)];
    doc.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.documentView = doc;

    NSView *col = [[NSView alloc] init];
    col.translatesAutoresizingMaskIntoConstraints = NO;
    [doc addSubview:col];

    // ---- Missing Banner ----
    self.missingBanner = [FLTheme makeCardView];
    self.missingBanner.layer.borderColor = [FLTheme errorCardBorderColor].CGColor;
    self.missingBanner.layer.backgroundColor = [FLTheme errorBannerBgColor].CGColor;
    [col addSubview:self.missingBanner];

    NSTextField *missLbl = [NSTextField labelWithString:FLLoc(@"detail.missing_msg")];
    missLbl.translatesAutoresizingMaskIntoConstraints = NO;
    missLbl.font = [NSFont systemFontOfSize:12.5 weight:NSFontWeightMedium];
    missLbl.textColor = [FLTheme errorBannerTextColor];
    [self.missingBanner addSubview:missLbl];
    self.missLabel = missLbl;

    FLActionButton *relocateBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"detail.relocate")];
    relocateBtn.translatesAutoresizingMaskIntoConstraints = NO;
    relocateBtn.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightSemibold];
    [relocateBtn applyStyle];
    relocateBtn.target = self;
    relocateBtn.action = @selector(relocateClicked:);
    [self.missingBanner addSubview:relocateBtn];
    self.relocateBtn = relocateBtn;

    FLActionButton *removeMissBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"detail.remove")];
    removeMissBtn.translatesAutoresizingMaskIntoConstraints = NO;
    removeMissBtn.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightSemibold];
    removeMissBtn.bgColor = [FLTheme pillRedBgColor];
    removeMissBtn.borderColor = [FLTheme errorCardBorderColor];
    removeMissBtn.titleColor = [FLTheme pillRedTextColor];
    [removeMissBtn applyStyle];
    removeMissBtn.target = self;
    removeMissBtn.action = @selector(removeGameClicked:);
    [self.missingBanner addSubview:removeMissBtn];
    self.removeMissBtn = removeMissBtn;

    // ---- App Management Permission Banner ----
    self.permBanner = [FLTheme makeCardView];
    self.permBanner.layer.borderColor = [FLTheme accentAmberColor].CGColor;
    self.permBanner.layer.backgroundColor = [FLTheme pillAmberBgColor].CGColor;
    self.permBanner.hidden = YES;
    [col addSubview:self.permBanner];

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

    // ---- Header Card ----
    NSView *headerCard = [FLTheme makeCardView];
    [col addSubview:headerCard];

    self.iconView = [[NSImageView alloc] init];
    self.iconView.translatesAutoresizingMaskIntoConstraints = NO;
    self.iconView.imageScaling = NSImageScaleProportionallyUpOrDown;
    self.iconView.wantsLayer = YES;
    self.iconView.layer.cornerRadius = 16.0;
    self.iconView.layer.masksToBounds = YES;
    [headerCard addSubview:self.iconView];

    self.titleLabel = [NSTextField labelWithString:@""];
    self.titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.titleLabel.font = [NSFont systemFontOfSize:23 weight:NSFontWeightBold];
    self.titleLabel.textColor = [FLTheme textPrimaryColor];
    self.titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [headerCard addSubview:self.titleLabel];

    self.metaLabel = [NSTextField labelWithString:@""];
    self.metaLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.metaLabel.font = [NSFont systemFontOfSize:13 weight:NSFontWeightRegular];
    self.metaLabel.textColor = [FLTheme textSecondaryColor];
    [headerCard addSubview:self.metaLabel];

    self.livePill = [[FLPillLabel alloc] init];
    self.livePill.translatesAutoresizingMaskIntoConstraints = NO;
    self.livePill.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightSemibold];
    [headerCard addSubview:self.livePill];

    self.signStatusLabel = [NSTextField labelWithString:@""];
    self.signStatusLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.signStatusLabel.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightRegular];
    self.signStatusLabel.textColor = [FLTheme textSecondaryColor];
    [headerCard addSubview:self.signStatusLabel];

    self.reactivateBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"detail.reactivate")];
    self.reactivateBtn.translatesAutoresizingMaskIntoConstraints = NO;
    self.reactivateBtn.bgColor = [FLTheme pillAmberBgColor];
    self.reactivateBtn.borderColor = [FLTheme warningBannerBorderColor];
    self.reactivateBtn.titleColor = [FLTheme accentAmberColor];
    self.reactivateBtn.font = [NSFont systemFontOfSize:11 weight:NSFontWeightSemibold];
    [self.reactivateBtn applyStyle];
    self.reactivateBtn.target = self;
    self.reactivateBtn.action = @selector(reactivateClicked:);
    self.reactivateBtn.hidden = YES;
    [headerCard addSubview:self.reactivateBtn];

    self.enableSwitch = [[FLToggleSwitch alloc] init];
    self.enableSwitch.translatesAutoresizingMaskIntoConstraints = NO;
    self.enableSwitch.target = self;
    self.enableSwitch.action = @selector(enableSwitchChanged:);
    self.enableSwitch.toolTip = FLLoc(@"detail.limiter_tip");

    NSTextField *switchCaption = [NSTextField labelWithString:FLLoc(@"detail.limiter_active")];
    switchCaption.translatesAutoresizingMaskIntoConstraints = NO;
    switchCaption.font = [NSFont systemFontOfSize:11 weight:NSFontWeightMedium];
    switchCaption.textColor = [FLTheme textSecondaryColor];
    switchCaption.alignment = NSTextAlignmentCenter;
    switchCaption.toolTip = FLLoc(@"detail.restart_tip");
    self.switchCaptionLabel = switchCaption;

    FLPillLabel *wrapperRestartPill = [self makeRestartBadge];

    NSStackView *wrapperControlStack = [NSStackView stackViewWithViews:@[self.enableSwitch, switchCaption, wrapperRestartPill]];
    wrapperControlStack.translatesAutoresizingMaskIntoConstraints = NO;
    wrapperControlStack.orientation = NSUserInterfaceLayoutOrientationVertical;
    wrapperControlStack.alignment = NSLayoutAttributeCenterX;
    wrapperControlStack.spacing = 3.0;
    [headerCard addSubview:wrapperControlStack];

    NSView *signRow = [[NSView alloc] init];
    signRow.translatesAutoresizingMaskIntoConstraints = NO;
    [signRow addSubview:self.signStatusLabel];
    [signRow addSubview:self.reactivateBtn];

    self.restartNoticeLabel = [NSTextField wrappingLabelWithString:@""];
    self.restartNoticeLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.restartNoticeLabel.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightMedium];
    self.restartNoticeLabel.textColor = [FLTheme accentAmberColor];
    self.restartNoticeLabel.hidden = YES;

    NSStackView *headerFooterStack = [NSStackView stackViewWithViews:@[signRow, self.restartNoticeLabel]];
    headerFooterStack.translatesAutoresizingMaskIntoConstraints = NO;
    headerFooterStack.orientation = NSUserInterfaceLayoutOrientationVertical;
    headerFooterStack.alignment = NSLayoutAttributeLeading;
    headerFooterStack.spacing = 6.0;
    headerFooterStack.detachesHiddenViews = YES;
    [headerCard addSubview:headerFooterStack];

    self.playBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"detail.play")];
    self.playBtn.translatesAutoresizingMaskIntoConstraints = NO;
    self.playBtn.cornerRad = 10.0;
    self.playBtn.font = [NSFont systemFontOfSize:14.5 weight:NSFontWeightSemibold];
    self.playBtn.bgColor = [FLTheme accentGreenColor];
    self.playBtn.borderColor = nil;
    self.playBtn.titleColor = [FLTheme accentTextOnFillColor];
    self.playBtn.toolTip = FLLoc(@"detail.play_tip");
    [self.playBtn applyStyle];
    self.playBtn.target = self;
    self.playBtn.action = @selector(playClicked:);
    [headerCard addSubview:self.playBtn];

    // ---- Card: Límite de FPS (2-row responsive layout) ----
    NSView *fpsCard = [FLTheme makeCardView];
    [col addSubview:fpsCard];

    NSTextField *fpsHeader = [NSTextField labelWithString:FLLoc(@"detail.fps_header")];
    fpsHeader.translatesAutoresizingMaskIntoConstraints = NO;
    fpsHeader.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightBold];
    fpsHeader.textColor = [FLTheme textSecondaryColor];
    [fpsCard addSubview:fpsHeader];
    self.fpsHeaderLabel = fpsHeader;

    FLPillLabel *fpsLivePill = [self makeLiveBadge];
    [fpsCard addSubview:fpsLivePill];

    NSTextField *customLbl = [NSTextField labelWithString:@"Custom"];
    customLbl.translatesAutoresizingMaskIntoConstraints = NO;
    customLbl.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    customLbl.textColor = [FLTheme textSecondaryColor];
    self.customFpsLabel = customLbl;

    self.customFpsField = [[NSTextField alloc] init];
    self.customFpsField.translatesAutoresizingMaskIntoConstraints = NO;
    self.customFpsField.placeholderString = FLLoc(@"detail.custom_ph");
    self.customFpsField.alignment = NSTextAlignmentCenter;
    self.customFpsField.font = [NSFont systemFontOfSize:13 weight:NSFontWeightSemibold];
    self.customFpsField.wantsLayer = YES;
    self.customFpsField.layer.cornerRadius = 7.0;
    self.customFpsField.layer.borderWidth = 1.5;
    self.customFpsField.layer.borderColor = [FLTheme controlBorderColor].CGColor;
    self.customFpsField.toolTip = FLLoc(@"detail.custom_tip");
    self.customFpsField.delegate = self;
    self.customFpsField.target = self;
    self.customFpsField.action = @selector(customFpsCommitted:);

    self.customStepper = [[NSStepper alloc] init];
    self.customStepper.translatesAutoresizingMaskIntoConstraints = NO;
    self.customStepper.minValue = 5;
    self.customStepper.maxValue = 240;
    self.customStepper.increment = 1;
    self.customStepper.valueWraps = NO;
    self.customStepper.integerValue = 60;
    self.customStepper.toolTip = FLLoc(@"detail.stepper_tip");
    self.customStepper.target = self;
    self.customStepper.action = @selector(customStepperChanged:);

    self.fluidityBadge = [[FLPillLabel alloc] init];
    self.fluidityBadge.translatesAutoresizingMaskIntoConstraints = NO;
    self.fluidityBadge.font = [NSFont systemFontOfSize:10.5 weight:NSFontWeightSemibold];
    self.fluidityBadge.hidden = YES;

    NSStackView *customRowStack = [NSStackView stackViewWithViews:@[customLbl, self.customFpsField, self.customStepper, self.fluidityBadge]];
    customRowStack.translatesAutoresizingMaskIntoConstraints = NO;
    customRowStack.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    customRowStack.alignment = NSLayoutAttributeCenterY;
    customRowStack.spacing = 6.0;
    customRowStack.detachesHiddenViews = YES;
    [fpsCard addSubview:customRowStack];

    __weak typeof(self) weakSelf = self;
    self.fpsPresets = [[FLPresetButtonGroup alloc] initWithTitles:@[@"Off", @"60", @"30", @"20", @"15"]
                                                             tags:@[@0, @60, @30, @20, @15]];
    self.fpsPresets.translatesAutoresizingMaskIntoConstraints = NO;
    self.fpsPresets.toolTip = FLLoc(@"detail.presets_tip");
    self.fpsPresets.onSelectTag = ^(NSInteger tag) {
        [weakSelf presetSelected:tag];
    };
    [fpsCard addSubview:self.fpsPresets];

    // ---- Row of 2 Cards: Segundo plano | En batería ----
    NSView *twoColRow = [[NSView alloc] init];
    twoColRow.translatesAutoresizingMaskIntoConstraints = NO;
    [col addSubview:twoColRow];

    NSView *bgCard = [FLTheme makeCardView];
    [twoColRow addSubview:bgCard];

    NSImageView *bgIcon = [[NSImageView alloc] init];
    bgIcon.translatesAutoresizingMaskIntoConstraints = NO;
    bgIcon.image = [NSImage imageWithSystemSymbolName:@"macwindow" accessibilityDescription:nil];
    bgIcon.contentTintColor = [FLTheme textSecondaryColor];
    [bgCard addSubview:bgIcon];
    self.bgIconView = bgIcon;

    NSTextField *bgLbl = [NSTextField labelWithString:FLLoc(@"detail.bg_title")];
    bgLbl.translatesAutoresizingMaskIntoConstraints = NO;
    bgLbl.font = [NSFont systemFontOfSize:14.5 weight:NSFontWeightSemibold];
    bgLbl.textColor = [FLTheme textPrimaryColor];
    [bgCard addSubview:bgLbl];
    self.bgTitleLabel = bgLbl;

    NSTextField *bgSub = [NSTextField labelWithString:FLLoc(@"detail.bg_sub")];
    bgSub.translatesAutoresizingMaskIntoConstraints = NO;
    bgSub.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightRegular];
    bgSub.textColor = [FLTheme textSecondaryColor];
    [bgCard addSubview:bgSub];
    self.bgSubLabel = bgSub;

    FLPillLabel *bgLivePill = [self makeLiveBadge];
    [bgCard addSubview:bgLivePill];

    self.bgLimitSwitch = [[FLToggleSwitch alloc] init];
    self.bgLimitSwitch.translatesAutoresizingMaskIntoConstraints = NO;
    self.bgLimitSwitch.toolTip = FLLoc(@"detail.bg_switch_tip");
    self.bgLimitSwitch.target = self;
    self.bgLimitSwitch.action = @selector(bgSwitchChanged:);
    [bgCard addSubview:self.bgLimitSwitch];

    self.bgFpsSegment = [FLCooldownSegmentedControl segmentedControlWithLabels:@[@"10", @"5", @"1"]
                                                                  trackingMode:NSSegmentSwitchTrackingSelectOne
                                                                        target:self
                                                                        action:@selector(bgFpsSegmentChanged:)];
    self.bgFpsSegment.translatesAutoresizingMaskIntoConstraints = NO;
    self.bgFpsSegment.segmentDistribution = NSSegmentDistributionFillEqually;
    self.bgFpsSegment.toolTip = FLLoc(@"detail.bg_seg_tip");
    [bgCard addSubview:self.bgFpsSegment];

    NSTextField *bgUnitLbl = [NSTextField labelWithString:@"FPS"];
    bgUnitLbl.translatesAutoresizingMaskIntoConstraints = NO;
    bgUnitLbl.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    bgUnitLbl.textColor = [FLTheme textSecondaryColor];
    [bgCard addSubview:bgUnitLbl];
    self.bgUnitLabel = bgUnitLbl;

    NSView *battCard = [FLTheme makeCardView];
    [twoColRow addSubview:battCard];

    NSImageView *battIcon = [[NSImageView alloc] init];
    battIcon.translatesAutoresizingMaskIntoConstraints = NO;
    battIcon.image = [NSImage imageWithSystemSymbolName:@"battery.75percent" accessibilityDescription:nil];
    battIcon.contentTintColor = [FLTheme textSecondaryColor];
    [battCard addSubview:battIcon];
    self.battIconView = battIcon;

    NSTextField *battLbl = [NSTextField labelWithString:FLLoc(@"detail.batt_title")];
    battLbl.translatesAutoresizingMaskIntoConstraints = NO;
    battLbl.font = [NSFont systemFontOfSize:14.5 weight:NSFontWeightSemibold];
    battLbl.textColor = [FLTheme textPrimaryColor];
    [battCard addSubview:battLbl];
    self.battTitleLabel = battLbl;

    NSTextField *battSub = [NSTextField labelWithString:FLLoc(@"detail.batt_sub")];
    battSub.translatesAutoresizingMaskIntoConstraints = NO;
    battSub.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightRegular];
    battSub.textColor = [FLTheme textSecondaryColor];
    [battCard addSubview:battSub];
    self.battSubLabel = battSub;

    self.batteryLivePill = [self makeLiveBadge];
    [battCard addSubview:self.batteryLivePill];

    self.batterySwitch = [[FLToggleSwitch alloc] init];
    self.batterySwitch.translatesAutoresizingMaskIntoConstraints = NO;
    self.batterySwitch.toolTip = FLLoc(@"detail.batt_switch_tip");
    self.batterySwitch.target = self;
    self.batterySwitch.action = @selector(batterySwitchChanged:);
    [battCard addSubview:self.batterySwitch];

    self.batteryFpsSegment = [FLCooldownSegmentedControl segmentedControlWithLabels:@[FLLoc(@"detail.batt_same"), @"30", @"20", @"15"]
                                                                       trackingMode:NSSegmentSwitchTrackingSelectOne
                                                                             target:self
                                                                             action:@selector(batteryFpsSegmentChanged:)];
    self.batteryFpsSegment.translatesAutoresizingMaskIntoConstraints = NO;
    self.batteryFpsSegment.segmentDistribution = NSSegmentDistributionFillEqually;
    self.batteryFpsSegment.toolTip = FLLoc(@"detail.batt_seg_tip");
    [battCard addSubview:self.batteryFpsSegment];

    self.batteryHintBtn = [[NSButton alloc] init];
    self.batteryHintBtn.translatesAutoresizingMaskIntoConstraints = NO;
    self.batteryHintBtn.bordered = NO;
    self.batteryHintBtn.alignment = NSTextAlignmentLeft;
    self.batteryHintBtn.target = self;
    self.batteryHintBtn.action = @selector(batteryHintClicked:);
    [battCard addSubview:self.batteryHintBtn];

    // ---- Bottom Bar: Hotkey Chip | Metal HUD | Diagnóstico ----
    NSView *bottomRow = [[NSView alloc] init];
    bottomRow.translatesAutoresizingMaskIntoConstraints = NO;
    [col addSubview:bottomRow];

    self.hotkeyChipBtn = [[FLActionButton alloc] initWithTitle:@"Atajo: ⌥⌘L (Global)"];
    self.hotkeyChipBtn.translatesAutoresizingMaskIntoConstraints = NO;
    self.hotkeyChipBtn.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    self.hotkeyChipBtn.cornerRad = 8.0;
    self.hotkeyChipBtn.toolTip = FLLoc(@"detail.hk_chip_tip");
    [self.hotkeyChipBtn applyStyle];
    self.hotkeyChipBtn.target = self;
    self.hotkeyChipBtn.action = @selector(hotkeyChipClicked:);
    [bottomRow addSubview:self.hotkeyChipBtn];

    NSView *hudChip = [FLTheme makeCardView];
    hudChip.layer.cornerRadius = 8.0;
    [bottomRow addSubview:hudChip];

    self.metalHudLabel = [NSTextField labelWithString:@"Metal HUD"];
    self.metalHudLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.metalHudLabel.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    self.metalHudLabel.textColor = [FLTheme textPrimaryColor];

    self.metalHudRestartPill = [self makeRestartBadge];

    self.metalHudSwitch = [[FLToggleSwitch alloc] init];
    self.metalHudSwitch.translatesAutoresizingMaskIntoConstraints = NO;
    self.metalHudSwitch.toolTip = FLLoc(@"detail.hud_tip");
    self.metalHudSwitch.target = self;
    self.metalHudSwitch.action = @selector(hudSwitchChanged:);

    NSStackView *hudStack = [NSStackView stackViewWithViews:@[self.metalHudLabel, self.metalHudRestartPill, self.metalHudSwitch]];
    hudStack.translatesAutoresizingMaskIntoConstraints = NO;
    hudStack.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    hudStack.alignment = NSLayoutAttributeCenterY;
    hudStack.spacing = 8.0;
    hudStack.detachesHiddenViews = YES;
    [hudChip addSubview:hudStack];

    self.diagBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"detail.diag")];
    self.diagBtn.translatesAutoresizingMaskIntoConstraints = NO;
    self.diagBtn.font = [NSFont systemFontOfSize:12.5 weight:NSFontWeightMedium];
    self.diagBtn.toolTip = FLLoc(@"detail.diag_tip");
    [self.diagBtn applyStyle];
    self.diagBtn.target = self;
    self.diagBtn.action = @selector(diagnosticsClicked:);
    [bottomRow addSubview:self.diagBtn];

    // ---- Layout Constraints ----
    self.missingBannerHeightConstraint = [self.missingBanner.heightAnchor constraintEqualToConstant:0];
    self.permBannerHeightConstraint = [self.permBanner.heightAnchor constraintEqualToConstant:0];
    self.headerTopSpacingConstraint = [headerCard.topAnchor constraintEqualToAnchor:self.permBanner.bottomAnchor constant:0];
    NSLayoutConstraint *colPrefWidth = [col.widthAnchor constraintEqualToAnchor:doc.widthAnchor constant:-56];
    colPrefWidth.priority = NSLayoutPriorityDefaultHigh;

    [NSLayoutConstraint activateConstraints:@[
        [backBtn.topAnchor constraintEqualToAnchor:v.topAnchor constant:22],
        [backBtn.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:28],
        [backBtn.widthAnchor constraintEqualToConstant:114],
        [backBtn.heightAnchor constraintEqualToConstant:30],

        [scroll.topAnchor constraintEqualToAnchor:backBtn.bottomAnchor constant:12],
        [scroll.leadingAnchor constraintEqualToAnchor:v.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:v.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:v.bottomAnchor],

        [doc.leadingAnchor constraintEqualToAnchor:scroll.contentView.leadingAnchor],
        [doc.trailingAnchor constraintEqualToAnchor:scroll.contentView.trailingAnchor],
        [doc.topAnchor constraintEqualToAnchor:scroll.contentView.topAnchor],

        [col.centerXAnchor constraintEqualToAnchor:doc.centerXAnchor],
        [col.topAnchor constraintEqualToAnchor:doc.topAnchor constant:6],
        colPrefWidth,
        [col.widthAnchor constraintLessThanOrEqualToConstant:920],
        [col.widthAnchor constraintGreaterThanOrEqualToConstant:560],
        [col.leadingAnchor constraintGreaterThanOrEqualToAnchor:doc.leadingAnchor constant:24],
        [col.trailingAnchor constraintLessThanOrEqualToAnchor:doc.trailingAnchor constant:-24],
        [col.bottomAnchor constraintEqualToAnchor:doc.bottomAnchor constant:-28],

        // Missing banner (cleanly collapses height + spacing when hidden)
        [self.missingBanner.topAnchor constraintEqualToAnchor:col.topAnchor],
        [self.missingBanner.leadingAnchor constraintEqualToAnchor:col.leadingAnchor],
        [self.missingBanner.trailingAnchor constraintEqualToAnchor:col.trailingAnchor],
        self.missingBannerHeightConstraint,

        [self.permBanner.topAnchor constraintEqualToAnchor:self.missingBanner.bottomAnchor constant:0],
        [self.permBanner.leadingAnchor constraintEqualToAnchor:col.leadingAnchor],
        [self.permBanner.trailingAnchor constraintEqualToAnchor:col.trailingAnchor],
        self.permBannerHeightConstraint,
        [missLbl.centerYAnchor constraintEqualToAnchor:self.missingBanner.centerYAnchor],
        [missLbl.leadingAnchor constraintEqualToAnchor:self.missingBanner.leadingAnchor constant:14],
        [removeMissBtn.centerYAnchor constraintEqualToAnchor:self.missingBanner.centerYAnchor],
        [removeMissBtn.trailingAnchor constraintEqualToAnchor:self.missingBanner.trailingAnchor constant:-12],
        [removeMissBtn.widthAnchor constraintEqualToConstant:64],
        [removeMissBtn.heightAnchor constraintEqualToConstant:24],
        [relocateBtn.centerYAnchor constraintEqualToAnchor:self.missingBanner.centerYAnchor],
        [relocateBtn.trailingAnchor constraintEqualToAnchor:removeMissBtn.leadingAnchor constant:-6],
        [relocateBtn.widthAnchor constraintEqualToConstant:86],
        [relocateBtn.heightAnchor constraintEqualToConstant:24],

        // Header Card
        self.headerTopSpacingConstraint,
        [headerCard.leadingAnchor constraintEqualToAnchor:col.leadingAnchor],
        [headerCard.trailingAnchor constraintEqualToAnchor:col.trailingAnchor],

        [self.iconView.topAnchor constraintEqualToAnchor:headerCard.topAnchor constant:16],
        [self.iconView.leadingAnchor constraintEqualToAnchor:headerCard.leadingAnchor constant:18],
        [self.iconView.widthAnchor constraintEqualToConstant:72],
        [self.iconView.heightAnchor constraintEqualToConstant:72],

        [self.playBtn.centerYAnchor constraintEqualToAnchor:self.iconView.centerYAnchor],
        [self.playBtn.trailingAnchor constraintEqualToAnchor:headerCard.trailingAnchor constant:-18],
        [self.playBtn.widthAnchor constraintEqualToConstant:114],
        [self.playBtn.heightAnchor constraintEqualToConstant:40],

        [wrapperControlStack.centerYAnchor constraintEqualToAnchor:self.iconView.centerYAnchor],
        [wrapperControlStack.trailingAnchor constraintEqualToAnchor:self.playBtn.leadingAnchor constant:-20],

        [self.titleLabel.topAnchor constraintEqualToAnchor:self.iconView.topAnchor constant:2],
        [self.titleLabel.leadingAnchor constraintEqualToAnchor:self.iconView.trailingAnchor constant:16],
        [self.titleLabel.trailingAnchor constraintLessThanOrEqualToAnchor:wrapperControlStack.leadingAnchor constant:-14],

        [self.metaLabel.topAnchor constraintEqualToAnchor:self.titleLabel.bottomAnchor constant:4],
        [self.metaLabel.leadingAnchor constraintEqualToAnchor:self.titleLabel.leadingAnchor],

        [self.livePill.topAnchor constraintEqualToAnchor:self.metaLabel.bottomAnchor constant:6],
        [self.livePill.leadingAnchor constraintEqualToAnchor:self.titleLabel.leadingAnchor],

        [headerFooterStack.topAnchor constraintEqualToAnchor:self.iconView.bottomAnchor constant:12],
        [headerFooterStack.leadingAnchor constraintEqualToAnchor:headerCard.leadingAnchor constant:18],
        [headerFooterStack.trailingAnchor constraintEqualToAnchor:headerCard.trailingAnchor constant:-18],
        [headerFooterStack.bottomAnchor constraintEqualToAnchor:headerCard.bottomAnchor constant:-14],

        [signRow.widthAnchor constraintEqualToAnchor:headerFooterStack.widthAnchor],
        [signRow.heightAnchor constraintEqualToConstant:22],
        [self.signStatusLabel.centerYAnchor constraintEqualToAnchor:signRow.centerYAnchor],
        [self.signStatusLabel.leadingAnchor constraintEqualToAnchor:signRow.leadingAnchor],
        [self.reactivateBtn.centerYAnchor constraintEqualToAnchor:signRow.centerYAnchor],
        [self.reactivateBtn.trailingAnchor constraintEqualToAnchor:signRow.trailingAnchor],
        [self.reactivateBtn.widthAnchor constraintEqualToConstant:82],
        [self.reactivateBtn.heightAnchor constraintEqualToConstant:22],

        [self.restartNoticeLabel.widthAnchor constraintEqualToAnchor:headerFooterStack.widthAnchor],

        // FPS Card (2-row layout: top header + custom controls, bottom full-width preset row)
        [fpsCard.topAnchor constraintEqualToAnchor:headerCard.bottomAnchor constant:14],
        [fpsCard.leadingAnchor constraintEqualToAnchor:col.leadingAnchor],
        [fpsCard.trailingAnchor constraintEqualToAnchor:col.trailingAnchor],

        [customRowStack.topAnchor constraintEqualToAnchor:fpsCard.topAnchor constant:12],
        [customRowStack.trailingAnchor constraintEqualToAnchor:fpsCard.trailingAnchor constant:-18],
        [customRowStack.leadingAnchor constraintGreaterThanOrEqualToAnchor:fpsLivePill.trailingAnchor constant:12],

        [self.customFpsField.widthAnchor constraintEqualToConstant:58],
        [self.customFpsField.heightAnchor constraintEqualToConstant:26],

        [fpsHeader.centerYAnchor constraintEqualToAnchor:customRowStack.centerYAnchor],
        [fpsHeader.leadingAnchor constraintEqualToAnchor:fpsCard.leadingAnchor constant:18],
        [fpsLivePill.centerYAnchor constraintEqualToAnchor:fpsHeader.centerYAnchor],
        [fpsLivePill.leadingAnchor constraintEqualToAnchor:fpsHeader.trailingAnchor constant:8],

        [self.fpsPresets.topAnchor constraintEqualToAnchor:customRowStack.bottomAnchor constant:12],
        [self.fpsPresets.leadingAnchor constraintEqualToAnchor:fpsCard.leadingAnchor constant:18],
        [self.fpsPresets.trailingAnchor constraintEqualToAnchor:fpsCard.trailingAnchor constant:-18],
        [self.fpsPresets.bottomAnchor constraintEqualToAnchor:fpsCard.bottomAnchor constant:-16],

        // Two-column row
        [twoColRow.topAnchor constraintEqualToAnchor:fpsCard.bottomAnchor constant:14],
        [twoColRow.leadingAnchor constraintEqualToAnchor:col.leadingAnchor],
        [twoColRow.trailingAnchor constraintEqualToAnchor:col.trailingAnchor],

        [bgCard.topAnchor constraintEqualToAnchor:twoColRow.topAnchor],
        [bgCard.leadingAnchor constraintEqualToAnchor:twoColRow.leadingAnchor],
        [bgCard.bottomAnchor constraintEqualToAnchor:twoColRow.bottomAnchor],

        [battCard.topAnchor constraintEqualToAnchor:twoColRow.topAnchor],
        [battCard.leadingAnchor constraintEqualToAnchor:bgCard.trailingAnchor constant:14],
        [battCard.trailingAnchor constraintEqualToAnchor:twoColRow.trailingAnchor],
        [battCard.bottomAnchor constraintEqualToAnchor:twoColRow.bottomAnchor],
        [bgCard.widthAnchor constraintEqualToAnchor:battCard.widthAnchor],

        // Bg Card internals
        [bgIcon.topAnchor constraintEqualToAnchor:bgCard.topAnchor constant:16],
        [bgIcon.leadingAnchor constraintEqualToAnchor:bgCard.leadingAnchor constant:16],
        [bgIcon.widthAnchor constraintEqualToConstant:18],
        [bgIcon.heightAnchor constraintEqualToConstant:18],

        [bgLbl.centerYAnchor constraintEqualToAnchor:bgIcon.centerYAnchor],
        [bgLbl.leadingAnchor constraintEqualToAnchor:bgIcon.trailingAnchor constant:8],

        [bgLivePill.centerYAnchor constraintEqualToAnchor:bgIcon.centerYAnchor],
        [bgLivePill.leadingAnchor constraintEqualToAnchor:bgLbl.trailingAnchor constant:6],

        [self.bgLimitSwitch.centerYAnchor constraintEqualToAnchor:bgIcon.centerYAnchor],
        [self.bgLimitSwitch.trailingAnchor constraintEqualToAnchor:bgCard.trailingAnchor constant:-16],

        [bgSub.topAnchor constraintEqualToAnchor:bgLbl.bottomAnchor constant:4],
        [bgSub.leadingAnchor constraintEqualToAnchor:bgCard.leadingAnchor constant:16],
        [bgSub.trailingAnchor constraintLessThanOrEqualToAnchor:bgCard.trailingAnchor constant:-16],

        [self.bgFpsSegment.topAnchor constraintEqualToAnchor:bgSub.bottomAnchor constant:10],
        [self.bgFpsSegment.leadingAnchor constraintEqualToAnchor:bgCard.leadingAnchor constant:16],
        [self.bgFpsSegment.widthAnchor constraintEqualToConstant:156],

        [bgUnitLbl.centerYAnchor constraintEqualToAnchor:self.bgFpsSegment.centerYAnchor],
        [bgUnitLbl.leadingAnchor constraintEqualToAnchor:self.bgFpsSegment.trailingAnchor constant:10],

        // Battery Card internals
        [battIcon.topAnchor constraintEqualToAnchor:battCard.topAnchor constant:16],
        [battIcon.leadingAnchor constraintEqualToAnchor:battCard.leadingAnchor constant:16],
        [battIcon.widthAnchor constraintEqualToConstant:18],
        [battIcon.heightAnchor constraintEqualToConstant:18],

        [battLbl.centerYAnchor constraintEqualToAnchor:battIcon.centerYAnchor],
        [battLbl.leadingAnchor constraintEqualToAnchor:battIcon.trailingAnchor constant:8],

        [self.batteryLivePill.centerYAnchor constraintEqualToAnchor:battIcon.centerYAnchor],
        [self.batteryLivePill.leadingAnchor constraintEqualToAnchor:battLbl.trailingAnchor constant:6],

        [self.batterySwitch.centerYAnchor constraintEqualToAnchor:battIcon.centerYAnchor],
        [self.batterySwitch.trailingAnchor constraintEqualToAnchor:battCard.trailingAnchor constant:-16],

        [battSub.topAnchor constraintEqualToAnchor:battLbl.bottomAnchor constant:4],
        [battSub.leadingAnchor constraintEqualToAnchor:battCard.leadingAnchor constant:16],
        [battSub.trailingAnchor constraintLessThanOrEqualToAnchor:battCard.trailingAnchor constant:-16],

        [self.batteryFpsSegment.topAnchor constraintEqualToAnchor:battSub.bottomAnchor constant:10],
        [self.batteryFpsSegment.leadingAnchor constraintEqualToAnchor:battCard.leadingAnchor constant:16],
        [self.batteryFpsSegment.trailingAnchor constraintEqualToAnchor:battCard.trailingAnchor constant:-16],

        [self.batteryHintBtn.topAnchor constraintEqualToAnchor:self.batteryFpsSegment.bottomAnchor constant:8],
        [self.batteryHintBtn.leadingAnchor constraintEqualToAnchor:battCard.leadingAnchor constant:16],
        [self.batteryHintBtn.trailingAnchor constraintEqualToAnchor:battCard.trailingAnchor constant:-16],
        [self.batteryHintBtn.bottomAnchor constraintEqualToAnchor:battCard.bottomAnchor constant:-14],

        // Bottom Bar
        [bottomRow.topAnchor constraintEqualToAnchor:twoColRow.bottomAnchor constant:14],
        [bottomRow.leadingAnchor constraintEqualToAnchor:col.leadingAnchor],
        [bottomRow.trailingAnchor constraintEqualToAnchor:col.trailingAnchor],
        [bottomRow.bottomAnchor constraintEqualToAnchor:col.bottomAnchor],
        [bottomRow.heightAnchor constraintEqualToConstant:36],

        [self.hotkeyChipBtn.centerYAnchor constraintEqualToAnchor:bottomRow.centerYAnchor],
        [self.hotkeyChipBtn.leadingAnchor constraintEqualToAnchor:bottomRow.leadingAnchor],
        [self.hotkeyChipBtn.heightAnchor constraintEqualToConstant:32],
        [self.hotkeyChipBtn.widthAnchor constraintGreaterThanOrEqualToConstant:175],

        [hudChip.centerYAnchor constraintEqualToAnchor:bottomRow.centerYAnchor],
        [hudChip.centerXAnchor constraintEqualToAnchor:bottomRow.centerXAnchor],
        [hudChip.leadingAnchor constraintGreaterThanOrEqualToAnchor:self.hotkeyChipBtn.trailingAnchor constant:10],
        [hudChip.trailingAnchor constraintLessThanOrEqualToAnchor:self.diagBtn.leadingAnchor constant:-10],
        [hudChip.heightAnchor constraintEqualToConstant:32],
        [hudStack.centerYAnchor constraintEqualToAnchor:hudChip.centerYAnchor],
        [hudStack.leadingAnchor constraintEqualToAnchor:hudChip.leadingAnchor constant:12],
        [hudStack.trailingAnchor constraintEqualToAnchor:hudChip.trailingAnchor constant:-10],

        [self.diagBtn.centerYAnchor constraintEqualToAnchor:bottomRow.centerYAnchor],
        [self.diagBtn.trailingAnchor constraintEqualToAnchor:bottomRow.trailingAnchor],
        [self.diagBtn.widthAnchor constraintEqualToConstant:112],
        [self.diagBtn.heightAnchor constraintEqualToConstant:32]
    ]];
}

#pragma mark - Lifecycle

- (void)moduleWillAppear {
    self.leavingView = NO;
    [self refreshUI];
    __weak typeof(self) weakSelf = self;
    [self.engine.store inspectAppBundleAsync:self.game.appPath existing:self.game completion:^(FLGameEntry *entry) {
        (void)entry;
        __strong typeof(weakSelf) s = weakSelf;
        if (s && !s.leavingView) {
            [s refreshUI];
        }
    }];
}

- (void)moduleWillDisappear {
    self.leavingView = YES;
    self.capturedLivePid = 0;
    self.restartNoticeLabel.hidden = YES;
    self.restartNoticeLabel.stringValue = @"";
    [self closePopoverIfNeeded];
    [self.view.window makeFirstResponder:nil];
    [self cancelAllCooldowns];
}

- (void)refreshLiveState {
    [self refreshUI];
}

- (void)applyTheme {
    self.view.layer.backgroundColor = [FLTheme canvasBackgroundColor].CGColor;
    if (self.activePopover) {
        [self closePopoverIfNeeded];
    }

    for (FLActionButton *btn in @[self.backBtn, self.relocateBtn, self.diagBtn]) {
        btn.bgColor = [FLTheme secondaryButtonBgColor];
        btn.borderColor = [FLTheme secondaryButtonBorderColor];
        btn.titleColor = [FLTheme secondaryButtonTextColor];
        [btn applyStyle];
    }

    self.missingBanner.layer.borderColor = [FLTheme errorCardBorderColor].CGColor;
    self.missingBanner.layer.backgroundColor = [FLTheme errorBannerBgColor].CGColor;
    self.missLabel.textColor = [FLTheme errorBannerTextColor];
    self.removeMissBtn.bgColor = [FLTheme pillRedBgColor];
    self.removeMissBtn.borderColor = [FLTheme errorCardBorderColor];
    self.removeMissBtn.titleColor = [FLTheme pillRedTextColor];
    [self.removeMissBtn applyStyle];

    self.titleLabel.textColor = [FLTheme textPrimaryColor];
    self.metaLabel.textColor = [FLTheme textSecondaryColor];
    self.switchCaptionLabel.textColor = [FLTheme textSecondaryColor];
    self.restartNoticeLabel.textColor = [FLTheme accentAmberColor];

    self.reactivateBtn.bgColor = [FLTheme pillAmberBgColor];
    self.reactivateBtn.borderColor = [FLTheme warningBannerBorderColor];
    self.reactivateBtn.titleColor = [FLTheme accentAmberColor];
    [self.reactivateBtn applyStyle];

    self.fpsHeaderLabel.textColor = [FLTheme textSecondaryColor];
    self.customFpsLabel.textColor = [FLTheme textSecondaryColor];

    self.bgIconView.contentTintColor = [FLTheme textSecondaryColor];
    self.bgTitleLabel.textColor = [FLTheme textPrimaryColor];
    self.bgSubLabel.textColor = [FLTheme textSecondaryColor];
    self.bgUnitLabel.textColor = [FLTheme textSecondaryColor];
    self.battIconView.contentTintColor = [FLTheme textSecondaryColor];
    self.battTitleLabel.textColor = [FLTheme textPrimaryColor];
    self.battSubLabel.textColor = [FLTheme textSecondaryColor];

    for (FLPillLabel *p in self.liveBadges) {
        p.textColor = [FLTheme accentGreenColor];
        p.pillBg = [FLTheme pillGreenBgColor];
        [p setNeedsDisplay:YES];
    }
    for (FLPillLabel *p in self.restartBadges) {
        p.textColor = [FLTheme accentAmberColor];
        p.pillBg = [FLTheme pillAmberBgColor];
        [p setNeedsDisplay:YES];
    }

    [FLTheme refreshThemedSurfaceHierarchy:self.view];
    [self refreshUI];
}

- (BOOL)handleEscapeKey {
    if (self.activePopover && self.activePopover.shown) {
        [self.activePopover close];
        return YES;
    }
    if (self.view.window.firstResponder == self.customFpsField.currentEditor) {
        return YES; // Let field editor handle Esc first
    }
    return NO;
}

#pragma mark - Cooldowns (2s Red)

- (void)refreshCustomFieldAppearance {
    if (self.customInCooldown) {
        self.customFpsField.editable = NO;
        self.customFpsField.textColor = [FLTheme cooldownRedColor];
        self.customFpsField.layer.borderColor = [FLTheme cooldownRedColor].CGColor;
        self.customStepper.enabled = NO;
    } else {
        self.customFpsField.editable = YES;
        self.customFpsField.textColor = [FLTheme textPrimaryColor];
        BOOL customActive = (self.game.fpsPreset == -1 && self.game.customFps.length > 0);
        self.customFpsField.layer.borderColor = customActive
            ? [FLTheme accentBlueColor].CGColor
            : [FLTheme controlBorderColor].CGColor;
        self.customStepper.enabled = YES;
    }
}

- (void)applyLanguage {
    if (self.activePopover) {
        [self closePopoverIfNeeded];
    }
    self.backBtn.title = FLLoc(@"detail.back");
    self.missLabel.stringValue = FLLoc(@"detail.missing_msg");
    self.relocateBtn.title = FLLoc(@"detail.relocate");
    self.removeMissBtn.title = FLLoc(@"detail.remove");
    self.reactivateBtn.title = FLLoc(@"detail.reactivate");
    self.enableSwitch.toolTip = FLLoc(@"detail.limiter_tip");
    self.switchCaptionLabel.stringValue = FLLoc(@"detail.limiter_active");
    self.switchCaptionLabel.toolTip = FLLoc(@"detail.restart_tip");
    self.playBtn.toolTip = FLLoc(@"detail.play_tip");
    self.fpsHeaderLabel.stringValue = FLLoc(@"detail.fps_header");
    self.customFpsField.placeholderString = FLLoc(@"detail.custom_ph");
    self.customFpsField.toolTip = FLLoc(@"detail.custom_tip");
    self.customStepper.toolTip = FLLoc(@"detail.stepper_tip");
    self.fpsPresets.toolTip = FLLoc(@"detail.presets_tip");
    self.bgTitleLabel.stringValue = FLLoc(@"detail.bg_title");
    self.bgSubLabel.stringValue = FLLoc(@"detail.bg_sub");
    self.bgLimitSwitch.toolTip = FLLoc(@"detail.bg_switch_tip");
    self.bgFpsSegment.toolTip = FLLoc(@"detail.bg_seg_tip");
    self.battTitleLabel.stringValue = FLLoc(@"detail.batt_title");
    self.battSubLabel.stringValue = FLLoc(@"detail.batt_sub");
    self.batterySwitch.toolTip = FLLoc(@"detail.batt_switch_tip");
    self.batteryFpsSegment.toolTip = FLLoc(@"detail.batt_seg_tip");
    [self.batteryFpsSegment setLabel:FLLoc(@"detail.batt_same") forSegment:0];
    self.hotkeyChipBtn.toolTip = FLLoc(@"detail.hk_chip_tip");
    self.metalHudSwitch.toolTip = FLLoc(@"detail.hud_tip");
    self.diagBtn.title = FLLoc(@"detail.diag");
    self.diagBtn.toolTip = FLLoc(@"detail.diag_tip");
    for (FLPillLabel *p in self.liveBadges) {
        p.stringValue = FLLoc(@"common.live");
        [p invalidateIntrinsicContentSize];
        [p setNeedsDisplay:YES];
    }
    for (FLPillLabel *p in self.restartBadges) {
        p.stringValue = FLLoc(@"common.restart_req");
        p.toolTip = FLLoc(@"detail.restart_tip");
        [p invalidateIntrinsicContentSize];
        [p setNeedsDisplay:YES];
    }
    [self refreshUI];
}

- (void)updateFluidityBadgeForString:(NSString *)raw {
    NSString *trimmed = [raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        self.fluidityBadge.hidden = YES;
        return;
    }
    NSInteger val = [trimmed integerValue];
    if (val <= 0 || val > 1000) {
        self.fluidityBadge.hidden = YES;
        return;
    }
    NSScreen *screen = self.view.window.screen ?: [NSScreen mainScreen];
    NSInteger refreshHz = (screen && screen.maximumFramesPerSecond > 0) ? screen.maximumFramesPerSecond : 60;
    if (refreshHz % val == 0) {
        self.fluidityBadge.stringValue = [NSString stringWithFormat:FLLoc(@"detail.fluid_smooth"), (long)refreshHz];
        self.fluidityBadge.textColor = [FLTheme accentGreenColor];
        self.fluidityBadge.pillBg = [FLTheme pillGreenBgColor];
    } else {
        self.fluidityBadge.stringValue = [NSString stringWithFormat:FLLoc(@"detail.fluid_judder"), (long)refreshHz];
        self.fluidityBadge.textColor = [FLTheme accentAmberColor];
        self.fluidityBadge.pillBg = [FLTheme pillAmberBgColor];
    }
    self.fluidityBadge.hidden = NO;
    [self.fluidityBadge setNeedsDisplay:YES];
}

- (void)setCooldownActive:(BOOL)active forKey:(NSString *)key {
    if ([key isEqualToString:@"enable"]) {
        self.enableSwitch.inCooldown = active;
    } else if ([key isEqualToString:@"fps"]) {
        self.fpsPresets.inCooldown = active;
    } else if ([key isEqualToString:@"custom"]) {
        self.customInCooldown = active;
        [self refreshCustomFieldAppearance];
    } else if ([key isEqualToString:@"bg"]) {
        self.bgLimitSwitch.inCooldown = active;
    } else if ([key isEqualToString:@"bgfps"]) {
        self.bgFpsSegment.inCooldown = active;
    } else if ([key isEqualToString:@"battery"]) {
        self.batterySwitch.inCooldown = active;
        self.batteryFpsSegment.inCooldown = active;
    } else if ([key isEqualToString:@"hud"]) {
        self.metalHudSwitch.inCooldown = active;
    } else if ([key isEqualToString:@"hotkey"]) {
        self.hotkeyInCooldown = active;
        self.popoverCustomPairSwitch.inCooldown = active;
        [self refreshHotkeyChipAppearance];
    }
}

- (void)triggerCooldownForKey:(NSString *)key {
    __weak typeof(self) weakSelf = self;
    [self.cooldowns startCooldownForKey:key onStart:^{
        [weakSelf setCooldownActive:YES forKey:key];
    } onEnd:^{
        [weakSelf setCooldownActive:NO forKey:key];
    }];
}

- (void)cancelAllCooldowns {
    [self.cooldowns cancelAll];
    for (NSString *k in @[@"enable", @"fps", @"custom", @"bg", @"bgfps", @"battery", @"hud", @"hotkey"]) {
        [self setCooldownActive:NO forKey:k];
    }
}

#pragma mark - UI Refresh

- (void)refreshHotkeyChipAppearance {
    FLAppSettings *s = self.engine.store.settings;
    NSString *combo = fl_hotkey_display_string(s.hotkeyKeyCode, s.hotkeyModifiers);
    self.hotkeyChipBtn.title = self.game.useCustomHotkeyPair
        ? [NSString stringWithFormat:FLLoc(@"detail.hk_chip_custom"), combo, fl_fps_label(self.game.hotkeyFpsA), fl_fps_label(self.game.hotkeyFpsB)]
        : [NSString stringWithFormat:FLLoc(@"detail.hk_chip_global"), combo];

    self.hotkeyChipBtn.bgColor = [FLTheme secondaryButtonBgColor];
    if (self.hotkeyInCooldown) {
        self.hotkeyChipBtn.borderColor = [FLTheme cooldownRedColor];
        self.hotkeyChipBtn.titleColor = [FLTheme cooldownRedColor];
    } else if (self.game.useCustomHotkeyPair) {
        self.hotkeyChipBtn.borderColor = [FLTheme accentBlueColor];
        self.hotkeyChipBtn.titleColor = [FLTheme textPrimaryColor];
    } else {
        self.hotkeyChipBtn.borderColor = [FLTheme controlBorderColor];
        self.hotkeyChipBtn.titleColor = [FLTheme textPrimaryColor];
    }
    [self.hotkeyChipBtn applyStyle];
}

- (void)refreshUI {
    FLGameEntry *g = self.game;
    if (!g) return;

    self.missingBanner.hidden = !g.missingOnDisk;
    self.missingBannerHeightConstraint.constant = g.missingOnDisk ? 42.0 : 0.0;
    BOOL permDenied = (self.engine.store.wrapperService.appManagementPermission == FLAppManagementPermissionDenied);
    self.permBanner.hidden = !permDenied;
    self.permBannerHeightConstraint.active = !permDenied;
    self.permBannerLabel.stringValue = FLLoc(@"perm.banner_msg");
    self.permBannerBtn.title = FLLoc(@"perm.banner_btn");
    self.headerTopSpacingConstraint.constant = (g.missingOnDisk || permDenied) ? 14.0 : 0.0;
    self.headerTopSpacingConstraint.constant = g.missingOnDisk ? 10.0 : 0.0;

    self.iconView.image = g.missingOnDisk
        ? [NSImage imageWithSystemSymbolName:@"questionmark.app.dashed" accessibilityDescription:nil]
        : [self.engine.store colorIconForGame:g];
    self.titleLabel.stringValue = g.name ?: @"";
    self.metaLabel.stringValue = [NSString stringWithFormat:@"%@ · %@", g.api, g.arch];

    BOOL isLive = [self.engine isGameCurrentlyLive:g];
    BOOL isMetal = [g.api isEqualToString:@"Metal"];
    if (isLive) {
        int livePid = self.engine.liveStatus.pid;
        if (self.capturedLivePid != livePid) {
            self.capturedLivePid = livePid;
            self.liveInitialWrapperState = g.wrapperPresent;
            self.liveInitialHudState = g.metalHud;
        }
    } else {
        self.capturedLivePid = 0;
    }

    BOOL needsRestartNotice = (isLive &&
                               ((g.wrapperPresent != self.liveInitialWrapperState) ||
                                (isMetal && g.metalHud != self.liveInitialHudState)));
    if (needsRestartNotice) {
        self.restartNoticeLabel.stringValue = FLLoc(@"detail.restart_notice");
        self.restartNoticeLabel.hidden = NO;
    } else {
        self.restartNoticeLabel.stringValue = @"";
        self.restartNoticeLabel.hidden = YES;
    }
    if (g.missingOnDisk) {
        self.livePill.stringValue = FLLoc(@"lib.card_missing");
        self.livePill.textColor = [FLTheme pillRedTextColor];
        self.livePill.pillBg = [FLTheme pillRedBgColor];
        self.playBtn.enabled = NO;
        self.playBtn.alphaValue = 0.4;
    } else if (isLive) {
        int fps = (int)llround(self.engine.liveStatus.measuredFps);
        self.livePill.stringValue = [NSString stringWithFormat:FLLoc(@"detail.running_fmt"), fps];
        self.livePill.textColor = [FLTheme accentGreenColor];
        self.livePill.pillBg = [FLTheme pillGreenBgColor];
        self.playBtn.enabled = YES;
        self.playBtn.alphaValue = 1.0;
        self.playBtn.title = FLLoc(@"detail.focus");
        self.playBtn.bgColor = [FLTheme secondaryButtonBgColor];
        self.playBtn.borderColor = [FLTheme accentGreenColor];
        self.playBtn.titleColor = [FLTheme accentGreenColor];
        [self.playBtn applyStyle];
    } else {
        self.livePill.stringValue = FLLoc(@"detail.stopped");
        self.livePill.textColor = [FLTheme textSecondaryColor];
        self.livePill.pillBg = [FLTheme pillNeutralBgColor];
        self.playBtn.enabled = YES;
        self.playBtn.alphaValue = 1.0;
        self.playBtn.title = FLLoc(@"detail.play");
        self.playBtn.bgColor = [FLTheme accentGreenColor];
        self.playBtn.borderColor = nil;
        self.playBtn.titleColor = [FLTheme currentTheme].isBuiltIn
            ? [FLTheme accentTextOnFillColor]
            : [FLTheme contrastingTextColorForColor:self.playBtn.bgColor];
        [self.playBtn applyStyle];
    }
    [self.livePill setNeedsDisplay:YES];

    if (!g.missingOnDisk && g.appPath.length > 0) {
        BOOL preparing = [fl_playPreparingPaths() containsObject:g.appPath];
        NSTimeInterval until = [fl_playStabilizeUntilByPath()[g.appPath] doubleValue];
        NSTimeInterval now = CFAbsoluteTimeGetCurrent();
        if (preparing) {
            self.playBtn.enabled = NO;
            self.playBtn.alphaValue = 0.85;
            self.playBtn.title = FLLoc(@"detail.play_preparing");
            self.playBtn.bgColor = [FLTheme secondaryButtonBgColor];
            self.playBtn.borderColor = [FLTheme cardBorderColor];
            self.playBtn.titleColor = [FLTheme textSecondaryColor];
            self.playBtn.toolTip = FLLoc(@"detail.play_preparing_tip");
            [self.playBtn applyStyle];
        } else if (until > now) {
            int secs = (int)ceil(until - now);
            if (secs < 1) secs = 1;
            if (secs > 2) secs = 2;
            self.playBtn.enabled = NO;
            self.playBtn.alphaValue = 0.85;
            self.playBtn.title = [NSString stringWithFormat:FLLoc(@"detail.play_preparing_countdown"), secs];
            self.playBtn.bgColor = [FLTheme secondaryButtonBgColor];
            self.playBtn.borderColor = [FLTheme cardBorderColor];
            self.playBtn.titleColor = [FLTheme textSecondaryColor];
            self.playBtn.toolTip = FLLoc(@"detail.play_preparing_tip");
            [self.playBtn applyStyle];
            [self startPlayStabilizeTimerIfNeeded];
        } else {
            [fl_playStabilizeUntilByPath() removeObjectForKey:g.appPath];
            self.playBtn.toolTip = FLLoc(@"detail.play_tip");
        }
    }

    // Switch + sign status
    self.enableSwitch.state = g.wrapperPresent ? NSControlStateValueOn : NSControlStateValueOff;
    self.reactivateBtn.hidden = !g.outdated;
    if (g.missingOnDisk) {
        self.signStatusLabel.stringValue = FLLoc(@"detail.sign_missing");
        self.signStatusLabel.textColor = [FLTheme pillRedTextColor];
        self.enableSwitch.enabled = NO;
    } else if (g.outdated) {
        self.signStatusLabel.stringValue = FLLoc(@"detail.sign_outdated");
        self.signStatusLabel.textColor = [FLTheme accentAmberColor];
        self.enableSwitch.enabled = YES;
    } else if ([g.signStatus isEqualToString:@"restricted"]) {
        self.signStatusLabel.stringValue = FLLoc(@"detail.sign_restricted");
        self.signStatusLabel.textColor = [FLTheme pillRedTextColor];
        self.enableSwitch.enabled = NO;
    } else if ([g.signStatus isEqualToString:@"hardened"]) {
        self.signStatusLabel.stringValue = FLLoc(@"detail.sign_hardened");
        self.signStatusLabel.textColor = [FLTheme accentAmberColor];
        self.enableSwitch.enabled = YES;
    } else {
        self.signStatusLabel.stringValue = FLLoc(@"detail.sign_ok");
        self.signStatusLabel.textColor = [FLTheme textSecondaryColor];
        self.enableSwitch.enabled = YES;
    }

    // FPS Presets & Custom
    BOOL editingCustom = (self.view.window.firstResponder == self.customFpsField.currentEditor);
    if (g.fpsPreset == -1 && g.customFps.length > 0) {
        self.fpsPresets.selectedTag = -1;
        if (!editingCustom && ![self.customFpsField.stringValue isEqualToString:g.customFps]) {
            self.customFpsField.stringValue = g.customFps;
        }
        self.customStepper.integerValue = [g.customFps integerValue];
    } else {
        self.fpsPresets.selectedTag = g.fpsPreset;
        if (!editingCustom && self.customFpsField.stringValue.length > 0) {
            self.customFpsField.stringValue = @"";
        }
        self.customStepper.integerValue = (g.effectiveFps > 0) ? g.effectiveFps : 60;
    }
    [self refreshCustomFieldAppearance];
    [self updateFluidityBadgeForString:self.customFpsField.stringValue];

    // Background
    self.bgLimitSwitch.state = g.bgLimitEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    NSArray<NSNumber *> *bgOpts = @[@10, @5, @1];
    NSUInteger bgIdx = [bgOpts indexOfObject:@(g.bgFps)];
    self.bgFpsSegment.selectedSegment = (bgIdx == NSNotFound) ? 0 : (NSInteger)bgIdx;
    self.bgFpsSegment.alphaValue = g.bgLimitEnabled ? 1.0 : 0.45;
    if (self.bgFpsSegment.inCooldown) {
        self.bgFpsSegment.selectedSegmentBezelColor = [FLTheme cooldownRedColor];
    } else {
        self.bgFpsSegment.selectedSegmentBezelColor = g.bgLimitEnabled ? [FLTheme accentBlueColor] : [FLTheme segmentOffBezelColor];
    }

    // Battery
    if (g.batteryFps > 0) self.lastNonZeroBatteryFps = g.batteryFps;
    self.batterySwitch.state = (g.batteryFps > 0) ? NSControlStateValueOn : NSControlStateValueOff;
    NSArray<NSNumber *> *battOpts = @[@0, @30, @20, @15];
    NSUInteger battIdx = [battOpts indexOfObject:@(g.batteryFps)];
    self.batteryFpsSegment.selectedSegment = (battIdx == NSNotFound) ? 0 : (NSInteger)battIdx;
    self.batteryFpsSegment.alphaValue = (g.batteryFps > 0) ? 1.0 : 0.50;
    [self.batteryFpsSegment refreshTint];

    BOOL powerAutoOn = self.engine.store.settings.autoPowerProfileEnabled;
    self.batteryLivePill.hidden = !powerAutoOn;
    if (powerAutoOn) {
        NSString *txt = [NSString stringWithFormat:FLLoc(@"detail.batt_auto_on"), [self.engine.hardware powerStatusDescription]];
        self.batteryHintBtn.attributedTitle = [[NSAttributedString alloc] initWithString:txt attributes:@{
            NSFontAttributeName: [NSFont systemFontOfSize:11 weight:NSFontWeightRegular],
            NSForegroundColorAttributeName: [FLTheme accentGreenColor]
        }];
        self.batteryHintBtn.enabled = NO;
        self.batteryHintBtn.toolTip = nil;
    } else {
        NSString *txt = FLLoc(@"detail.batt_auto_off");
        self.batteryHintBtn.attributedTitle = [[NSAttributedString alloc] initWithString:txt attributes:@{
            NSFontAttributeName: [NSFont systemFontOfSize:11 weight:NSFontWeightMedium],
            NSForegroundColorAttributeName: [FLTheme accentBlueColor],
            NSUnderlineStyleAttributeName: @(NSUnderlineStyleSingle)
        }];
        self.batteryHintBtn.enabled = YES;
        self.batteryHintBtn.toolTip = FLLoc(@"detail.batt_auto_tip");
    }

    // Bottom bar
    self.metalHudSwitch.enabled = isMetal;
    self.metalHudSwitch.state = (isMetal && g.metalHud) ? NSControlStateValueOn : NSControlStateValueOff;
    self.metalHudLabel.stringValue = isMetal ? FLLoc(@"detail.hud_metal") : FLLoc(@"detail.hud_opengl");
    self.metalHudLabel.textColor = isMetal ? [FLTheme textPrimaryColor] : [FLTheme textMutedColor];
    self.metalHudRestartPill.hidden = !isMetal;
    [self refreshHotkeyChipAppearance];
}

#pragma mark - Actions

- (void)openPrivacySettingsClicked:(id)sender {
    (void)sender;
    [self.engine.launcher openAppManagementSettings];
}

- (void)backClicked:(id)sender {
    (void)sender;
    if (self.onBack) self.onBack();
}

- (void)showInstallerErrorAlert:(NSString *)output {
    NSAlert *err = [[NSAlert alloc] init];
    if ([self.engine.store.wrapperService isPermissionErrorOutput:output]) {
        err.messageText = FLLoc(@"alert.perm_title");
        err.informativeText = FLLoc(@"alert.perm_msg");
        [err addButtonWithTitle:FLLoc(@"alert.open_privacy")];
        [err addButtonWithTitle:FLLoc(@"menu.close")];
        if ([err runModal] == NSAlertFirstButtonReturn) {
            [self.engine.launcher openAppManagementSettings];
        }
    } else if ([output localizedCaseInsensitiveContainsString:@"not a Mach-O binary"]) {
        err.messageText = @"El ejecutable del juego no es un binario Mach-O válido";
        err.informativeText = [NSString stringWithFormat:
            @"%@\n\n"
            @"Qué pasó: El ejecutable dentro del .app está dañado, incompleto o quedó con un wrapper viejo tras una actualización de Steam (suele acompañarse de «OS error 259» al abrir el juego).\n\n"
            @"Pasos sugeridos:\n"
            @"1. Desactiva el limitador en esta ficha.\n"
            @"2. En Steam: clic derecho en el juego → Propiedades → Archivos instalados → Verificar integridad de los archivos del juego.\n"
            @"3. Abre el juego sin el limitador para confirmar que inicia bien y recién después vuelve a activarlo.\n\n"
            @"Guía completa: tutorial/02-guias-detalladas/06-solucion-de-problemas.md",
            output.length ? output : @"refuse: binary is not a Mach-O binary"];
        [err runModal];
    } else {
        err.messageText = FLLoc(@"alert.enable_err");
        err.informativeText = output.length ? output : @"Error desconocido al instalar el wrapper.";
        [err runModal];
    }
}

- (void)installWrapperWithCompletion:(nullable void (^)(BOOL ok))completion {
    FLGameEntry *g = self.game;
    [self.engine.store syncPerGameConfig:g alsoWriteLive:YES];
    NSInteger fps = [g effectiveFps];

    [self.engine.store.wrapperService installForAppPath:g.appPath
                                             initialFps:fps
                                            allowResign:NO
                                             completion:^(int rc, NSString *out) {
        if (rc == 3) {
            NSAlert *alert = [[NSAlert alloc] init];
            alert.messageText = FLLoc(@"alert.hardened_t");
            alert.informativeText = FLLoc(@"alert.hardened_m");
            [alert addButtonWithTitle:FLLoc(@"alert.resign_btn")];
            [alert addButtonWithTitle:FLLoc(@"common.cancel")];
            if ([alert runModal] == NSAlertFirstButtonReturn) {
                [self.engine.store.wrapperService installForAppPath:g.appPath
                                                         initialFps:fps
                                                        allowResign:YES
                                                         completion:^(int rc2, NSString *out2) {
                    if (rc2 != 0) {
                        [self showInstallerErrorAlert:out2];
                        [self.engine.store inspectAppBundleAsync:g.appPath existing:g completion:^(FLGameEntry *e) {
                            (void)e;
                            [self refreshUI];
                            if (completion) completion(NO);
                        }];
                        return;
                    }
                    g.enabled = YES;
                    g.wrapperPresent = YES;
                    g.outdated = NO;
                    [self.engine.store save];
                    [self refreshUI];
                    if (completion) completion(YES);
                }];
            } else {
                [self refreshUI];
                if (completion) completion(NO);
            }
            return;
        }

        if (rc != 0) {
            [self showInstallerErrorAlert:out];
            [self.engine.store inspectAppBundleAsync:g.appPath existing:g completion:^(FLGameEntry *e) {
                (void)e;
                [self refreshUI];
                if (completion) completion(NO);
            }];
            return;
        }

        g.enabled = YES;
        g.wrapperPresent = YES;
        g.outdated = NO;
        [self.engine.store save];
        [self refreshUI];
        if (completion) completion(YES);
    }];
}

- (void)startPlayStabilizeTimerIfNeeded {
    if (self.playStabilizeTimer && self.playStabilizeTimer.valid) return;
    __weak typeof(self) weakSelf = self;
    self.playStabilizeTimer = [NSTimer scheduledTimerWithTimeInterval:0.25 repeats:YES block:^(NSTimer * _Nonnull timer) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) {
            [timer invalidate];
            return;
        }
        NSString *path = strongSelf.game.appPath;
        NSTimeInterval until = path.length ? [fl_playStabilizeUntilByPath()[path] doubleValue] : 0;
        if (until <= CFAbsoluteTimeGetCurrent()) {
            if (path.length) [fl_playStabilizeUntilByPath() removeObjectForKey:path];
            [timer invalidate];
            strongSelf.playStabilizeTimer = nil;
        }
        [strongSelf refreshUI];
    }];
}

- (void)enableSwitchChanged:(FLToggleSwitch *)sender {
    BOOL shouldEnable = (sender.state == NSControlStateValueOn);
    [self triggerCooldownForKey:@"enable"];
    FLGameEntry *g = self.game;
    NSString *path = g.appPath;
    if (path.length) {
        [fl_playPreparingPaths() addObject:path];
        [fl_playStabilizeUntilByPath() removeObjectForKey:path];
        [self refreshUI];
    }
    if (shouldEnable) {
        [self installWrapperWithCompletion:^(BOOL ok) {
            if (path.length) {
                [fl_playPreparingPaths() removeObject:path];
                if (ok) {
                    fl_playStabilizeUntilByPath()[path] = @(CFAbsoluteTimeGetCurrent() + 2.0);
                    [self startPlayStabilizeTimerIfNeeded];
                } else {
                    [fl_playStabilizeUntilByPath() removeObjectForKey:path];
                }
            }
            if (!ok) {
                sender.state = g.enabled ? NSControlStateValueOn : NSControlStateValueOff;
            }
            [self refreshUI];
        }];
    } else {
        [self.engine.store.wrapperService uninstallForAppPath:g.appPath completion:^(int rc, NSString *out) {
            if (rc != 0 && [self.engine.store.wrapperService isPermissionErrorOutput:out]) {
                [self showInstallerErrorAlert:out];
                [self.engine.store inspectAppBundleAsync:g.appPath existing:g completion:^(FLGameEntry *e) {
                    (void)e;
                    if (path.length) {
                        [fl_playPreparingPaths() removeObject:path];
                        fl_playStabilizeUntilByPath()[path] = @(CFAbsoluteTimeGetCurrent() + 2.0);
                        [self startPlayStabilizeTimerIfNeeded];
                    }
                    [self refreshUI];
                }];
                return;
            }
            g.enabled = NO;
            g.wrapperPresent = NO;
            g.outdated = NO;
            [self.engine.store save];
            if (path.length) {
                [fl_playPreparingPaths() removeObject:path];
                fl_playStabilizeUntilByPath()[path] = @(CFAbsoluteTimeGetCurrent() + 2.0);
                [self startPlayStabilizeTimerIfNeeded];
            }
            [self refreshUI];
        }];
    }
}

- (void)reactivateClicked:(id)sender {
    (void)sender;
    [self triggerCooldownForKey:@"enable"];
    [self installWrapperWithCompletion:nil];
}

- (void)presetSelected:(NSInteger)tag {
    [self.view.window makeFirstResponder:nil];
    self.lastPresetFps = tag;
    self.customFpsField.stringValue = @"";
    [self.engine applyManualFps:tag forGame:self.game];
    self.customStepper.integerValue = (tag > 0) ? tag : 60;
    [self updateFluidityBadgeForString:@""];
    [self refreshCustomFieldAppearance];
    [self triggerCooldownForKey:@"fps"];
}

- (void)applyCustomFpsValue:(NSInteger)val {
    if (val <= 0 || val > 1000) return;
    NSString *norm = [NSString stringWithFormat:@"%ld", (long)val];
    BOOL changed = !(self.game.fpsPreset == -1 && [self.game.customFps isEqualToString:norm]);
    if (!changed) {
        [self refreshCustomFieldAppearance];
        return;
    }
    [self.engine applyCustomFps:val forGame:self.game];
    self.customFpsField.stringValue = norm;
    self.customStepper.integerValue = val;
    self.fpsPresets.selectedTag = -1;
    [self updateFluidityBadgeForString:norm];
    [self triggerCooldownForKey:@"custom"];
}

- (void)applyCustomFpsFromField {
    if (self.leavingView || self.customInCooldown) return;
    NSString *raw = [self.customFpsField.stringValue stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSInteger val = raw.length > 0 ? [raw integerValue] : 0;

    if (raw.length == 0 || val <= 0 || val > 1000) {
        self.customFpsField.stringValue = @"";
        if (self.game.fpsPreset == -1) {
            NSInteger restore = (self.lastPresetFps >= 0) ? self.lastPresetFps : 60;
            [self.engine applyManualFps:restore forGame:self.game];
            self.fpsPresets.selectedTag = restore;
            self.customStepper.integerValue = (restore > 0) ? restore : 60;
            [self updateFluidityBadgeForString:@""];
            [self refreshCustomFieldAppearance];
            [self triggerCooldownForKey:@"custom"];
        } else {
            self.fpsPresets.selectedTag = self.game.fpsPreset;
            self.customStepper.integerValue = (self.game.effectiveFps > 0) ? self.game.effectiveFps : 60;
            [self updateFluidityBadgeForString:@""];
            [self refreshCustomFieldAppearance];
        }
        return;
    }
    [self applyCustomFpsValue:val];
}

- (void)customFpsCommitted:(id)sender {
    (void)sender;
    [self applyCustomFpsFromField];
    [self.view.window makeFirstResponder:nil];
}

- (void)customStepperChanged:(NSStepper *)sender {
    if (self.customInCooldown) {
        sender.integerValue = (self.game.effectiveFps > 0) ? self.game.effectiveFps : 60;
        return;
    }
    [self.view.window makeFirstResponder:nil];
    [self applyCustomFpsValue:sender.integerValue];
}

- (void)controlTextDidChange:(NSNotification *)obj {
    if (obj.object == self.customFpsField) {
        [self updateFluidityBadgeForString:self.customFpsField.stringValue];
    }
}

- (void)controlTextDidEndEditing:(NSNotification *)obj {
    if (obj.object == self.customFpsField) {
        [self applyCustomFpsFromField];
    }
}

- (void)bgSwitchChanged:(FLToggleSwitch *)sender {
    [self.engine setBackgroundEnabled:(sender.state == NSControlStateValueOn)
                                  fps:self.game.bgFps
                              forGame:self.game];
    [self refreshUI];
    [self triggerCooldownForKey:@"bg"];
}

- (void)bgFpsSegmentChanged:(FLCooldownSegmentedControl *)sender {
    NSArray<NSNumber *> *opts = @[@10, @5, @1];
    NSInteger idx = sender.selectedSegment;
    if (idx < 0 || idx >= (NSInteger)opts.count) return;
    [self.engine setBackgroundEnabled:self.game.bgLimitEnabled
                                  fps:opts[(NSUInteger)idx].integerValue
                              forGame:self.game];
    [self triggerCooldownForKey:@"bgfps"];
}

- (void)batterySwitchChanged:(FLToggleSwitch *)sender {
    NSInteger cap = (sender.state == NSControlStateValueOn) ? self.lastNonZeroBatteryFps : 0;
    [self.engine setBatteryFps:cap forGame:self.game];
    [self refreshUI];
    [self triggerCooldownForKey:@"battery"];
}

- (void)batteryFpsSegmentChanged:(FLCooldownSegmentedControl *)sender {
    NSArray<NSNumber *> *opts = @[@0, @30, @20, @15];
    NSInteger idx = sender.selectedSegment;
    if (idx < 0 || idx >= (NSInteger)opts.count) return;
    NSInteger val = opts[(NSUInteger)idx].integerValue;
    if (val > 0) self.lastNonZeroBatteryFps = val;
    [self.engine setBatteryFps:val forGame:self.game];
    [self refreshUI];
    [self triggerCooldownForKey:@"battery"];
}

- (void)batteryHintClicked:(id)sender {
    (void)sender;
    if (!self.engine.store.settings.autoPowerProfileEnabled && self.onOpenEnergySection) {
        self.onOpenEnergySection();
    }
}

- (void)hudSwitchChanged:(FLToggleSwitch *)sender {
    [self.engine setMetalHud:(sender.state == NSControlStateValueOn) forGame:self.game];
    [self refreshUI];
    [self triggerCooldownForKey:@"hud"];
}

- (void)launchGameNow:(FLGameEntry *)g {
    [self.engine prepareForLaunchOfGame:g];
    [self.engine.launcher launchGameAtPath:g.appPath steamAppId:g.steamAppId];
    if (self.onRequestHideWindowForLaunch) {
        self.onRequestHideWindowForLaunch();
    }
}

- (void)playClicked:(id)sender {
    (void)sender;
    FLGameEntry *g = self.game;
    if (!g || g.missingOnDisk) return;

    if ([self.engine isGameCurrentlyLive:g] && self.engine.liveStatus.pid > 0) {
        if ([self.engine.launcher focusProcessWithPID:self.engine.liveStatus.pid]) {
            return;
        }
    }

    [self.engine.store inspectAppBundleAsync:g.appPath existing:g completion:^(FLGameEntry *entry) {
        if (entry.missingOnDisk) {
            [self refreshUI];
            return;
        }
        if (entry.enabled && !entry.wrapperPresent) {
            NSAlert *alert = [[NSAlert alloc] init];
            alert.messageText = FLLoc(@"alert.outdated_t");
            alert.informativeText = FLLoc(@"alert.outdated_m");
            [alert addButtonWithTitle:FLLoc(@"alert.reactivate_play")];
            [alert addButtonWithTitle:FLLoc(@"alert.play_no_limit")];
            [alert addButtonWithTitle:FLLoc(@"common.cancel")];
            NSModalResponse resp = [alert runModal];
            if (resp == NSAlertThirdButtonReturn) {
                [self refreshUI];
                return;
            } else if (resp == NSAlertFirstButtonReturn) {
                [self installWrapperWithCompletion:^(BOOL ok) {
                    if (ok) [self launchGameNow:entry];
                }];
                return;
            }
        }
        [self launchGameNow:entry];
    }];
}

- (void)relocateClicked:(id)sender {
    (void)sender;
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.canChooseFiles = YES;
    panel.canChooseDirectories = YES;
    panel.allowsMultipleSelection = NO;
    panel.message = [NSString stringWithFormat:FLLoc(@"detail.relocate_msg"), self.game.name];
    if ([panel runModal] == NSModalResponseOK && panel.URL) {
        NSArray<NSString *> *apps = [self.engine.store findAppBundlesInPath:panel.URL.path];
        if (apps.count > 0) {
            [self.engine.store.iconCache invalidatePath:self.game.appPath];
            self.game.appPath = apps[0];
            [self.engine.store inspectAppBundleAsync:self.game.appPath existing:self.game completion:^(FLGameEntry *entry) {
                (void)entry;
                [self.engine.store save];
                [self refreshUI];
            }];
        }
    }
}

- (void)removeGameClicked:(id)sender {
    (void)sender;
    BOOL hadWrapper = (self.game.wrapperPresent && !self.game.missingOnDisk);
    NSString *path = [self.game.appPath copy];
    [self.engine.store.games removeObject:self.game];
    [self.engine.store save];
    if (hadWrapper) {
        [self.engine.store.wrapperService uninstallForAppPath:path completion:nil];
    }
    if (self.onGameRemoved) self.onGameRemoved();
}

#pragma mark - Native NSPopover: Per-Game Hotkey Pair (A <-> B)

- (void)closePopoverIfNeeded {
    if (self.activePopover && self.activePopover.shown) {
        [self.activePopover close];
    }
    self.activePopover = nil;
}

- (NSPopUpButton *)makeHotkeyFpsPopup {
    NSPopUpButton *p = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
    p.translatesAutoresizingMaskIntoConstraints = NO;
    [p addItemsWithTitles:@[@"60 FPS", @"30 FPS", @"20 FPS", @"15 FPS", @"Off"]];
    NSArray<NSNumber *> *tags = @[@60, @30, @20, @15, @0];
    for (NSUInteger i = 0; i < tags.count; i++) {
        [p itemAtIndex:(NSInteger)i].tag = tags[i].integerValue;
    }
    p.target = self;
    p.action = @selector(popoverHotkeyPairChanged:);
    return p;
}

- (void)hotkeyChipClicked:(id)sender {
    (void)sender;
    if (self.activePopover && self.activePopover.shown) {
        [self closePopoverIfNeeded];
        return;
    }

    NSViewController *vc = [[NSViewController alloc] init];
    NSView *box = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 324, 176)];
    vc.view = box;

    FLAppSettings *s = self.engine.store.settings;
    NSString *combo = fl_hotkey_display_string(s.hotkeyKeyCode, s.hotkeyModifiers);
    NSTextField *head = [NSTextField labelWithString:[NSString stringWithFormat:FLLoc(@"detail.hk_pop_head"), combo]];
    head.translatesAutoresizingMaskIntoConstraints = NO;
    head.font = [NSFont systemFontOfSize:13.5 weight:NSFontWeightSemibold];
    head.textColor = [FLTheme textPrimaryColor];
    [box addSubview:head];

    NSString *warning = self.engine.hotkeys.registrationWarning;
    NSString *statusText = !s.globalHotkeyEnabled
        ? FLLoc(@"detail.hk_pop_off")
        : (warning.length > 0
           ? warning
           : FLLoc(@"detail.hk_pop_ok"));
    NSTextField *statusLbl = [NSTextField labelWithString:statusText];
    statusLbl.translatesAutoresizingMaskIntoConstraints = NO;
    statusLbl.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightRegular];
    statusLbl.textColor = (!s.globalHotkeyEnabled) ? [FLTheme textSecondaryColor]
        : (warning.length > 0 ? [FLTheme accentAmberColor] : [FLTheme accentGreenColor]);
    [box addSubview:statusLbl];

    NSTextField *pairToggleLbl = [NSTextField labelWithString:FLLoc(@"detail.hk_pop_toggle")];
    pairToggleLbl.translatesAutoresizingMaskIntoConstraints = NO;
    pairToggleLbl.font = [NSFont systemFontOfSize:12.5 weight:NSFontWeightMedium];
    pairToggleLbl.textColor = [FLTheme textPrimaryColor];
    [box addSubview:pairToggleLbl];

    self.popoverCustomPairSwitch = [[FLToggleSwitch alloc] init];
    self.popoverCustomPairSwitch.translatesAutoresizingMaskIntoConstraints = NO;
    self.popoverCustomPairSwitch.state = self.game.useCustomHotkeyPair ? NSControlStateValueOn : NSControlStateValueOff;
    self.popoverCustomPairSwitch.inCooldown = self.hotkeyInCooldown;
    self.popoverCustomPairSwitch.target = self;
    self.popoverCustomPairSwitch.action = @selector(popoverCustomPairChanged:);
    [box addSubview:self.popoverCustomPairSwitch];

    self.popoverPairRow = [[NSView alloc] init];
    self.popoverPairRow.translatesAutoresizingMaskIntoConstraints = NO;
    [box addSubview:self.popoverPairRow];

    self.popoverFpsAPopup = [self makeHotkeyFpsPopup];
    [self.popoverFpsAPopup selectItemWithTag:self.game.hotkeyFpsA];
    [self.popoverPairRow addSubview:self.popoverFpsAPopup];

    NSTextField *arrow = [NSTextField labelWithString:@"⇄"];
    arrow.translatesAutoresizingMaskIntoConstraints = NO;
    arrow.font = [NSFont systemFontOfSize:13 weight:NSFontWeightSemibold];
    arrow.textColor = [FLTheme textSecondaryColor];
    [self.popoverPairRow addSubview:arrow];

    self.popoverFpsBPopup = [self makeHotkeyFpsPopup];
    [self.popoverFpsBPopup selectItemWithTag:self.game.hotkeyFpsB];
    [self.popoverPairRow addSubview:self.popoverFpsBPopup];

    self.popoverPairRow.alphaValue = self.game.useCustomHotkeyPair ? 1.0 : 0.45;
    self.popoverFpsAPopup.enabled = self.game.useCustomHotkeyPair;
    self.popoverFpsBPopup.enabled = self.game.useCustomHotkeyPair;

    FLActionButton *openHotkeysBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"detail.hk_pop_open")];
    openHotkeysBtn.translatesAutoresizingMaskIntoConstraints = NO;
    openHotkeysBtn.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightMedium];
    [openHotkeysBtn applyStyle];
    openHotkeysBtn.target = self;
    openHotkeysBtn.action = @selector(popoverOpenHotkeysClicked:);
    [box addSubview:openHotkeysBtn];

    [NSLayoutConstraint activateConstraints:@[
        [head.topAnchor constraintEqualToAnchor:box.topAnchor constant:14],
        [head.leadingAnchor constraintEqualToAnchor:box.leadingAnchor constant:16],

        [statusLbl.topAnchor constraintEqualToAnchor:head.bottomAnchor constant:4],
        [statusLbl.leadingAnchor constraintEqualToAnchor:box.leadingAnchor constant:16],

        [pairToggleLbl.topAnchor constraintEqualToAnchor:statusLbl.bottomAnchor constant:14],
        [pairToggleLbl.leadingAnchor constraintEqualToAnchor:box.leadingAnchor constant:16],
        [self.popoverCustomPairSwitch.centerYAnchor constraintEqualToAnchor:pairToggleLbl.centerYAnchor],
        [self.popoverCustomPairSwitch.trailingAnchor constraintEqualToAnchor:box.trailingAnchor constant:-16],

        [self.popoverPairRow.topAnchor constraintEqualToAnchor:pairToggleLbl.bottomAnchor constant:10],
        [self.popoverPairRow.leadingAnchor constraintEqualToAnchor:box.leadingAnchor constant:16],
        [self.popoverPairRow.trailingAnchor constraintEqualToAnchor:box.trailingAnchor constant:-16],
        [self.popoverPairRow.heightAnchor constraintEqualToConstant:28],

        [self.popoverFpsAPopup.centerYAnchor constraintEqualToAnchor:self.popoverPairRow.centerYAnchor],
        [self.popoverFpsAPopup.leadingAnchor constraintEqualToAnchor:self.popoverPairRow.leadingAnchor],
        [arrow.centerYAnchor constraintEqualToAnchor:self.popoverPairRow.centerYAnchor],
        [arrow.leadingAnchor constraintEqualToAnchor:self.popoverFpsAPopup.trailingAnchor constant:10],
        [self.popoverFpsBPopup.centerYAnchor constraintEqualToAnchor:self.popoverPairRow.centerYAnchor],
        [self.popoverFpsBPopup.leadingAnchor constraintEqualToAnchor:arrow.trailingAnchor constant:10],

        [openHotkeysBtn.topAnchor constraintEqualToAnchor:self.popoverPairRow.bottomAnchor constant:12],
        [openHotkeysBtn.trailingAnchor constraintEqualToAnchor:box.trailingAnchor constant:-16],
        [openHotkeysBtn.widthAnchor constraintEqualToConstant:142],
        [openHotkeysBtn.heightAnchor constraintEqualToConstant:26]
    ]];

    NSPopover *pop = [[NSPopover alloc] init];
    pop.contentViewController = vc;
    pop.behavior = NSPopoverBehaviorTransient;
    pop.appearance = [FLTheme preferredAppearance];
    pop.delegate = self;
    self.activePopover = pop;
    [pop showRelativeToRect:self.hotkeyChipBtn.bounds ofView:self.hotkeyChipBtn preferredEdge:NSRectEdgeMaxY];
}

- (void)popoverCustomPairChanged:(FLToggleSwitch *)sender {
    self.game.useCustomHotkeyPair = (sender.state == NSControlStateValueOn);
    [self.engine.store save];
    self.popoverPairRow.alphaValue = self.game.useCustomHotkeyPair ? 1.0 : 0.45;
    self.popoverFpsAPopup.enabled = self.game.useCustomHotkeyPair;
    self.popoverFpsBPopup.enabled = self.game.useCustomHotkeyPair;
    [self refreshHotkeyChipAppearance];
    [self triggerCooldownForKey:@"hotkey"];
}

- (void)popoverHotkeyPairChanged:(id)sender {
    (void)sender;
    if (self.hotkeyInCooldown) return;
    self.game.hotkeyFpsA = self.popoverFpsAPopup.selectedItem.tag;
    self.game.hotkeyFpsB = self.popoverFpsBPopup.selectedItem.tag;
    [self.engine.store save];
    [self refreshHotkeyChipAppearance];
    [self triggerCooldownForKey:@"hotkey"];
}

- (void)popoverOpenHotkeysClicked:(id)sender {
    (void)sender;
    [self closePopoverIfNeeded];
    if (self.onOpenHotkeysSection) self.onOpenHotkeysSection();
}

#pragma mark - Native NSPopover: Diagnostics

- (void)diagnosticsClicked:(id)sender {
    (void)sender;
    if (self.activePopover && self.activePopover.shown) {
        [self closePopoverIfNeeded];
        return;
    }

    FLLiveStatus *st = self.engine.liveStatus;
    BOOL isLive = [self.engine isGameCurrentlyLive:self.game];
    NSString *hash = fl_config_hash(self.game.appPath);

    NSMutableString *info = [NSMutableString string];
    [info appendFormat:@"Bundle: %@\n", self.game.appPath];
    [info appendFormat:@"API / Arch: %@ · %@\n", self.game.api, self.game.arch];
    [info appendFormat:@"Steam AppID: %@\n", self.game.steamAppId.length ? self.game.steamAppId : @"N/A (independiente)"];
    [info appendFormat:@"Firma / Wrapper: %@ · %@\n", self.game.signStatus, self.game.wrapperPresent ? @"Instalado" : @"No instalado"];
    [info appendFormat:@"Perfil .conf: %@.conf\n", hash];
    if (isLive) {
        [info appendFormat:@"En vivo: PID %d · %@ · %.1f FPS (objetivo %d, bg %d)",
         st.pid, st.backend ?: @"?", st.measuredFps, st.targetFps, st.bgFps];
    } else {
        [info appendString:FLLoc(@"detail.diag_stopped")];
    }

    NSString *helpText = nil;
    if (self.game.enabled && !self.game.wrapperPresent) {
        helpText = @"Ayuda: Steam actualizó el juego y pisó el wrapper. Pulsa «Reactivar» en la ficha (si falla con «not a Mach-O binary» u «OS error 259», verifica la integridad de archivos en Steam).\nGuía: tutorial/02-guias-detalladas/06-solucion-de-problemas.md";
    } else if ([self.game.signStatus isEqualToString:@"__RESTRICT"]) {
        helpText = @"Ayuda: El binario tiene protección __RESTRICT y macOS impide inyectar librerías. No es compatible con el limitador.\nGuía: tutorial/02-guias-detalladas/06-solucion-de-problemas.md";
    } else if ([self.game.signStatus localizedCaseInsensitiveContainsString:@"Hardened"]) {
        helpText = @"Ayuda: Usa Hardened Runtime; al activar se pedirá re-firma local ad-hoc (no usar en juegos con anti-cheat).\nGuía: tutorial/02-guias-detalladas/06-solucion-de-problemas.md";
    } else if (!self.game.wrapperPresent) {
        helpText = @"Ayuda: Wrapper no instalado. Si al activar ves «not a Mach-O binary» u «OS error 259», verifica la integridad del juego en Steam antes de reactivar.\nGuía: tutorial/02-guias-detalladas/06-solucion-de-problemas.md";
    } else {
        helpText = @"Guía de solución de problemas: tutorial/02-guias-detalladas/06-solucion-de-problemas.md";
    }

    NSViewController *vc = [[NSViewController alloc] init];
    NSView *box = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 410, 270)];
    vc.view = box;

    NSTextField *title = [NSTextField labelWithString:FLLoc(@"detail.diag_title")];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    title.font = [NSFont systemFontOfSize:13.5 weight:NSFontWeightSemibold];
    title.textColor = [FLTheme textPrimaryColor];
    [box addSubview:title];

    NSTextField *body = [NSTextField wrappingLabelWithString:info];
    body.translatesAutoresizingMaskIntoConstraints = NO;
    body.selectable = YES;
    body.font = [NSFont monospacedSystemFontOfSize:11 weight:NSFontWeightRegular];
    body.textColor = [FLTheme textSecondaryColor];
    [box addSubview:body];

    NSTextField *helpLabel = [NSTextField wrappingLabelWithString:helpText];
    helpLabel.translatesAutoresizingMaskIntoConstraints = NO;
    helpLabel.selectable = YES;
    helpLabel.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightRegular];
    helpLabel.textColor = [FLTheme textSecondaryColor];
    [box addSubview:helpLabel];

    FLActionButton *openLogBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"detail.diag_open_log")];
    openLogBtn.translatesAutoresizingMaskIntoConstraints = NO;
    openLogBtn.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    [openLogBtn applyStyle];
    openLogBtn.target = self;
    openLogBtn.action = @selector(openLogFileClicked:);
    [box addSubview:openLogBtn];

    [NSLayoutConstraint activateConstraints:@[
        [title.topAnchor constraintEqualToAnchor:box.topAnchor constant:14],
        [title.leadingAnchor constraintEqualToAnchor:box.leadingAnchor constant:16],

        [body.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:8],
        [body.leadingAnchor constraintEqualToAnchor:box.leadingAnchor constant:16],
        [body.trailingAnchor constraintEqualToAnchor:box.trailingAnchor constant:-16],

        [helpLabel.topAnchor constraintEqualToAnchor:body.bottomAnchor constant:10],
        [helpLabel.leadingAnchor constraintEqualToAnchor:box.leadingAnchor constant:16],
        [helpLabel.trailingAnchor constraintEqualToAnchor:box.trailingAnchor constant:-16],

        [openLogBtn.topAnchor constraintEqualToAnchor:helpLabel.bottomAnchor constant:12],
        [openLogBtn.trailingAnchor constraintEqualToAnchor:box.trailingAnchor constant:-16],
        [openLogBtn.bottomAnchor constraintEqualToAnchor:box.bottomAnchor constant:-14],
        [openLogBtn.widthAnchor constraintEqualToConstant:176],
        [openLogBtn.heightAnchor constraintEqualToConstant:28]
    ]];

    NSPopover *pop = [[NSPopover alloc] init];
    pop.contentViewController = vc;
    pop.behavior = NSPopoverBehaviorTransient;
    pop.appearance = [FLTheme preferredAppearance];
    pop.delegate = self;
    self.activePopover = pop;
    [pop showRelativeToRect:self.diagBtn.bounds ofView:self.diagBtn preferredEdge:NSRectEdgeMaxY];
}

- (void)openLogFileClicked:(id)sender {
    (void)sender;
    [self closePopoverIfNeeded];
    NSString *logPath = [self.engine.store logFilePath];
    if ([[NSFileManager defaultManager] fileExistsAtPath:logPath]) {
        [self.engine.launcher openFileInDefaultApp:logPath];
    } else {
        NSAlert *a = [[NSAlert alloc] init];
        a.messageText = FLLoc(@"detail.diag_no_log_t");
        a.informativeText = FLLoc(@"detail.diag_no_log_m");
        [a runModal];
    }
}

@end
