#import "FLSidebarView.h"
#import "FLTheme.h"
#import "FLLocalizer.h"
#import <QuartzCore/QuartzCore.h>
#include <math.h>

@interface FLSidebarRowView : NSView
@property (nonatomic, weak) id<FLSidebarModule> moduleRef;
@property (nonatomic, copy) NSString *moduleId;
@property (nonatomic, assign) BOOL selected;
@property (nonatomic, assign) BOOL activeIndicator;
@property (nonatomic, copy) void (^onClick)(NSString *moduleId);
@property (nonatomic, strong) NSView *dotView;
@property (nonatomic, strong) NSImageView *iconView;
@property (nonatomic, strong) NSTextField *titleLabel;
@end

@implementation FLSidebarRowView

- (instancetype)initWithModule:(id<FLSidebarModule>)mod {
    self = [super initWithFrame:NSZeroRect];
    if (self) {
        _moduleRef = mod;
        _moduleId = [mod.moduleId copy];
        self.wantsLayer = YES;
        self.layer.cornerRadius = 9.0;

        _dotView = [[NSView alloc] init];
        _dotView.translatesAutoresizingMaskIntoConstraints = NO;
        _dotView.wantsLayer = YES;
        _dotView.layer.cornerRadius = 3.0;
        _dotView.layer.backgroundColor = [FLTheme accentGreenColor].CGColor;
        _dotView.hidden = YES;
        [self addSubview:_dotView];

        _iconView = [[NSImageView alloc] init];
        _iconView.translatesAutoresizingMaskIntoConstraints = NO;
        _iconView.image = [NSImage imageWithSystemSymbolName:mod.sidebarSymbolName
                                    accessibilityDescription:mod.sidebarTitle];
        _iconView.symbolConfiguration = [NSImageSymbolConfiguration configurationWithPointSize:14
                                                                                        weight:NSFontWeightMedium];
        _iconView.contentTintColor = [FLTheme textSecondaryColor];
        [self addSubview:_iconView];

        _titleLabel = [NSTextField labelWithString:mod.sidebarTitle];
        _titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
        _titleLabel.font = [NSFont systemFontOfSize:13.5 weight:NSFontWeightMedium];
        _titleLabel.textColor = [FLTheme textSecondaryColor];
        _titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        [self addSubview:_titleLabel];

        [NSLayoutConstraint activateConstraints:@[
            [self.heightAnchor constraintEqualToConstant:36],
            [_dotView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:8],
            [_dotView.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            [_dotView.widthAnchor constraintEqualToConstant:6],
            [_dotView.heightAnchor constraintEqualToConstant:6],

            [_iconView.leadingAnchor constraintEqualToAnchor:_dotView.trailingAnchor constant:8],
            [_iconView.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            [_iconView.widthAnchor constraintEqualToConstant:18],
            [_iconView.heightAnchor constraintEqualToConstant:18],

            [_titleLabel.leadingAnchor constraintEqualToAnchor:_iconView.trailingAnchor constant:10],
            [_titleLabel.trailingAnchor constraintLessThanOrEqualToAnchor:self.trailingAnchor constant:-10],
            [_titleLabel.centerYAnchor constraintEqualToAnchor:self.centerYAnchor]
        ]];

        NSClickGestureRecognizer *click = [[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                                    action:@selector(rowClicked:)];
        [self addGestureRecognizer:click];
    }
    return self;
}

- (void)rowClicked:(id)sender {
    (void)sender;
    if (self.onClick) self.onClick(self.moduleId);
}

- (void)setSelected:(BOOL)selected {
    _selected = selected;
    self.layer.backgroundColor = selected ? [FLTheme sidebarSelectedBgColor].CGColor : [NSColor clearColor].CGColor;
    self.titleLabel.textColor = selected ? [FLTheme textPrimaryColor] : [FLTheme textSecondaryColor];
    self.iconView.contentTintColor = selected ? [FLTheme textPrimaryColor] : [FLTheme textSecondaryColor];
}

- (void)applyTheme {
    self.dotView.layer.backgroundColor = [FLTheme accentGreenColor].CGColor;
    [self setSelected:self.selected];
}

- (void)applyLanguage {
    if (self.moduleRef) {
        self.titleLabel.stringValue = self.moduleRef.sidebarTitle;
    }
}

- (void)setActiveIndicator:(BOOL)activeIndicator {
    _activeIndicator = activeIndicator;
    self.dotView.hidden = !activeIndicator;
}

@end

@interface FLSidebarGitHubLinkView : NSView
@property (nonatomic, strong) NSTextField *label;
@property (nonatomic, strong) NSTrackingArea *tracking;
@property (nonatomic, assign) BOOL hovered;
@property (nonatomic, copy) NSString *urlString;
@end

@implementation FLSidebarGitHubLinkView

- (instancetype)initWithURLString:(NSString *)urlString {
    self = [super initWithFrame:NSZeroRect];
    if (self) {
        _urlString = [urlString copy];
        self.toolTip = _urlString;

        _label = [NSTextField labelWithString:@"GitHub ↗"];
        _label.translatesAutoresizingMaskIntoConstraints = NO;
        _label.font = [NSFont systemFontOfSize:11 weight:NSFontWeightMedium];
        _label.textColor = [FLTheme textMutedColor];
        _label.alignment = NSTextAlignmentCenter;
        [self addSubview:_label];

        [NSLayoutConstraint activateConstraints:@[
            [_label.topAnchor constraintEqualToAnchor:self.topAnchor constant:2],
            [_label.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-2],
            [_label.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:8],
            [_label.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-8]
        ]];

        NSClickGestureRecognizer *click = [[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                                    action:@selector(openRepo:)];
        [self addGestureRecognizer:click];
    }
    return self;
}

- (void)updateTrackingAreas {
    [super updateTrackingAreas];
    if (self.tracking) {
        [self removeTrackingArea:self.tracking];
    }
    NSTrackingAreaOptions opts = (NSTrackingMouseEnteredAndExited |
                                  NSTrackingActiveInKeyWindow |
                                  NSTrackingInVisibleRect);
    self.tracking = [[NSTrackingArea alloc] initWithRect:self.bounds
                                                 options:opts
                                                   owner:self
                                                userInfo:nil];
    [self addTrackingArea:self.tracking];
}

- (void)resetCursorRects {
    [super resetCursorRects];
    [self addCursorRect:self.bounds cursor:[NSCursor pointingHandCursor]];
}

- (void)mouseEntered:(NSEvent *)event {
    (void)event;
    self.hovered = YES;
    [self refreshColor];
}

- (void)mouseExited:(NSEvent *)event {
    (void)event;
    self.hovered = NO;
    [self refreshColor];
}

- (void)openRepo:(id)sender {
    (void)sender;
    NSURL *url = [NSURL URLWithString:self.urlString];
    if (url) {
        [[NSWorkspace sharedWorkspace] openURL:url];
    }
}

- (void)refreshColor {
    self.label.textColor = self.hovered ? [FLTheme textPrimaryColor] : [FLTheme textMutedColor];
}

- (void)applyTheme {
    [self refreshColor];
}

@end

@interface FLSidebarView ()
@property (nonatomic, strong) NSView *rightBorder;
@property (nonatomic, strong) NSImageView *appIconView;
@property (nonatomic, strong) NSTextField *brandLabel;
@property (nonatomic, strong) NSStackView *navStack;
@property (nonatomic, strong) NSMutableArray<FLSidebarRowView *> *rows;
@property (nonatomic, strong) NSSegmentedControl *langSegment;
@property (nonatomic, strong) NSView *livePillBox;
@property (nonatomic, strong) NSView *liveDot;
@property (nonatomic, strong) NSTextField *livePillLabel;
@property (nonatomic, strong) FLSidebarGitHubLinkView *githubLinkView;
@property (nonatomic, assign) BOOL liveClickable;
@property (nonatomic, assign) BOOL liveIsActive;
@end

@implementation FLSidebarView

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        self.wantsLayer = YES;
        self.layer.backgroundColor = [FLTheme sidebarBackgroundColor].CGColor;
        _rows = [NSMutableArray array];
        [self buildUI];
    }
    return self;
}

- (NSImage *)resolveRealAppIcon {
    NSImage *appImg = [NSApp applicationIconImage];
    if (appImg && appImg.size.width > 0) return appImg;
    NSImage *resImg = [[NSBundle mainBundle] imageForResource:@"AppIcon"];
    if (resImg) return resImg;
    return [NSImage imageWithSystemSymbolName:@"gauge.with.dots.needle.33percent"
                     accessibilityDescription:@"FrameLimiterV"];
}

- (void)buildUI {
    self.rightBorder = [[NSView alloc] init];
    self.rightBorder.translatesAutoresizingMaskIntoConstraints = NO;
    self.rightBorder.wantsLayer = YES;
    self.rightBorder.layer.backgroundColor = [FLTheme sidebarBorderColor].CGColor;
    [self addSubview:self.rightBorder];

    self.appIconView = [[NSImageView alloc] init];
    self.appIconView.translatesAutoresizingMaskIntoConstraints = NO;
    self.appIconView.image = [self resolveRealAppIcon];
    self.appIconView.imageScaling = NSImageScaleProportionallyUpOrDown;
    self.appIconView.wantsLayer = YES;
    self.appIconView.layer.cornerRadius = 8.0;
    self.appIconView.layer.masksToBounds = YES;
    [self addSubview:self.appIconView];

    self.brandLabel = [NSTextField labelWithString:@"FrameLimiterV"];
    self.brandLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.brandLabel.font = [NSFont systemFontOfSize:16 weight:NSFontWeightSemibold];
    self.brandLabel.textColor = [FLTheme textPrimaryColor];
    [self addSubview:self.brandLabel];

    self.navStack = [[NSStackView alloc] init];
    self.navStack.translatesAutoresizingMaskIntoConstraints = NO;
    self.navStack.orientation = NSUserInterfaceLayoutOrientationVertical;
    self.navStack.alignment = NSLayoutAttributeLeading;
    self.navStack.spacing = 6.0;
    [self addSubview:self.navStack];

    self.livePillBox = [[NSView alloc] init];
    self.livePillBox.translatesAutoresizingMaskIntoConstraints = NO;
    self.livePillBox.wantsLayer = YES;
    self.livePillBox.layer.cornerRadius = 15.0;
    self.livePillBox.layer.backgroundColor = [FLTheme livePillIdleBgColor].CGColor;
    self.livePillBox.layer.borderWidth = 1.0;
    self.livePillBox.layer.borderColor = [FLTheme livePillIdleBorderColor].CGColor;
    [self addSubview:self.livePillBox];

    self.liveDot = [[NSView alloc] init];
    self.liveDot.translatesAutoresizingMaskIntoConstraints = NO;
    self.liveDot.wantsLayer = YES;
    self.liveDot.layer.cornerRadius = 4.0;
    self.liveDot.layer.backgroundColor = [FLTheme textMutedColor].CGColor;
    [self.livePillBox addSubview:self.liveDot];

    self.livePillLabel = [NSTextField labelWithString:FLLoc(@"sidebar.idle")];
    self.livePillLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.livePillLabel.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    self.livePillLabel.textColor = [FLTheme textSecondaryColor];
    self.livePillLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [self.livePillBox addSubview:self.livePillLabel];

    self.langSegment = [NSSegmentedControl segmentedControlWithLabels:@[@"EN", @"ES"]
                                                         trackingMode:NSSegmentSwitchTrackingSelectOne
                                                               target:self
                                                               action:@selector(langSegmentChanged:)];
    self.langSegment.translatesAutoresizingMaskIntoConstraints = NO;
    self.langSegment.segmentDistribution = NSSegmentDistributionFillEqually;
    self.langSegment.controlSize = NSControlSizeSmall;
    self.langSegment.selectedSegment = [FLLocalizer isSpanish] ? 1 : 0;
    self.langSegment.toolTip = FLLoc(@"sidebar.lang_tooltip");
    [self addSubview:self.langSegment];

    self.githubLinkView = [[FLSidebarGitHubLinkView alloc] initWithURLString:@"https://github.com/valekshub/FrameLimiterV"];
    self.githubLinkView.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.githubLinkView];

    NSClickGestureRecognizer *pillClick = [[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                                    action:@selector(pillClicked:)];
    [self.livePillBox addGestureRecognizer:pillClick];

    [NSLayoutConstraint activateConstraints:@[
        [self.rightBorder.topAnchor constraintEqualToAnchor:self.topAnchor],
        [self.rightBorder.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
        [self.rightBorder.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
        [self.rightBorder.widthAnchor constraintEqualToConstant:1],

        // Clears macOS traffic lights cleanly
        [self.appIconView.topAnchor constraintEqualToAnchor:self.topAnchor constant:46],
        [self.appIconView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:16],
        [self.appIconView.widthAnchor constraintEqualToConstant:32],
        [self.appIconView.heightAnchor constraintEqualToConstant:32],

        [self.brandLabel.centerYAnchor constraintEqualToAnchor:self.appIconView.centerYAnchor],
        [self.brandLabel.leadingAnchor constraintEqualToAnchor:self.appIconView.trailingAnchor constant:10],
        [self.brandLabel.trailingAnchor constraintLessThanOrEqualToAnchor:self.trailingAnchor constant:-12],

        [self.navStack.topAnchor constraintEqualToAnchor:self.appIconView.bottomAnchor constant:24],
        [self.navStack.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:12],
        [self.navStack.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-12],

        [self.langSegment.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:12],
        [self.langSegment.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-12],
        [self.langSegment.bottomAnchor constraintEqualToAnchor:self.livePillBox.topAnchor constant:-10],

        [self.livePillBox.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:12],
        [self.livePillBox.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-12],
        [self.livePillBox.bottomAnchor constraintEqualToAnchor:self.githubLinkView.topAnchor constant:-8],
        [self.livePillBox.heightAnchor constraintEqualToConstant:32],

        [self.githubLinkView.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
        [self.githubLinkView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-10],

        [self.liveDot.leadingAnchor constraintEqualToAnchor:self.livePillBox.leadingAnchor constant:12],
        [self.liveDot.centerYAnchor constraintEqualToAnchor:self.livePillBox.centerYAnchor],
        [self.liveDot.widthAnchor constraintEqualToConstant:8],
        [self.liveDot.heightAnchor constraintEqualToConstant:8],

        [self.livePillLabel.leadingAnchor constraintEqualToAnchor:self.liveDot.trailingAnchor constant:8],
        [self.livePillLabel.trailingAnchor constraintLessThanOrEqualToAnchor:self.livePillBox.trailingAnchor constant:-10],
        [self.livePillLabel.centerYAnchor constraintEqualToAnchor:self.livePillBox.centerYAnchor]
    ]];
}

- (void)setModules:(NSArray<id<FLSidebarModule>> *)modules {
    for (NSView *sub in [self.navStack.arrangedSubviews copy]) {
        [self.navStack removeArrangedSubview:sub];
        [sub removeFromSuperview];
    }
    [self.rows removeAllObjects];

    __weak typeof(self) weakSelf = self;
    for (id<FLSidebarModule> mod in modules) {
        FLSidebarRowView *row = [[FLSidebarRowView alloc] initWithModule:mod];
        row.translatesAutoresizingMaskIntoConstraints = NO;
        row.onClick = ^(NSString *moduleId) {
            __strong typeof(weakSelf) s = weakSelf;
            if (s && s.onSelectModule) s.onSelectModule(moduleId);
        };
        [self.navStack addArrangedSubview:row];
        [row.widthAnchor constraintEqualToAnchor:self.navStack.widthAnchor].active = YES;
        [self.rows addObject:row];
    }
}

- (void)setSelectedModuleId:(NSString *)moduleId {
    for (FLSidebarRowView *row in self.rows) {
        row.selected = [row.moduleId isEqualToString:moduleId];
    }
}

- (void)setActiveIndicator:(BOOL)active forModuleId:(NSString *)moduleId {
    for (FLSidebarRowView *row in self.rows) {
        if ([row.moduleId isEqualToString:moduleId]) {
            row.activeIndicator = active;
            break;
        }
    }
}

- (void)pillClicked:(id)sender {
    (void)sender;
    if (self.liveClickable && self.onLivePillClicked) {
        self.onLivePillClicked();
    }
}

- (void)applyLivePillTheme {
    if (self.liveIsActive) {
        self.liveDot.layer.backgroundColor = [FLTheme accentGreenColor].CGColor;
        self.livePillLabel.textColor = [FLTheme textPrimaryColor];
        self.livePillBox.layer.backgroundColor = [FLTheme livePillActiveBgColor].CGColor;
        self.livePillBox.layer.borderColor = [FLTheme livePillActiveBorderColor].CGColor;
    } else {
        self.liveDot.layer.backgroundColor = [FLTheme textMutedColor].CGColor;
        self.livePillLabel.textColor = [FLTheme textSecondaryColor];
        self.livePillBox.layer.backgroundColor = [FLTheme livePillIdleBgColor].CGColor;
        self.livePillBox.layer.borderColor = [FLTheme livePillIdleBorderColor].CGColor;
    }
}

- (void)applyTheme {
    self.layer.backgroundColor = [FLTheme sidebarBackgroundColor].CGColor;
    self.rightBorder.layer.backgroundColor = [FLTheme sidebarBorderColor].CGColor;
    self.brandLabel.textColor = [FLTheme textPrimaryColor];
    for (FLSidebarRowView *row in self.rows) {
        [row applyTheme];
    }
    [self applyLivePillTheme];
    [self.githubLinkView applyTheme];
}

- (void)langSegmentChanged:(NSSegmentedControl *)sender {
    NSString *lang = (sender.selectedSegment == 1) ? @"es" : @"en";
    if (self.onSelectLanguage) {
        self.onSelectLanguage(lang);
    }
}

- (void)applyLanguage {
    self.langSegment.selectedSegment = [FLLocalizer isSpanish] ? 1 : 0;
    self.langSegment.toolTip = FLLoc(@"sidebar.lang_tooltip");
    for (FLSidebarRowView *row in self.rows) {
        [row applyLanguage];
    }
    if (!self.liveIsActive) {
        self.livePillLabel.stringValue = FLLoc(@"sidebar.idle");
    }
}

- (void)updateLiveStatus:(FLLiveStatus *)status activeGame:(nullable FLGameEntry *)game {
    self.liveIsActive = status.active;
    if (status.active) {
        int fps = (int)llround(status.measuredFps);
        NSString *name = game ? game.name : FLLoc(@"sb.active_game_fallback");
        self.livePillLabel.stringValue = [NSString stringWithFormat:@"%@ · %d FPS", name, fps];
        self.liveClickable = (game != nil);
    } else {
        self.livePillLabel.stringValue = FLLoc(@"sidebar.idle");
        self.liveClickable = NO;
    }
    [self applyLivePillTheme];
    [self.githubLinkView applyTheme];
}

@end
