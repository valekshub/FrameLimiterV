#import "FLHotkeyService.h"
#import "FLModels.h"
#import <ApplicationServices/ApplicationServices.h>
#import <Carbon/Carbon.h>
#import <QuartzCore/QuartzCore.h>

NSString *fl_keycode_name(uint16_t kc, NSString *charsIgnoringModifiers) {
    switch (kc) {
        case 0: return @"A";   case 1: return @"S";   case 2: return @"D";   case 3: return @"F";
        case 4: return @"H";   case 5: return @"G";   case 6: return @"Z";   case 7: return @"X";
        case 8: return @"C";   case 9: return @"V";   case 11: return @"B";  case 12: return @"Q";
        case 13: return @"W";  case 14: return @"E";  case 15: return @"R";  case 16: return @"Y";
        case 17: return @"T";  case 18: return @"1";  case 19: return @"2";  case 20: return @"3";
        case 21: return @"4";  case 22: return @"6";  case 23: return @"5";  case 24: return @"=";
        case 25: return @"9";  case 26: return @"7";  case 27: return @"-";  case 28: return @"8";
        case 29: return @"0";  case 30: return @"]";  case 31: return @"O";  case 32: return @"U";
        case 33: return @"[";  case 34: return @"I";  case 35: return @"P";  case 36: return @"↩";
        case 37: return @"L";  case 38: return @"J";  case 39: return @"'";  case 40: return @"K";
        case 41: return @";";  case 42: return @"\\"; case 43: return @",";  case 44: return @"/";
        case 45: return @"N";  case 46: return @"M";  case 47: return @".";  case 48: return @"⇥";
        case 49: return @"Space"; case 50: return @"`"; case 51: return @"⌫"; case 53: return @"⎋";
        case 65: return @"Num."; case 67: return @"Num*"; case 69: return @"Num+";
        case 75: return @"Num/"; case 76: return @"⌤";   case 78: return @"Num-";
        case 81: return @"Num="; case 82: return @"Num0"; case 83: return @"Num1";
        case 84: return @"Num2"; case 85: return @"Num3"; case 86: return @"Num4";
        case 87: return @"Num5"; case 88: return @"Num6"; case 89: return @"Num7";
        case 91: return @"Num8"; case 92: return @"Num9";
        case 96: return @"F5";   case 97: return @"F6";   case 98: return @"F7";   case 99: return @"F3";
        case 100: return @"F8";  case 101: return @"F9";  case 103: return @"F11"; case 105: return @"F13";
        case 107: return @"F14"; case 109: return @"F10"; case 111: return @"F12"; case 113: return @"F15";
        case 115: return @"↖";   case 116: return @"⇞";   case 117: return @"⌦";   case 118: return @"F4";
        case 119: return @"↘";   case 120: return @"F2";  case 121: return @"⇟";   case 122: return @"F1";
        case 123: return @"←";   case 124: return @"→";   case 125: return @"↓";   case 126: return @"↑";
        default: break;
    }

    if (charsIgnoringModifiers.length > 0) {
        NSString *trimmed = [charsIgnoringModifiers stringByTrimmingCharactersInSet:[NSCharacterSet controlCharacterSet]];
        if (trimmed.length > 0) {
            return [trimmed uppercaseString];
        }
    }
    return [NSString stringWithFormat:@"#%u", kc];
}

NSArray<NSString *> *fl_hotkey_keycap_tokens(uint16_t keyCode, NSUInteger modifiers) {
    NSMutableArray<NSString *> *tokens = [NSMutableArray array];
    if (modifiers & NSEventModifierFlagControl) [tokens addObject:@"⌃"];
    if (modifiers & NSEventModifierFlagOption)  [tokens addObject:@"⌥"];
    if (modifiers & NSEventModifierFlagShift)   [tokens addObject:@"⇧"];
    if (modifiers & NSEventModifierFlagCommand) [tokens addObject:@"⌘"];
    [tokens addObject:fl_keycode_name(keyCode, nil)];
    return tokens;
}

NSString *fl_hotkey_display_string(uint16_t keyCode, NSUInteger modifiers) {
    return [[fl_hotkey_keycap_tokens(keyCode, modifiers) componentsJoinedByString:@""] copy];
}

static const OSType kFLHotKeySignature = 'FRLM';
static const CFTimeInterval kFLHotkeyDebounceSeconds = 0.28;

static UInt32 fl_carbon_modifiers(NSUInteger flags) {
    UInt32 out = 0;
    if (flags & NSEventModifierFlagCommand) out |= cmdKey;
    if (flags & NSEventModifierFlagOption)  out |= optionKey;
    if (flags & NSEventModifierFlagControl) out |= controlKey;
    if (flags & NSEventModifierFlagShift)   out |= shiftKey;
    return out;
}

@interface FLHotkeyService ()
@property (nonatomic, strong) id globalMonitor;
@property (nonatomic, strong) id localMonitor;
@property (nonatomic, assign) EventHandlerRef carbonHandler;
@property (nonatomic, strong) NSMutableArray<NSValue *> *carbonHotKeyRefs;
@property (nonatomic, strong) NSMutableDictionary<NSNumber *, FLHotkeyBinding *> *carbonBindingsById;
@property (nonatomic, copy) NSArray<FLHotkeyBinding *> *activeBindings;
@property (nonatomic, copy) NSArray<FLHotkeyBinding *> *fallbackBindings;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSNumber *> *lastFireTimes;
@property (nonatomic, copy, nullable, readwrite) NSString *registrationWarning;
- (void)handleCarbonHotKeyId:(UInt32)hotKeyId;
@end

static OSStatus fl_carbon_hotkey_handler(EventHandlerCallRef nextHandler, EventRef event, void *userData) {
    (void)nextHandler;
    FLHotkeyService *svc = (__bridge FLHotkeyService *)userData;
    if (!svc) return eventNotHandledErr;

    EventHotKeyID hkID;
    OSStatus err = GetEventParameter(event, kEventParamDirectObject, typeEventHotKeyID,
                                     NULL, sizeof(hkID), NULL, &hkID);
    if (err != noErr || hkID.signature != kFLHotKeySignature) {
        return eventNotHandledErr;
    }
    [svc handleCarbonHotKeyId:hkID.id];
    return noErr;
}

@implementation FLHotkeyService

- (instancetype)init {
    self = [super init];
    if (self) {
        _lastFireTimes = [NSMutableDictionary dictionary];
        _carbonHotKeyRefs = [NSMutableArray array];
        _carbonBindingsById = [NSMutableDictionary dictionary];
        _activeBindings = @[];
        _fallbackBindings = @[];
    }
    return self;
}

- (void)dealloc {
    [self stop];
}

- (BOOL)isAccessibilityTrusted {
    return AXIsProcessTrusted();
}

- (BOOL)isHotkeyReady {
    return (self.carbonHotKeyRefs.count > 0 || self.globalMonitor != nil || self.localMonitor != nil);
}

- (void)stop {
    for (NSValue *val in self.carbonHotKeyRefs) {
        EventHotKeyRef ref = (EventHotKeyRef)[val pointerValue];
        if (ref) UnregisterEventHotKey(ref);
    }
    [self.carbonHotKeyRefs removeAllObjects];
    [self.carbonBindingsById removeAllObjects];

    if (self.carbonHandler) {
        RemoveEventHandler(self.carbonHandler);
        self.carbonHandler = NULL;
    }
    if (self.globalMonitor) {
        [NSEvent removeMonitor:self.globalMonitor];
        self.globalMonitor = nil;
    }
    if (self.localMonitor) {
        [NSEvent removeMonitor:self.localMonitor];
        self.localMonitor = nil;
    }
    self.fallbackBindings = @[];
}

- (void)fireBindingWithDebounce:(FLHotkeyBinding *)binding {
    if (!binding || !binding.enabled) return;
    CFTimeInterval now = CACurrentMediaTime();
    NSString *key = binding.bindingId ?: @"default";
    NSNumber *prev = self.lastFireTimes[key];
    if (prev && (now - prev.doubleValue) < kFLHotkeyDebounceSeconds) return;
    self.lastFireTimes[key] = @(now);

    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        __strong typeof(weakSelf) s = weakSelf;
        if (s && s.onBindingTriggered) {
            s.onBindingTriggered(binding);
        }
    });
}

- (void)handleCarbonHotKeyId:(UInt32)hotKeyId {
    FLHotkeyBinding *binding = self.carbonBindingsById[@(hotKeyId)];
    if (binding) {
        [self fireBindingWithDebounce:binding];
    }
}

- (void)installFallbackMonitorsForBindings:(NSArray<FLHotkeyBinding *> *)bindings {
    if (bindings.count == 0) return;
    self.fallbackBindings = bindings;

    __weak typeof(self) weakSelf = self;
    BOOL (^matchAndFire)(NSEvent *) = ^BOOL(NSEvent *event) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s || event.isARepeat) return NO;
        NSUInteger mask = (NSEventModifierFlagCommand | NSEventModifierFlagOption |
                           NSEventModifierFlagControl | NSEventModifierFlagShift);
        NSUInteger mods = event.modifierFlags & mask;
        for (FLHotkeyBinding *b in s.fallbackBindings) {
            if (!b.enabled) continue;
            if (event.keyCode == b.keyCode && mods == b.modifiers) {
                [s fireBindingWithDebounce:b];
                return YES;
            }
        }
        return NO;
    };

    self.localMonitor = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown
                                                              handler:^NSEvent *(NSEvent *event) {
        return matchAndFire(event) ? nil : event;
    }];

    if ([self isAccessibilityTrusted]) {
        self.globalMonitor = [NSEvent addGlobalMonitorForEventsMatchingMask:NSEventMaskKeyDown
                                                                    handler:^(NSEvent *event) {
            matchAndFire(event);
        }];
    }
}

- (void)configureBindings:(NSArray<FLHotkeyBinding *> *)bindings enabled:(BOOL)enabled {
    [self stop];
    self.registrationWarning = nil;
    self.activeBindings = bindings ?: @[];
    if (!enabled || self.activeBindings.count == 0) return;

    EventTypeSpec eventSpec = { kEventClassKeyboard, kEventHotKeyPressed };
    OSStatus handlerErr = InstallApplicationEventHandler(NewEventHandlerUPP(fl_carbon_hotkey_handler),
                                                       1,
                                                       &eventSpec,
                                                       (__bridge void *)self,
                                                       &_carbonHandler);

    NSMutableArray<FLHotkeyBinding *> *failedBindings = [NSMutableArray array];
    UInt32 nextId = 1;

    for (FLHotkeyBinding *binding in self.activeBindings) {
        if (!binding.enabled) continue;
        if (handlerErr != noErr) {
            [failedBindings addObject:binding];
            continue;
        }
        EventHotKeyID hkID;
        hkID.signature = kFLHotKeySignature;
        hkID.id = nextId;

        EventHotKeyRef hkRef = NULL;
        OSStatus regErr = RegisterEventHotKey((UInt32)binding.keyCode,
                                              fl_carbon_modifiers(binding.modifiers),
                                              hkID,
                                              GetApplicationEventTarget(),
                                              0,
                                              &hkRef);
        if (regErr == noErr && hkRef != NULL) {
            [self.carbonHotKeyRefs addObject:[NSValue valueWithPointer:hkRef]];
            self.carbonBindingsById[@(nextId)] = binding;
            nextId++;
        } else {
            [failedBindings addObject:binding];
        }
    }

    if (failedBindings.count > 0) {
        [self installFallbackMonitorsForBindings:failedBindings];
        if (![self isAccessibilityTrusted]) {
            self.registrationWarning = @"Esta combinación puede estar reservada por macOS; probá otra o concedé Accesibilidad.";
        }
    }
}

@end
