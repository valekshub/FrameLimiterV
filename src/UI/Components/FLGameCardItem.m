#import "FLGameCardItem.h"
#import "FLControls.h"
#import "FLTheme.h"
#import "FLLocalizer.h"

@interface FLGameCardItem ()
@property (nonatomic, strong) NSView *cardBox;
@property (nonatomic, strong) NSImageView *iconView;
@property (nonatomic, strong) FLPillLabel *activeBadge;
@property (nonatomic, strong) NSTextField *nameLabel;
@property (nonatomic, strong) FLPillLabel *statusPill;
@property (nonatomic, strong) NSButton *deleteBtn;
@property (nonatomic, copy) NSString *representedAppPath;
@property (nonatomic, assign) BOOL representedGrayscale;
@end

@implementation FLGameCardItem

- (void)loadView {
    NSView *root = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 186, 224)];
    root.wantsLayer = YES;
    root.layerContentsRedrawPolicy = NSViewLayerContentsRedrawOnSetNeedsDisplay;
    self.view = root;

    self.cardBox = [[NSView alloc] init];
    self.cardBox.translatesAutoresizingMaskIntoConstraints = NO;
    self.cardBox.wantsLayer = YES;
    self.cardBox.layerContentsRedrawPolicy = NSViewLayerContentsRedrawOnSetNeedsDisplay;
    self.cardBox.layer.cornerRadius = 16.0;
    self.cardBox.layer.backgroundColor = [FLTheme cardBackgroundColor].CGColor;
    self.cardBox.layer.borderWidth = 1.0;
    self.cardBox.layer.borderColor = [FLTheme cardBorderColor].CGColor;
    self.cardBox.layer.shadowOpacity = 0.0f;
    [root addSubview:self.cardBox];

    self.iconView = [[NSImageView alloc] init];
    self.iconView.translatesAutoresizingMaskIntoConstraints = NO;
    self.iconView.imageScaling = NSImageScaleProportionallyUpOrDown;
    self.iconView.wantsLayer = YES;
    self.iconView.layer.cornerRadius = 18.0;
    self.iconView.layer.masksToBounds = YES;
    [self.cardBox addSubview:self.iconView];

    self.activeBadge = [[FLPillLabel alloc] init];
    self.activeBadge.translatesAutoresizingMaskIntoConstraints = NO;
    self.activeBadge.font = [NSFont systemFontOfSize:10.5 weight:NSFontWeightBold];
    self.activeBadge.textColor = [FLTheme activeBadgeTextColor];
    self.activeBadge.pillBg = [FLTheme accentGreenColor];
    self.activeBadge.padding = NSEdgeInsetsMake(2, 8, 2, 8);
    self.activeBadge.hidden = YES;
    [self.cardBox addSubview:self.activeBadge];

    self.nameLabel = [NSTextField labelWithString:@""];
    self.nameLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.nameLabel.font = [NSFont systemFontOfSize:14 weight:NSFontWeightSemibold];
    self.nameLabel.textColor = [FLTheme textPrimaryColor];
    self.nameLabel.alignment = NSTextAlignmentCenter;
    self.nameLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [self.cardBox addSubview:self.nameLabel];

    self.statusPill = [[FLPillLabel alloc] init];
    self.statusPill.translatesAutoresizingMaskIntoConstraints = NO;
    self.statusPill.font = [NSFont systemFontOfSize:11 weight:NSFontWeightMedium];
    self.statusPill.padding = NSEdgeInsetsMake(2, 8, 2, 8);
    [self.cardBox addSubview:self.statusPill];

    self.deleteBtn = [[NSButton alloc] init];
    self.deleteBtn.translatesAutoresizingMaskIntoConstraints = NO;
    self.deleteBtn.bordered = NO;
    self.deleteBtn.wantsLayer = YES;
    self.deleteBtn.layer.cornerRadius = 12.0;
    self.deleteBtn.layer.backgroundColor = [FLTheme accentRedColor].CGColor;
    self.deleteBtn.title = @"×";
    self.deleteBtn.font = [NSFont systemFontOfSize:15 weight:NSFontWeightBold];
    self.deleteBtn.contentTintColor = [FLTheme accentTextOnFillColor];
    self.deleteBtn.target = self;
    self.deleteBtn.action = @selector(deleteClicked:);
    self.deleteBtn.hidden = YES;
    [root addSubview:self.deleteBtn];

    NSClickGestureRecognizer *click = [[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                                action:@selector(cardClicked:)];
    [self.cardBox addGestureRecognizer:click];

    [NSLayoutConstraint activateConstraints:@[
        [self.cardBox.leadingAnchor constraintEqualToAnchor:root.leadingAnchor constant:2],
        [self.cardBox.trailingAnchor constraintEqualToAnchor:root.trailingAnchor constant:-2],
        [self.cardBox.topAnchor constraintEqualToAnchor:root.topAnchor constant:2],
        [self.cardBox.bottomAnchor constraintEqualToAnchor:root.bottomAnchor constant:-2],

        [self.iconView.topAnchor constraintEqualToAnchor:self.cardBox.topAnchor constant:18],
        [self.iconView.centerXAnchor constraintEqualToAnchor:self.cardBox.centerXAnchor],
        [self.iconView.widthAnchor constraintEqualToConstant:116],
        [self.iconView.heightAnchor constraintEqualToConstant:116],

        [self.activeBadge.topAnchor constraintEqualToAnchor:self.cardBox.topAnchor constant:10],
        [self.activeBadge.centerXAnchor constraintEqualToAnchor:self.cardBox.centerXAnchor],

        [self.nameLabel.topAnchor constraintEqualToAnchor:self.iconView.bottomAnchor constant:12],
        [self.nameLabel.leadingAnchor constraintEqualToAnchor:self.cardBox.leadingAnchor constant:10],
        [self.nameLabel.trailingAnchor constraintEqualToAnchor:self.cardBox.trailingAnchor constant:-10],

        [self.statusPill.topAnchor constraintEqualToAnchor:self.nameLabel.bottomAnchor constant:6],
        [self.statusPill.centerXAnchor constraintEqualToAnchor:self.cardBox.centerXAnchor],

        [self.deleteBtn.topAnchor constraintEqualToAnchor:root.topAnchor constant:0],
        [self.deleteBtn.leadingAnchor constraintEqualToAnchor:root.leadingAnchor constant:0],
        [self.deleteBtn.widthAnchor constraintEqualToConstant:24],
        [self.deleteBtn.heightAnchor constraintEqualToConstant:24]
    ]];
}

- (void)cardClicked:(id)sender {
    (void)sender;
    if (!self.deleteBtn.hidden) return;
    if (self.onSelect) self.onSelect();
}

- (void)deleteClicked:(id)sender {
    (void)sender;
    if (self.onDelete) self.onDelete();
}

- (void)applyCachedOrAsyncIconForPath:(NSString *)stdPath
                            grayscale:(BOOL)grayscale
                                store:(FLGameStore *)store {
    NSImage *cached = grayscale
        ? [store.iconCache cachedGrayIconForAppPath:stdPath]
        : [store.iconCache cachedColorIconForAppPath:stdPath];
    if (cached) {
        self.iconView.image = cached;
        return;
    }

    self.iconView.image = nil;
    __weak typeof(self) weakSelf = self;
    [store.iconCache loadIconForAppPath:stdPath grayscale:grayscale completion:^(NSImage * _Nullable image) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s || !image) return;
        if ([s.representedAppPath isEqualToString:stdPath] && s.representedGrayscale == grayscale) {
            s.iconView.image = image;
        }
    }];
}

- (void)configureWithGame:(FLGameEntry *)game
                    store:(FLGameStore *)store
               liveStatus:(FLLiveStatus *)live
               removeMode:(BOOL)removeMode {
    NSString *stdPath = [game.appPath stringByStandardizingPath] ?: @"";
    BOOL isActive = (!game.missingOnDisk && live.active && live.appPath.length > 0 &&
                     [live.appPath isEqualToString:stdPath]);
    self.representedAppPath = stdPath;
    self.representedGrayscale = !isActive;

    self.nameLabel.stringValue = game.name ?: FLLoc(@"common.game");
    self.nameLabel.textColor = [FLTheme textPrimaryColor];
    self.activeBadge.textColor = [FLTheme activeBadgeTextColor];
    self.activeBadge.pillBg = [FLTheme accentGreenColor];
    self.deleteBtn.layer.backgroundColor = [FLTheme accentRedColor].CGColor;
    self.deleteBtn.contentTintColor = [FLTheme accentTextOnFillColor];
    self.deleteBtn.hidden = !removeMode;

    if (game.missingOnDisk) {
        self.iconView.image = [NSImage imageWithSystemSymbolName:@"questionmark.app.dashed"
                                        accessibilityDescription:nil];
        self.iconView.contentTintColor = [FLTheme textMutedColor];
        self.cardBox.layer.borderWidth = 1.0;
        self.cardBox.layer.borderColor = [FLTheme errorCardBorderColor].CGColor;
        self.cardBox.layer.backgroundColor = [FLTheme errorCardBgColor].CGColor;
        self.activeBadge.hidden = YES;

        self.statusPill.stringValue = FLLoc(@"lib.card_missing");
        self.statusPill.pillBg = [FLTheme pillRedBgColor];
        self.statusPill.textColor = [FLTheme pillRedTextColor];
    } else if (isActive) {
        self.iconView.contentTintColor = nil;
        [self applyCachedOrAsyncIconForPath:stdPath grayscale:NO store:store];
        self.cardBox.layer.borderWidth = 2.0;
        self.cardBox.layer.borderColor = [FLTheme accentGreenColor].CGColor;
        self.cardBox.layer.backgroundColor = [FLTheme activeCardBgColor].CGColor;

        int fpsShown = (int)llround(live.measuredFps);
        self.activeBadge.stringValue = [NSString stringWithFormat:FLLoc(@"lib.card_active_fmt"), fpsShown];
        self.activeBadge.hidden = NO;

        NSString *apiText = [live.backend isEqualToString:@"opengl"] ? @"OpenGL" : game.api;
        NSInteger cap = [game effectiveFps];
        NSString *capText = (cap > 0) ? [NSString stringWithFormat:@"%ld FPS", (long)cap] : FLLoc(@"common.no_cap");
        self.statusPill.stringValue = [NSString stringWithFormat:@"%@ · %@", apiText, capText];
        self.statusPill.pillBg = [FLTheme pillGreenBgColor];
        self.statusPill.textColor = [FLTheme accentGreenColor];
    } else {
        self.iconView.contentTintColor = nil;
        [self applyCachedOrAsyncIconForPath:stdPath grayscale:YES store:store];
        self.cardBox.layer.borderWidth = 1.0;
        self.cardBox.layer.borderColor = [FLTheme cardBorderColor].CGColor;
        self.cardBox.layer.backgroundColor = [FLTheme cardBackgroundColor].CGColor;
        self.activeBadge.hidden = YES;

        if (game.outdated) {
            self.statusPill.stringValue = FLLoc(@"lib.card_outdated");
            self.statusPill.pillBg = [FLTheme pillAmberBgColor];
            self.statusPill.textColor = [FLTheme accentAmberColor];
        } else if (game.wrapperPresent) {
            NSInteger cap = [game effectiveFps];
            NSString *capText = (cap > 0) ? [NSString stringWithFormat:@"%ld FPS", (long)cap] : FLLoc(@"common.no_cap");
            self.statusPill.stringValue = [NSString stringWithFormat:@"%@ · %@", game.api, capText];
            self.statusPill.pillBg = [FLTheme pillNeutralBgColor];
            self.statusPill.textColor = [FLTheme textSecondaryColor];
        } else {
            self.statusPill.stringValue = [NSString stringWithFormat:@"%@ · OFF", game.api];
            self.statusPill.pillBg = [FLTheme pillNeutralBgColor];
            self.statusPill.textColor = [FLTheme textSecondaryColor];
        }
    }
    [self.statusPill setNeedsDisplay:YES];
}

@end
