#import "FLThemesViewController.h"
#import "FLControls.h"
#import "FLTheme.h"
#import "FLLocalizer.h"
#import <QuartzCore/QuartzCore.h>

@interface FLThemePreviewCardView : NSView <FLThemeable>
@property (nonatomic, strong) FLThemeDescriptor *descriptor;
@property (nonatomic, assign) BOOL selected;
@property (nonatomic, assign) BOOL removeMode;
@property (nonatomic, copy, nullable) void (^onSelect)(NSString *themeId);
@property (nonatomic, copy, nullable) void (^onDelete)(NSString *themeId);

@property (nonatomic, strong) NSView *cardBox;
@property (nonatomic, strong) NSTextField *nameLabel;
@property (nonatomic, strong) FLPillLabel *activeBadge;
@property (nonatomic, strong) NSTextField *subtitleLabel;
@property (nonatomic, strong) NSButton *deleteBtn;
@end

@implementation FLThemePreviewCardView

- (instancetype)initWithThemeDescriptor:(FLThemeDescriptor *)descriptor {
    self = [super initWithFrame:NSZeroRect];
    if (self) {
        _descriptor = descriptor;
        self.wantsLayer = YES;
        [self buildCardContent];
        [self applyTheme];
    }
    return self;
}

- (NSView *)makePreviewSwatchForDescriptor:(FLThemeDescriptor *)d {
    NSView *frame = [[NSView alloc] init];
    frame.translatesAutoresizingMaskIntoConstraints = NO;
    frame.wantsLayer = YES;
    frame.layer.cornerRadius = 8.0;
    frame.layer.masksToBounds = YES;
    frame.layer.backgroundColor = d.canvasBackgroundColor.CGColor;
    frame.layer.borderWidth = 1.0;
    frame.layer.borderColor = d.cardBorderColor.CGColor;

    NSView *miniSidebar = [[NSView alloc] init];
    miniSidebar.translatesAutoresizingMaskIntoConstraints = NO;
    miniSidebar.wantsLayer = YES;
    miniSidebar.layer.backgroundColor = d.sidebarBackgroundColor.CGColor;
    [frame addSubview:miniSidebar];

    NSView *miniDivider = [[NSView alloc] init];
    miniDivider.translatesAutoresizingMaskIntoConstraints = NO;
    miniDivider.wantsLayer = YES;
    miniDivider.layer.backgroundColor = d.sidebarBorderColor.CGColor;
    [frame addSubview:miniDivider];

    NSArray<NSColor *> *dots = @[fl_hex(0xFF5F56, 1.0), fl_hex(0xFFBD2E, 1.0), fl_hex(0x27C93F, 1.0)];
    NSView *prevDot = nil;
    for (NSColor *c in dots) {
        NSView *dot = [[NSView alloc] init];
        dot.translatesAutoresizingMaskIntoConstraints = NO;
        dot.wantsLayer = YES;
        dot.layer.cornerRadius = 2.5;
        dot.layer.backgroundColor = c.CGColor;
        [miniSidebar addSubview:dot];
        [NSLayoutConstraint activateConstraints:@[
            [dot.topAnchor constraintEqualToAnchor:miniSidebar.topAnchor constant:7],
            [dot.widthAnchor constraintEqualToConstant:5],
            [dot.heightAnchor constraintEqualToConstant:5],
            prevDot
                ? [dot.leadingAnchor constraintEqualToAnchor:prevDot.trailingAnchor constant:3]
                : [dot.leadingAnchor constraintEqualToAnchor:miniSidebar.leadingAnchor constant:7]
        ]];
        prevDot = dot;
    }

    NSView *prevRow = nil;
    for (int i = 0; i < 4; i++) {
        NSView *row = [[NSView alloc] init];
        row.translatesAutoresizingMaskIntoConstraints = NO;
        row.wantsLayer = YES;
        row.layer.cornerRadius = 3.0;
        row.layer.backgroundColor = (i == 0) ? d.sidebarSelectedBgColor.CGColor : [NSColor clearColor].CGColor;
        [miniSidebar addSubview:row];

        NSView *line = [[NSView alloc] init];
        line.translatesAutoresizingMaskIntoConstraints = NO;
        line.wantsLayer = YES;
        line.layer.cornerRadius = 1.5;
        line.layer.backgroundColor = (i == 0 ? d.textPrimaryColor : d.textMutedColor).CGColor;
        [row addSubview:line];

        [NSLayoutConstraint activateConstraints:@[
            prevRow
                ? [row.topAnchor constraintEqualToAnchor:prevRow.bottomAnchor constant:4]
                : [row.topAnchor constraintEqualToAnchor:miniSidebar.topAnchor constant:20],
            [row.leadingAnchor constraintEqualToAnchor:miniSidebar.leadingAnchor constant:5],
            [row.trailingAnchor constraintEqualToAnchor:miniSidebar.trailingAnchor constant:-5],
            [row.heightAnchor constraintEqualToConstant:8],

            [line.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
            [line.leadingAnchor constraintEqualToAnchor:row.leadingAnchor constant:4],
            [line.trailingAnchor constraintEqualToAnchor:row.trailingAnchor constant:-6],
            [line.heightAnchor constraintEqualToConstant:3]
        ]];
        prevRow = row;
    }

    NSView *miniBottomPill = [[NSView alloc] init];
    miniBottomPill.translatesAutoresizingMaskIntoConstraints = NO;
    miniBottomPill.wantsLayer = YES;
    miniBottomPill.layer.cornerRadius = 3.5;
    miniBottomPill.layer.backgroundColor = d.livePillIdleBgColor.CGColor;
    miniBottomPill.layer.borderWidth = 0.5;
    miniBottomPill.layer.borderColor = d.livePillIdleBorderColor.CGColor;
    [miniSidebar addSubview:miniBottomPill];

    NSView *pillA = [[NSView alloc] init];
    pillA.translatesAutoresizingMaskIntoConstraints = NO;
    pillA.wantsLayer = YES;
    pillA.layer.cornerRadius = 3.5;
    pillA.layer.backgroundColor = d.accentBlueColor.CGColor;
    [frame addSubview:pillA];

    NSView *pillB = [[NSView alloc] init];
    pillB.translatesAutoresizingMaskIntoConstraints = NO;
    pillB.wantsLayer = YES;
    pillB.layer.cornerRadius = 3.5;
    pillB.layer.backgroundColor = d.accentGreenColor.CGColor;
    [frame addSubview:pillB];

    NSView *gridArea = [[NSView alloc] init];
    gridArea.translatesAutoresizingMaskIntoConstraints = NO;
    [frame addSubview:gridArea];

    NSMutableArray<NSView *> *miniCards = [NSMutableArray array];
    for (int i = 0; i < 6; i++) {
        NSView *mc = [[NSView alloc] init];
        mc.translatesAutoresizingMaskIntoConstraints = NO;
        mc.wantsLayer = YES;
        mc.layer.cornerRadius = 4.0;
        mc.layer.borderWidth = 0.75;
        if (i == 2) {
            mc.layer.backgroundColor = d.activeCardBgColor.CGColor;
            mc.layer.borderColor = d.accentGreenColor.CGColor;
        } else if (i == 0) {
            mc.layer.backgroundColor = d.infoCardBgColor.CGColor;
            mc.layer.borderColor = d.cardBorderColor.CGColor;
        } else {
            mc.layer.backgroundColor = d.cardBackgroundColor.CGColor;
            mc.layer.borderColor = d.cardBorderColor.CGColor;
        }
        [gridArea addSubview:mc];
        [miniCards addObject:mc];
    }

    [NSLayoutConstraint activateConstraints:@[
        [miniSidebar.topAnchor constraintEqualToAnchor:frame.topAnchor],
        [miniSidebar.leadingAnchor constraintEqualToAnchor:frame.leadingAnchor],
        [miniSidebar.bottomAnchor constraintEqualToAnchor:frame.bottomAnchor],
        [miniSidebar.widthAnchor constraintEqualToAnchor:frame.widthAnchor multiplier:0.27],

        [miniDivider.topAnchor constraintEqualToAnchor:frame.topAnchor],
        [miniDivider.bottomAnchor constraintEqualToAnchor:frame.bottomAnchor],
        [miniDivider.leadingAnchor constraintEqualToAnchor:miniSidebar.trailingAnchor],
        [miniDivider.widthAnchor constraintEqualToConstant:1],

        [miniBottomPill.leadingAnchor constraintEqualToAnchor:miniSidebar.leadingAnchor constant:5],
        [miniBottomPill.trailingAnchor constraintEqualToAnchor:miniSidebar.trailingAnchor constant:-5],
        [miniBottomPill.bottomAnchor constraintEqualToAnchor:miniSidebar.bottomAnchor constant:-5],
        [miniBottomPill.heightAnchor constraintEqualToConstant:7],

        [pillB.topAnchor constraintEqualToAnchor:frame.topAnchor constant:7],
        [pillB.trailingAnchor constraintEqualToAnchor:frame.trailingAnchor constant:-8],
        [pillB.widthAnchor constraintEqualToConstant:16],
        [pillB.heightAnchor constraintEqualToConstant:7],

        [pillA.centerYAnchor constraintEqualToAnchor:pillB.centerYAnchor],
        [pillA.trailingAnchor constraintEqualToAnchor:pillB.leadingAnchor constant:-4],
        [pillA.widthAnchor constraintEqualToConstant:18],
        [pillA.heightAnchor constraintEqualToConstant:7],

        [gridArea.topAnchor constraintEqualToAnchor:pillB.bottomAnchor constant:7],
        [gridArea.leadingAnchor constraintEqualToAnchor:miniDivider.trailingAnchor constant:8],
        [gridArea.trailingAnchor constraintEqualToAnchor:frame.trailingAnchor constant:-8],
        [gridArea.bottomAnchor constraintEqualToAnchor:frame.bottomAnchor constant:-8],
    ]];

    for (int rowIdx = 0; rowIdx < 2; rowIdx++) {
        NSView *c0 = miniCards[rowIdx * 3 + 0];
        NSView *c1 = miniCards[rowIdx * 3 + 1];
        NSView *c2 = miniCards[rowIdx * 3 + 2];
        [NSLayoutConstraint activateConstraints:@[
            (rowIdx == 0)
                ? [c0.topAnchor constraintEqualToAnchor:gridArea.topAnchor]
                : [c0.topAnchor constraintEqualToAnchor:miniCards[0].bottomAnchor constant:5],
            [c1.topAnchor constraintEqualToAnchor:c0.topAnchor],
            [c2.topAnchor constraintEqualToAnchor:c0.topAnchor],
            [c0.heightAnchor constraintEqualToAnchor:c1.heightAnchor],
            [c0.heightAnchor constraintEqualToAnchor:c2.heightAnchor],
            (rowIdx == 1)
                ? [c0.bottomAnchor constraintEqualToAnchor:gridArea.bottomAnchor]
                : [c0.heightAnchor constraintEqualToAnchor:miniCards[3].heightAnchor],

            [c0.leadingAnchor constraintEqualToAnchor:gridArea.leadingAnchor],
            [c1.leadingAnchor constraintEqualToAnchor:c0.trailingAnchor constant:5],
            [c2.leadingAnchor constraintEqualToAnchor:c1.trailingAnchor constant:5],
            [c2.trailingAnchor constraintEqualToAnchor:gridArea.trailingAnchor],
            [c0.widthAnchor constraintEqualToAnchor:c1.widthAnchor],
            [c1.widthAnchor constraintEqualToAnchor:c2.widthAnchor]
        ]];
    }

    return frame;
}

- (void)buildCardContent {
    self.cardBox = [[NSView alloc] init];
    self.cardBox.translatesAutoresizingMaskIntoConstraints = NO;
    self.cardBox.wantsLayer = YES;
    self.cardBox.layer.cornerRadius = 16.0;
    [self addSubview:self.cardBox];

    NSClickGestureRecognizer *tap = [[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                                action:@selector(cardClicked:)];
    [self.cardBox addGestureRecognizer:tap];

    NSView *swatch = [self makePreviewSwatchForDescriptor:self.descriptor];
    [self.cardBox addSubview:swatch];

    self.nameLabel = [NSTextField labelWithString:self.descriptor.displayName];
    self.nameLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.nameLabel.font = [NSFont systemFontOfSize:15 weight:NSFontWeightSemibold];
    self.nameLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [self.cardBox addSubview:self.nameLabel];

    self.activeBadge = [[FLPillLabel alloc] init];
    self.activeBadge.translatesAutoresizingMaskIntoConstraints = NO;
    self.activeBadge.stringValue = FLLoc(@"th.active");
    self.activeBadge.font = [NSFont systemFontOfSize:10.5 weight:NSFontWeightBold];
    self.activeBadge.padding = NSEdgeInsetsMake(2, 8, 2, 8);
    self.activeBadge.hidden = YES;

    self.subtitleLabel = [NSTextField labelWithString:self.descriptor.subtitle];
    self.subtitleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.subtitleLabel.font = [NSFont systemFontOfSize:12.5 weight:NSFontWeightRegular];
    self.subtitleLabel.alignment = NSTextAlignmentCenter;
    self.subtitleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [self.cardBox addSubview:self.subtitleLabel];

    NSView *titleRow = [[NSView alloc] init];
    titleRow.translatesAutoresizingMaskIntoConstraints = NO;
    [titleRow addSubview:self.nameLabel];
    [titleRow addSubview:self.activeBadge];
    [self.cardBox addSubview:titleRow];

    self.deleteBtn = [[NSButton alloc] init];
    self.deleteBtn.translatesAutoresizingMaskIntoConstraints = NO;
    self.deleteBtn.bordered = NO;
    self.deleteBtn.wantsLayer = YES;
    self.deleteBtn.layer.cornerRadius = 12.0;
    self.deleteBtn.title = @"×";
    self.deleteBtn.font = [NSFont systemFontOfSize:15 weight:NSFontWeightBold];
    self.deleteBtn.target = self;
    self.deleteBtn.action = @selector(deleteClicked:);
    self.deleteBtn.hidden = YES;
    [self addSubview:self.deleteBtn];

    [NSLayoutConstraint activateConstraints:@[
        [self.cardBox.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:2],
        [self.cardBox.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-2],
        [self.cardBox.topAnchor constraintEqualToAnchor:self.topAnchor constant:2],
        [self.cardBox.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-2],

        [swatch.topAnchor constraintEqualToAnchor:self.cardBox.topAnchor constant:14],
        [swatch.leadingAnchor constraintEqualToAnchor:self.cardBox.leadingAnchor constant:14],
        [swatch.trailingAnchor constraintEqualToAnchor:self.cardBox.trailingAnchor constant:-14],
        [swatch.heightAnchor constraintEqualToConstant:112],

        [titleRow.topAnchor constraintEqualToAnchor:swatch.bottomAnchor constant:12],
        [titleRow.centerXAnchor constraintEqualToAnchor:self.cardBox.centerXAnchor],
        [titleRow.leadingAnchor constraintGreaterThanOrEqualToAnchor:self.cardBox.leadingAnchor constant:12],
        [titleRow.trailingAnchor constraintLessThanOrEqualToAnchor:self.cardBox.trailingAnchor constant:-12],

        [self.nameLabel.topAnchor constraintEqualToAnchor:titleRow.topAnchor],
        [self.nameLabel.bottomAnchor constraintEqualToAnchor:titleRow.bottomAnchor],
        [self.nameLabel.leadingAnchor constraintEqualToAnchor:titleRow.leadingAnchor],

        [self.activeBadge.centerYAnchor constraintEqualToAnchor:self.nameLabel.centerYAnchor],
        [self.activeBadge.leadingAnchor constraintEqualToAnchor:self.nameLabel.trailingAnchor constant:7],
        [self.activeBadge.trailingAnchor constraintEqualToAnchor:titleRow.trailingAnchor],

        [self.subtitleLabel.topAnchor constraintEqualToAnchor:titleRow.bottomAnchor constant:4],
        [self.subtitleLabel.leadingAnchor constraintEqualToAnchor:self.cardBox.leadingAnchor constant:12],
        [self.subtitleLabel.trailingAnchor constraintEqualToAnchor:self.cardBox.trailingAnchor constant:-12],
        [self.subtitleLabel.bottomAnchor constraintEqualToAnchor:self.cardBox.bottomAnchor constant:-14],

        [self.deleteBtn.topAnchor constraintEqualToAnchor:self.topAnchor],
        [self.deleteBtn.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [self.deleteBtn.widthAnchor constraintEqualToConstant:24],
        [self.deleteBtn.heightAnchor constraintEqualToConstant:24]
    ]];
}

- (void)cardClicked:(id)sender {
    (void)sender;
    if (self.removeMode) return;
    if (self.onSelect) {
        self.onSelect(self.descriptor.themeId);
    }
}

- (void)deleteClicked:(id)sender {
    (void)sender;
    if (self.descriptor.isBuiltIn) return;
    if (self.onDelete) {
        self.onDelete(self.descriptor.themeId);
    }
}

- (void)setSelected:(BOOL)selected {
    _selected = selected;
    [self applyTheme];
}

- (void)setRemoveMode:(BOOL)removeMode {
    _removeMode = removeMode;
    self.deleteBtn.hidden = !(removeMode && !self.descriptor.isBuiltIn);
}

- (void)applyTheme {
    self.cardBox.layer.backgroundColor = [FLTheme cardBackgroundColor].CGColor;
    self.cardBox.layer.borderWidth = self.selected ? 2.0 : 1.0;
    self.cardBox.layer.borderColor = self.selected
        ? [FLTheme accentGreenColor].CGColor
        : [FLTheme cardBorderColor].CGColor;

    self.nameLabel.textColor = [FLTheme textPrimaryColor];
    self.subtitleLabel.textColor = [FLTheme textSecondaryColor];

    self.activeBadge.hidden = !self.selected;
    self.activeBadge.pillBg = [FLTheme accentGreenColor];
    self.activeBadge.textColor = [FLTheme activeBadgeTextColor];
    [self.activeBadge setNeedsDisplay:YES];

    self.deleteBtn.layer.backgroundColor = [FLTheme accentRedColor].CGColor;
    self.deleteBtn.contentTintColor = [FLTheme currentTheme].isBuiltIn
        ? [FLTheme accentTextOnFillColor]
        : [FLTheme contrastingTextColorForColor:[FLTheme accentRedColor]];
    self.deleteBtn.hidden = !(self.removeMode && !self.descriptor.isBuiltIn);
}

@end

@interface FLThemesViewController () <NSOpenSavePanelDelegate>
@property (nonatomic, strong) NSTextField *titleLabel;
@property (nonatomic, strong) NSTextField *subtitleLabel;
@property (nonatomic, strong) FLActionButton *addBtn;
@property (nonatomic, strong) FLActionButton *removeBtn;
@property (nonatomic, strong) NSStackView *rowsStack;
@property (nonatomic, strong) NSMutableArray<FLThemePreviewCardView *> *cards;
@property (nonatomic, assign) BOOL removeMode;
@end

@implementation FLThemesViewController

- (instancetype)init {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _selectedThemeId = @"obsidiana";
        _cards = [NSMutableArray array];
    }
    return self;
}

- (NSString *)moduleId { return @"themes"; }
- (NSString *)sidebarTitle { return FLLoc(@"sidebar.themes"); }
- (NSString *)sidebarSymbolName { return @"paintpalette"; }
- (NSViewController *)viewController { return self; }

- (void)loadView {
    FLDropView *root = [[FLDropView alloc] initWithFrame:NSMakeRect(0, 0, 760, 620)];
    root.layer.backgroundColor = [FLTheme canvasBackgroundColor].CGColor;
    __weak typeof(self) weakSelf = self;
    root.onDropURLs = ^(NSArray<NSURL *> *urls) {
        [weakSelf importThemesFromURLs:urls];
    };
    self.view = root;
    [self buildUI];
}

- (void)buildUI {
    NSView *v = self.view;

    self.titleLabel = [NSTextField labelWithString:FLLoc(@"th.title")];
    self.titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.titleLabel.font = [NSFont systemFontOfSize:30 weight:NSFontWeightBold];
    self.titleLabel.textColor = [FLTheme textPrimaryColor];
    [v addSubview:self.titleLabel];

    self.subtitleLabel = [NSTextField labelWithString:FLLoc(@"th.subtitle")];
    self.subtitleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.subtitleLabel.font = [NSFont systemFontOfSize:13.5 weight:NSFontWeightRegular];
    self.subtitleLabel.textColor = [FLTheme textSecondaryColor];
    [v addSubview:self.subtitleLabel];

    self.addBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"common.add")];
    self.addBtn.translatesAutoresizingMaskIntoConstraints = NO;
    self.addBtn.bgColor = [FLTheme primaryButtonBgColor];
    self.addBtn.borderColor = nil;
    self.addBtn.titleColor = [FLTheme primaryButtonTextColor];
    self.addBtn.font = [NSFont systemFontOfSize:13.5 weight:NSFontWeightSemibold];
    self.addBtn.toolTip = FLLoc(@"th.add_tip");
    [self.addBtn applyStyle];
    self.addBtn.target = self;
    self.addBtn.action = @selector(addClicked:);
    [v addSubview:self.addBtn];

    self.removeBtn = [[FLActionButton alloc] initWithTitle:FLLoc(@"common.remove")];
    self.removeBtn.translatesAutoresizingMaskIntoConstraints = NO;
    self.removeBtn.font = [NSFont systemFontOfSize:13.5 weight:NSFontWeightMedium];
    self.removeBtn.toolTip = FLLoc(@"th.remove_tip");
    [self.removeBtn applyStyle];
    self.removeBtn.target = self;
    self.removeBtn.action = @selector(toggleRemoveMode:);
    [v addSubview:self.removeBtn];

    NSScrollView *scroll = [[NSScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.hasVerticalScroller = YES;
    scroll.autohidesScrollers = YES;
    scroll.drawsBackground = NO;
    [v addSubview:scroll];

    FLFlippedView *doc = [[FLFlippedView alloc] initWithFrame:NSMakeRect(0, 0, 760, 500)];
    doc.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.documentView = doc;

    self.rowsStack = [[NSStackView alloc] init];
    self.rowsStack.translatesAutoresizingMaskIntoConstraints = NO;
    self.rowsStack.orientation = NSUserInterfaceLayoutOrientationVertical;
    self.rowsStack.alignment = NSLayoutAttributeLeading;
    self.rowsStack.spacing = 18.0;
    [doc addSubview:self.rowsStack];

    [NSLayoutConstraint activateConstraints:@[
        [self.titleLabel.topAnchor constraintEqualToAnchor:v.topAnchor constant:40],
        [self.titleLabel.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:32],

        [self.subtitleLabel.topAnchor constraintEqualToAnchor:self.titleLabel.bottomAnchor constant:4],
        [self.subtitleLabel.leadingAnchor constraintEqualToAnchor:self.titleLabel.leadingAnchor],

        [self.removeBtn.centerYAnchor constraintEqualToAnchor:self.titleLabel.centerYAnchor constant:4],
        [self.removeBtn.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-32],
        [self.removeBtn.widthAnchor constraintEqualToConstant:100],
        [self.removeBtn.heightAnchor constraintEqualToConstant:34],

        [self.addBtn.centerYAnchor constraintEqualToAnchor:self.removeBtn.centerYAnchor],
        [self.addBtn.trailingAnchor constraintEqualToAnchor:self.removeBtn.leadingAnchor constant:-10],
        [self.addBtn.widthAnchor constraintEqualToConstant:112],
        [self.addBtn.heightAnchor constraintEqualToConstant:34],

        [scroll.topAnchor constraintEqualToAnchor:self.subtitleLabel.bottomAnchor constant:20],
        [scroll.leadingAnchor constraintEqualToAnchor:v.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:v.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:v.bottomAnchor],

        [doc.leadingAnchor constraintEqualToAnchor:scroll.contentView.leadingAnchor],
        [doc.trailingAnchor constraintEqualToAnchor:scroll.contentView.trailingAnchor],
        [doc.topAnchor constraintEqualToAnchor:scroll.contentView.topAnchor],

        [self.rowsStack.topAnchor constraintEqualToAnchor:doc.topAnchor constant:4],
        [self.rowsStack.leadingAnchor constraintEqualToAnchor:doc.leadingAnchor constant:32],
        [self.rowsStack.trailingAnchor constraintEqualToAnchor:doc.trailingAnchor constant:-32],
        [self.rowsStack.bottomAnchor constraintEqualToAnchor:doc.bottomAnchor constant:-28]
    ]];

    [self rebuildThemeGrid];
}

- (NSUInteger)customThemeCount {
    NSUInteger n = 0;
    for (FLThemeDescriptor *d in [FLTheme allThemes]) {
        if (!d.isBuiltIn) n++;
    }
    return n;
}

- (void)updateRemoveButtonState {
    NSUInteger customCount = [self customThemeCount];
    if (customCount == 0 && self.removeMode) {
        self.removeMode = NO;
    }
    self.removeBtn.enabled = (customCount > 0);
    self.removeBtn.alphaValue = (customCount > 0) ? 1.0 : 0.45;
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

- (void)rebuildThemeGrid {
    for (NSView *sub in [self.rowsStack.arrangedSubviews copy]) {
        [self.rowsStack removeArrangedSubview:sub];
        [sub removeFromSuperview];
    }
    [self.cards removeAllObjects];

    NSArray<FLThemeDescriptor *> *themes = [FLTheme allThemes];
    __weak typeof(self) weakSelf = self;
    const NSUInteger cols = 3;
    for (NSUInteger start = 0; start < themes.count; start += cols) {
        NSStackView *row = [[NSStackView alloc] init];
        row.translatesAutoresizingMaskIntoConstraints = NO;
        row.orientation = NSUserInterfaceLayoutOrientationHorizontal;
        row.distribution = NSStackViewDistributionFillEqually;
        row.spacing = 18.0;

        for (NSUInteger c = 0; c < cols; c++) {
            NSUInteger idx = start + c;
            if (idx < themes.count) {
                FLThemeDescriptor *desc = themes[idx];
                FLThemePreviewCardView *card = [[FLThemePreviewCardView alloc] initWithThemeDescriptor:desc];
                card.translatesAutoresizingMaskIntoConstraints = NO;
                card.selected = [desc.themeId isEqualToString:self.selectedThemeId];
                card.removeMode = self.removeMode;
                card.onSelect = ^(NSString *themeId) {
                    __strong typeof(weakSelf) s = weakSelf;
                    if (!s) return;
                    s.selectedThemeId = themeId;
                    if (s.onSelectThemeId) s.onSelectThemeId(themeId);
                };
                card.onDelete = ^(NSString *themeId) {
                    __strong typeof(weakSelf) s = weakSelf;
                    if (s) [s deleteCustomThemeWithId:themeId];
                };
                [row addArrangedSubview:card];
                [self.cards addObject:card];
            } else {
                NSView *spacer = [[NSView alloc] init];
                spacer.translatesAutoresizingMaskIntoConstraints = NO;
                [row addArrangedSubview:spacer];
            }
        }
        [self.rowsStack addArrangedSubview:row];
        [row.widthAnchor constraintEqualToAnchor:self.rowsStack.widthAnchor].active = YES;
    }

    [self updateRemoveButtonState];
}

- (void)setSelectedThemeId:(NSString *)selectedThemeId {
    _selectedThemeId = [selectedThemeId copy];
    for (FLThemePreviewCardView *card in self.cards) {
        card.selected = [card.descriptor.themeId isEqualToString:_selectedThemeId];
    }
}

#pragma mark - + Agregar Menu & Actions

- (void)addClicked:(id)sender {
    (void)sender;
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@""];
    menu.appearance = [FLTheme preferredAppearance];

    NSMenuItem *importItem = [[NSMenuItem alloc] initWithTitle:FLLoc(@"th.menu_import")
                                                        action:@selector(importJsonClicked:)
                                                 keyEquivalent:@""];
    importItem.target = self;
    [menu addItem:importItem];

    NSMenuItem *tplItem = [[NSMenuItem alloc] initWithTitle:FLLoc(@"th.menu_tpl")
                                                     action:@selector(createTemplateClicked:)
                                              keyEquivalent:@""];
    tplItem.target = self;
    [menu addItem:tplItem];

    [menu popUpMenuPositioningItem:nil
                        atLocation:NSMakePoint(0, NSHeight(self.addBtn.bounds) + 4)
                            inView:self.addBtn];
}

- (void)importJsonClicked:(id)sender {
    (void)sender;
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.canChooseFiles = YES;
    panel.canChooseDirectories = NO;
    panel.allowsMultipleSelection = YES;
    panel.delegate = self;
    panel.message = FLLoc(@"th.panel_msg");
    NSString *downloads = [NSHomeDirectory() stringByAppendingPathComponent:@"Downloads"];
    if ([[NSFileManager defaultManager] fileExistsAtPath:downloads]) {
        panel.directoryURL = [NSURL fileURLWithPath:downloads];
    }
    if ([panel runModal] == NSModalResponseOK) {
        [self importThemesFromURLs:panel.URLs];
    }
}

- (BOOL)panel:(id)sender shouldEnableURL:(NSURL *)url {
    (void)sender;
    BOOL isDir = NO;
    if ([[NSFileManager defaultManager] fileExistsAtPath:url.path isDirectory:&isDir] && isDir) {
        return YES;
    }
    return [[url.pathExtension lowercaseString] isEqualToString:@"json"];
}

- (void)createTemplateClicked:(id)sender {
    (void)sender;
    NSError *err = nil;
    NSString *path = [FLTheme createExampleThemeTemplateReturningPath:&err];
    if (!path) {
        NSAlert *a = [[NSAlert alloc] init];
        a.messageText = FLLoc(@"th.tpl_err_t");
        a.informativeText = err.localizedDescription ?: @"Error al escribir en ~/.framelimiter/themes/.";
        [a runModal];
        return;
    }
    [self rebuildThemeGrid];
    [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs:@[[NSURL fileURLWithPath:path]]];
}

- (void)importThemesFromURLs:(NSArray<NSURL *> *)urls {
    NSMutableArray<NSString *> *errors = [NSMutableArray array];
    FLThemeDescriptor *lastImported = nil;

    for (NSURL *u in urls) {
        if (![[u.pathExtension lowercaseString] isEqualToString:@"json"]) {
            [errors addObject:[NSString stringWithFormat:FLLoc(@"th.only_json"), u.lastPathComponent ?: u.path]];
            continue;
        }
        NSError *err = nil;
        FLThemeDescriptor *imported = [FLTheme importThemeFromURL:u error:&err];
        if (imported) {
            lastImported = imported;
        } else {
            [errors addObject:[NSString stringWithFormat:@"%@: %@",
                               u.lastPathComponent ?: u.path,
                               err.localizedDescription ?: @"JSON inválido"]];
        }
    }

    if (lastImported) {
        self.removeMode = NO;
        [self rebuildThemeGrid];
        self.selectedThemeId = lastImported.themeId;
        if (self.onSelectThemeId) {
            self.onSelectThemeId(lastImported.themeId);
        }
    }

    if (errors.count > 0) {
        NSAlert *a = [[NSAlert alloc] init];
        a.messageText = FLLoc(@"th.imp_err_t");
        a.informativeText = [errors componentsJoinedByString:@"\n"];
        [a runModal];
    }
}

- (void)toggleRemoveMode:(id)sender {
    (void)sender;
    if ([self customThemeCount] == 0 && !self.removeMode) return;
    self.removeMode = !self.removeMode;
    for (FLThemePreviewCardView *card in self.cards) {
        card.removeMode = self.removeMode;
    }
    [self updateRemoveButtonState];
}

- (void)deleteCustomThemeWithId:(NSString *)themeId {
    BOOL deletingActive = [themeId isEqualToString:[FLTheme currentTheme].themeId];
    NSError *err = nil;
    if (![FLTheme removeCustomThemeWithId:themeId error:&err]) {
        NSAlert *a = [[NSAlert alloc] init];
        a.messageText = @"No se pudo quitar el tema";
        a.informativeText = err.localizedDescription ?: @"Error al eliminar el archivo.";
        [a runModal];
        return;
    }

    if (deletingActive) {
        self.selectedThemeId = [FLTheme currentTheme].themeId;
        if (self.onActiveThemeFallbackToDefault) {
            self.onActiveThemeFallbackToDefault(self.selectedThemeId);
        }
    }
    [self rebuildThemeGrid];
}

#pragma mark - Lifecycle

- (void)applyLanguage {
    self.titleLabel.stringValue = FLLoc(@"th.title");
    self.subtitleLabel.stringValue = FLLoc(@"th.subtitle");
    self.addBtn.title = FLLoc(@"common.add");
    self.addBtn.toolTip = FLLoc(@"th.add_tip");
    self.removeBtn.toolTip = FLLoc(@"th.remove_tip");
    [self updateRemoveButtonState];
    [self rebuildThemeGrid];
}

- (void)moduleWillAppear {
    NSString *beforeId = [FLTheme currentTheme].themeId;
    BOOL changed = [FLTheme reloadCustomThemesIfNeeded];
    NSString *afterId = [FLTheme currentTheme].themeId;
    if (changed) {
        self.selectedThemeId = afterId;
        [self rebuildThemeGrid];
        if (![afterId isEqualToString:beforeId] && self.onActiveThemeFallbackToDefault) {
            self.onActiveThemeFallbackToDefault(afterId);
        }
    } else {
        self.selectedThemeId = afterId;
        [self applyTheme];
    }
}

- (void)moduleWillDisappear {
    if (self.removeMode) {
        self.removeMode = NO;
        for (FLThemePreviewCardView *card in self.cards) {
            card.removeMode = NO;
        }
        [self updateRemoveButtonState];
    }
}

- (void)applyTheme {
    if (!self.isViewLoaded) return;
    self.view.layer.backgroundColor = [FLTheme canvasBackgroundColor].CGColor;
    self.titleLabel.textColor = [FLTheme textPrimaryColor];
    self.subtitleLabel.textColor = [FLTheme textSecondaryColor];

    self.addBtn.bgColor = [FLTheme primaryButtonBgColor];
    self.addBtn.borderColor = nil;
    self.addBtn.titleColor = [FLTheme primaryButtonTextColor];
    [self.addBtn applyStyle];

    [self updateRemoveButtonState];

    NSString *activeId = [FLTheme currentTheme].themeId;
    for (FLThemePreviewCardView *card in self.cards) {
        card.selected = [card.descriptor.themeId isEqualToString:activeId];
    }
}

@end
