#import "FLControls.h"
#import <QuartzCore/QuartzCore.h>

@implementation FLFlippedView
- (BOOL)isFlipped { return YES; }
@end

// ---- FLPillLabel ----

@implementation FLPillLabel
- (instancetype)init {
    self = [super init];
    if (self) {
        self.editable = NO;
        self.selectable = NO;
        self.bordered = NO;
        self.drawsBackground = NO;
        self.alignment = NSTextAlignmentCenter;
        self.wantsLayer = YES;
        self.layer.cornerRadius = 7.0;
        self.layer.masksToBounds = YES;
        _padding = NSEdgeInsetsMake(3, 9, 3, 9);
    }
    return self;
}
- (NSSize)intrinsicContentSize {
    NSSize s = [super intrinsicContentSize];
    return NSMakeSize(s.width + self.padding.left + self.padding.right,
                      s.height + self.padding.top + self.padding.bottom);
}
- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    if (self.pillBg) {
        [self.pillBg setFill];
        [[NSBezierPath bezierPathWithRoundedRect:self.bounds xRadius:7.0 yRadius:7.0] fill];
    }
    NSRect inset = NSInsetRect(self.bounds, 0, MAX(1.0, self.padding.top - 1.0));
    [self.cell drawInteriorWithFrame:inset inView:self];
}
@end

// ---- FLActionButton ----

@implementation FLActionButton
- (instancetype)initWithTitle:(NSString *)title {
    self = [super init];
    if (self) {
        self.bordered = NO;
        self.wantsLayer = YES;
        self.cornerRad = 8.0;
        self.title = title;
        self.font = [NSFont systemFontOfSize:13 weight:NSFontWeightMedium];
        self.bgColor = [FLTheme secondaryButtonBgColor];
        self.borderColor = [FLTheme secondaryButtonBorderColor];
        self.titleColor = [FLTheme secondaryButtonTextColor];
        [self applyStyle];
    }
    return self;
}
- (void)applyStyle {
    self.layer.backgroundColor = self.bgColor.CGColor;
    self.layer.cornerRadius = self.cornerRad;
    self.layer.borderWidth = self.borderColor ? 1.0 : 0.0;
    self.layer.borderColor = self.borderColor ? self.borderColor.CGColor : NULL;
    NSMutableParagraphStyle *ps = [[NSMutableParagraphStyle alloc] init];
    ps.alignment = NSTextAlignmentCenter;
    self.attributedTitle = [[NSAttributedString alloc] initWithString:self.title ?: @""
                                                           attributes:@{
        NSFontAttributeName: self.font,
        NSForegroundColorAttributeName: self.titleColor,
        NSParagraphStyleAttributeName: ps
    }];
}
@end

// ---- FLToggleSwitch ----

@interface FLToggleSwitch ()
@property (nonatomic, strong) CALayer *trackLayer;
@property (nonatomic, strong) CALayer *knobLayer;
@property (nonatomic, assign) BOOL usesCustomOnColor;
@end

@implementation FLToggleSwitch

- (instancetype)init {
    self = [super initWithFrame:NSMakeRect(0, 0, 44, 24)];
    if (self) {
        self.wantsLayer = YES;
        _state = NSControlStateValueOff;
        _inCooldown = NO;
        _usesCustomOnColor = NO;
        _onColor = [FLTheme accentBlueColor];

        _trackLayer = [CALayer layer];
        _trackLayer.frame = CGRectMake(0, 1, 44, 22);
        _trackLayer.cornerRadius = 11.0;
        [self.layer addSublayer:_trackLayer];

        _knobLayer = [CALayer layer];
        _knobLayer.frame = CGRectMake(2, 3, 18, 18);
        _knobLayer.cornerRadius = 9.0;
        _knobLayer.backgroundColor = [NSColor whiteColor].CGColor;
        _knobLayer.shadowColor = [NSColor blackColor].CGColor;
        _knobLayer.shadowOpacity = 0.35f;
        _knobLayer.shadowOffset = CGSizeMake(0, -1);
        _knobLayer.shadowRadius = 1.5;
        [self.layer addSublayer:_knobLayer];

        [self refreshAppearanceAnimated:NO];
    }
    return self;
}

- (NSSize)intrinsicContentSize {
    return NSMakeSize(44, 24);
}

- (void)setState:(NSControlStateValue)state {
    _state = state;
    [self refreshAppearanceAnimated:NO];
}

- (void)setInCooldown:(BOOL)inCooldown {
    _inCooldown = inCooldown;
    [self refreshAppearanceAnimated:YES];
}

- (void)setOnColor:(NSColor *)onColor {
    _usesCustomOnColor = (onColor != nil);
    _onColor = onColor ?: [FLTheme accentBlueColor];
    [self refreshAppearanceAnimated:NO];
}

- (void)applyTheme {
    if (!self.usesCustomOnColor) {
        _onColor = [FLTheme accentBlueColor];
    }
    [self refreshAppearanceAnimated:NO];
}

- (void)setEnabled:(BOOL)enabled {
    [super setEnabled:enabled];
    [self refreshAppearanceAnimated:NO];
}

- (void)refreshAppearanceAnimated:(BOOL)animated {
    [CATransaction begin];
    [CATransaction setDisableActions:!animated];
    [CATransaction setAnimationDuration:0.16];

    self.layer.opacity = self.enabled ? 1.0f : 0.38f;
    BOOL isOn = (self.state == NSControlStateValueOn);
    if (self.inCooldown) {
        self.trackLayer.backgroundColor = [FLTheme cooldownRedColor].CGColor;
    } else if (isOn) {
        self.trackLayer.backgroundColor = self.onColor.CGColor;
    } else {
        self.trackLayer.backgroundColor = [FLTheme switchOffTrackColor].CGColor;
    }
    self.knobLayer.frame = CGRectMake(isOn ? 24 : 2, 3, 18, 18);
    [CATransaction commit];
}

- (void)mouseDown:(NSEvent *)event {
    (void)event;
    if (!self.enabled || self.inCooldown) return;
    _state = (_state == NSControlStateValueOn) ? NSControlStateValueOff : NSControlStateValueOn;
    [self refreshAppearanceAnimated:YES];
    if (self.action && self.target) {
        [self sendAction:self.action to:self.target];
    }
}

@end

// ---- FLCooldownSegmentedControl ----

@implementation FLCooldownSegmentedControl

- (void)setInCooldown:(BOOL)inCooldown {
    _inCooldown = inCooldown;
    [self refreshTint];
}

- (void)refreshTint {
    if (self.inCooldown) {
        self.selectedSegmentBezelColor = [FLTheme cooldownRedColor];
    } else if (self.selectedSegment == 0) {
        self.selectedSegmentBezelColor = [FLTheme segmentOffBezelColor];
    } else if (self.selectedSegment > 0) {
        self.selectedSegmentBezelColor = [FLTheme accentBlueColor];
    } else {
        self.selectedSegmentBezelColor = nil;
    }
}

- (void)applyTheme {
    [self refreshTint];
}

- (void)mouseDown:(NSEvent *)event {
    if (self.inCooldown) return;
    [super mouseDown:event];
}

@end

// ---- FLPresetButtonGroup ----

@interface FLPresetButtonGroup ()
@property (nonatomic, copy) NSArray<NSNumber *> *tags;
@property (nonatomic, strong) NSMutableArray<FLActionButton *> *buttons;
@end

@implementation FLPresetButtonGroup

- (instancetype)initWithTitles:(NSArray<NSString *> *)titles tags:(NSArray<NSNumber *> *)tags {
    self = [super initWithFrame:NSZeroRect];
    if (self) {
        _tags = [tags copy];
        _selectedTag = -1;
        _enabled = YES;
        _buttons = [NSMutableArray array];

        NSStackView *stack = [[NSStackView alloc] init];
        stack.translatesAutoresizingMaskIntoConstraints = NO;
        stack.orientation = NSUserInterfaceLayoutOrientationHorizontal;
        stack.distribution = NSStackViewDistributionFillEqually;
        stack.spacing = 10.0;
        [self addSubview:stack];

        [NSLayoutConstraint activateConstraints:@[
            [stack.topAnchor constraintEqualToAnchor:self.topAnchor],
            [stack.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
            [stack.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
            [stack.bottomAnchor constraintEqualToAnchor:self.bottomAnchor]
        ]];

        for (NSUInteger i = 0; i < titles.count && i < tags.count; i++) {
            FLActionButton *btn = [[FLActionButton alloc] initWithTitle:titles[i]];
            btn.translatesAutoresizingMaskIntoConstraints = NO;
            btn.cornerRad = 10.0;
            btn.font = [NSFont systemFontOfSize:17 weight:NSFontWeightSemibold];
            btn.tag = tags[i].integerValue;
            btn.target = self;
            btn.action = @selector(buttonClicked:);
            [btn.heightAnchor constraintEqualToConstant:44].active = YES;
            [stack addArrangedSubview:btn];
            [_buttons addObject:btn];
        }
        [self refreshAppearance];
    }
    return self;
}

- (void)setSelectedTag:(NSInteger)selectedTag {
    _selectedTag = selectedTag;
    [self refreshAppearance];
}

- (void)setInCooldown:(BOOL)inCooldown {
    _inCooldown = inCooldown;
    [self refreshAppearance];
}

- (void)setEnabled:(BOOL)enabled {
    _enabled = enabled;
    [self refreshAppearance];
}

- (void)buttonClicked:(FLActionButton *)sender {
    if (!self.enabled || self.inCooldown) return;
    self.selectedTag = sender.tag;
    if (self.onSelectTag) {
        self.onSelectTag(sender.tag);
    }
}

- (void)refreshAppearance {
    self.alphaValue = self.enabled ? 1.0 : 0.45;
    for (FLActionButton *btn in self.buttons) {
        BOOL sel = (btn.tag == self.selectedTag);
        if (sel && self.inCooldown) {
            btn.bgColor = [FLTheme cooldownRedColor];
            btn.borderColor = [FLTheme cooldownRedBorderColor];
            btn.titleColor = [FLTheme contrastingTextColorForColor:btn.bgColor];
        } else if (sel && btn.tag == 0) {
            btn.bgColor = [FLTheme presetOffSelectedBgColor];
            btn.borderColor = [FLTheme presetOffSelectedBorderColor];
            btn.titleColor = [FLTheme presetOffSelectedTextColor];
        } else if (sel) {
            btn.bgColor = [FLTheme accentBlueColor];
            btn.borderColor = [FLTheme accentBlueBorderColor];
            btn.titleColor = [FLTheme accentTextOnFillColor];
        } else {
            btn.bgColor = [FLTheme presetOffBgColor];
            btn.borderColor = [FLTheme presetOffBorderColor];
            btn.titleColor = [FLTheme presetOffTextColor];
        }
        [btn applyStyle];
    }
}

- (void)applyTheme {
    [self refreshAppearance];
}

@end

// ---- FLDropView ----

@implementation FLDropView
- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        self.wantsLayer = YES;
        [self registerForDraggedTypes:@[NSPasteboardTypeFileURL]];
    }
    return self;
}
- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)sender {
    (void)sender;
    self.draggingOver = YES;
    self.layer.borderWidth = 2.0;
    self.layer.borderColor = [[FLTheme accentGreenColor] colorWithAlphaComponent:0.85].CGColor;
    return NSDragOperationCopy;
}
- (void)draggingExited:(id<NSDraggingInfo>)sender {
    (void)sender;
    self.draggingOver = NO;
    self.layer.borderWidth = 0.0;
}
- (BOOL)performDragOperation:(id<NSDraggingInfo>)sender {
    self.draggingOver = NO;
    self.layer.borderWidth = 0.0;
    NSPasteboard *pb = [sender draggingPasteboard];
    NSArray<NSURL *> *urls = [pb readObjectsForClasses:@[[NSURL class]]
                                               options:@{NSPasteboardURLReadingFileURLsOnlyKey: @YES}];
    if (urls.count > 0 && self.onDropURLs) {
        self.onDropURLs(urls);
        return YES;
    }
    return NO;
}
@end

// ---- FLCooldownManager ----

@interface FLCooldownManager ()
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSTimer *> *timers;
@end

@implementation FLCooldownManager

- (instancetype)init {
    self = [super init];
    if (self) {
        _timers = [NSMutableDictionary dictionary];
    }
    return self;
}

- (void)dealloc {
    [self cancelAll];
}

- (BOOL)isKeyInCooldown:(NSString *)key {
    return (self.timers[key] != nil);
}

- (void)startCooldownForKey:(NSString *)key
                    onStart:(void (^)(void))onStart
                      onEnd:(void (^)(void))onEnd {
    NSTimer *existing = self.timers[key];
    if (existing) [existing invalidate];

    if (onStart) onStart();

    __weak typeof(self) weakSelf = self;
    NSTimer *t = [NSTimer scheduledTimerWithTimeInterval:2.0
                                                 repeats:NO
                                                   block:^(NSTimer *timer) {
        (void)timer;
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        [s.timers removeObjectForKey:key];
        if (onEnd) onEnd();
    }];
    self.timers[key] = t;
}

- (void)cancelAll {
    for (NSTimer *t in [self.timers allValues]) {
        [t invalidate];
    }
    [self.timers removeAllObjects];
}

@end
