#import "FLHotkeyRecorderField.h"
#import "FLHotkeyService.h"
#import "FLTheme.h"
#import "FLLocalizer.h"
#import <QuartzCore/QuartzCore.h>

@interface FLKeycapView : NSView
@end

@implementation FLKeycapView
- (void)layout {
    [super layout];
    CGPathRef p = CGPathCreateWithRoundedRect(self.bounds, 8.0, 8.0, NULL);
    self.layer.shadowPath = p;
    CGPathRelease(p);
}
@end

@interface FLHotkeyRecorderField ()
@property (nonatomic, strong) id localMonitor;
@property (nonatomic, strong) NSStackView *keycapStack;
@property (nonatomic, strong) NSTextField *recordingPrompt;
@end

@implementation FLHotkeyRecorderField

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        self.wantsLayer = YES;
        self.layer.cornerRadius = 10.0;
        _keyCode = 37;
        _modifiers = (NSEventModifierFlagOption | NSEventModifierFlagCommand);

        _keycapStack = [[NSStackView alloc] init];
        _keycapStack.translatesAutoresizingMaskIntoConstraints = NO;
        _keycapStack.orientation = NSUserInterfaceLayoutOrientationHorizontal;
        _keycapStack.alignment = NSLayoutAttributeCenterY;
        _keycapStack.spacing = 6.0;
        [self addSubview:_keycapStack];

        _recordingPrompt = [NSTextField labelWithString:FLLoc(@"hk.rec_prompt")];
        _recordingPrompt.translatesAutoresizingMaskIntoConstraints = NO;
        _recordingPrompt.font = [NSFont monospacedSystemFontOfSize:13 weight:NSFontWeightSemibold];
        _recordingPrompt.textColor = [FLTheme accentBlueColor];
        _recordingPrompt.alignment = NSTextAlignmentCenter;
        _recordingPrompt.hidden = YES;
        [self addSubview:_recordingPrompt];

        [NSLayoutConstraint activateConstraints:@[
            [_keycapStack.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
            [_keycapStack.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            [_recordingPrompt.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
            [_recordingPrompt.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            [self.heightAnchor constraintGreaterThanOrEqualToConstant:44]
        ]];

        NSClickGestureRecognizer *click = [[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                                    action:@selector(toggleRecording:)];
        [self addGestureRecognizer:click];

        [self refreshDisplay];
    }
    return self;
}

- (void)dealloc {
    [self stopRecording];
}

- (void)toggleRecording:(id)sender {
    (void)sender;
    if (self.recording) {
        [self stopRecording];
    } else {
        [self startRecording];
    }
}

- (void)startRecording {
    if (self.recording) return;
    self.recording = YES;
    if (self.onRecordingChanged) self.onRecordingChanged(YES);
    [self refreshDisplay];
    __weak typeof(self) weakSelf = self;
    self.localMonitor = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown
                                                              handler:^NSEvent *(NSEvent *event) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s || !s.recording) return event;
        if (event.isARepeat) return nil;

        uint16_t kc = event.keyCode;
        if (kc == 53) { // Esc cancels recording
            [s stopRecording];
            return nil;
        }

        NSUInteger mods = event.modifierFlags & (NSEventModifierFlagCommand |
                                                 NSEventModifierFlagOption |
                                                 NSEventModifierFlagControl |
                                                 NSEventModifierFlagShift);
        BOOL hasPrimaryMod = (mods & (NSEventModifierFlagCommand | NSEventModifierFlagOption | NSEventModifierFlagControl)) != 0;
        if (!hasPrimaryMod) {
            if (s.onConflict) s.onConflict(FLLoc(@"hk.rec_need_mod"));
            return nil;
        }

        BOOL onlyCmd = (mods == NSEventModifierFlagCommand);
        if (onlyCmd && (kc == 12 || kc == 13 || kc == 4 || kc == 48 || kc == 49)) {
            if (s.onConflict) s.onConflict(FLLoc(@"hk.rec_reserved"));
            return nil;
        }

        s.keyCode = kc;
        s.modifiers = mods;
        [s stopRecording];
        if (s.onHotkeyChanged) s.onHotkeyChanged(kc, mods);
        return nil;
    }];
}

- (void)stopRecording {
    BOOL wasRecording = self.recording;
    self.recording = NO;
    if (self.localMonitor) {
        [NSEvent removeMonitor:self.localMonitor];
        self.localMonitor = nil;
    }
    [self refreshDisplay];
    if (wasRecording && self.onRecordingChanged) {
        self.onRecordingChanged(NO);
    }
}

- (NSView *)makeKeycapViewWithText:(NSString *)text {
    FLKeycapView *cap = [[FLKeycapView alloc] init];
    cap.translatesAutoresizingMaskIntoConstraints = NO;
    cap.wantsLayer = YES;
    cap.layer.cornerRadius = 8.0;
    cap.layer.backgroundColor = [FLTheme keycapBgColor].CGColor;
    cap.layer.borderWidth = 1.0;
    cap.layer.borderColor = [FLTheme keycapBorderColor].CGColor;
    cap.layer.shadowColor = [NSColor blackColor].CGColor;
    cap.layer.shadowOpacity = [FLTheme isDarkTheme] ? 0.35f : 0.12f;
    cap.layer.shadowOffset = CGSizeMake(0, -1.5);
    cap.layer.shadowRadius = 2.0;

    NSTextField *lbl = [NSTextField labelWithString:text];
    lbl.translatesAutoresizingMaskIntoConstraints = NO;
    lbl.font = [NSFont systemFontOfSize:16 weight:NSFontWeightMedium];
    lbl.textColor = [FLTheme textPrimaryColor];
    lbl.alignment = NSTextAlignmentCenter;
    [cap addSubview:lbl];

    CGFloat minW = (text.length > 2) ? 60.0 : 42.0;
    [NSLayoutConstraint activateConstraints:@[
        [cap.heightAnchor constraintEqualToConstant:40],
        [cap.widthAnchor constraintGreaterThanOrEqualToConstant:minW],
        [lbl.centerXAnchor constraintEqualToAnchor:cap.centerXAnchor],
        [lbl.centerYAnchor constraintEqualToAnchor:cap.centerYAnchor],
        [lbl.leadingAnchor constraintGreaterThanOrEqualToAnchor:cap.leadingAnchor constant:10],
        [lbl.trailingAnchor constraintLessThanOrEqualToAnchor:cap.trailingAnchor constant:-10]
    ]];
    return cap;
}

- (void)applyTheme {
    [self refreshDisplay];
}

- (void)refreshDisplay {
    for (NSView *sub in [self.keycapStack.arrangedSubviews copy]) {
        [self.keycapStack removeArrangedSubview:sub];
        [sub removeFromSuperview];
    }

    self.recordingPrompt.textColor = [FLTheme accentBlueColor];

    if (self.recording) {
        self.keycapStack.hidden = YES;
        self.recordingPrompt.hidden = NO;
        self.layer.backgroundColor = [FLTheme hotkeyRecordingBgColor].CGColor;
        self.layer.borderWidth = 1.5;
        self.layer.borderColor = [FLTheme accentBlueColor].CGColor;
        return;
    }

    self.recordingPrompt.hidden = YES;
    self.keycapStack.hidden = NO;
    self.layer.backgroundColor = [NSColor clearColor].CGColor;
    self.layer.borderWidth = 0.0;

    NSArray<NSString *> *tokens = fl_hotkey_keycap_tokens(self.keyCode, self.modifiers);
    for (NSUInteger i = 0; i < tokens.count; i++) {
        if (i > 0) {
            NSTextField *plus = [NSTextField labelWithString:@"+"];
            plus.font = [NSFont systemFontOfSize:14 weight:NSFontWeightMedium];
            plus.textColor = [FLTheme textMutedColor];
            [self.keycapStack addArrangedSubview:plus];
        }
        [self.keycapStack addArrangedSubview:[self makeKeycapViewWithText:tokens[i]]];
    }
}

@end
