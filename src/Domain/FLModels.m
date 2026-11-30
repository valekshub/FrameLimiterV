#import "FLModels.h"
#import "FLBundleInspector.h"
#import "FLLocalizer.h"
#import <AppKit/NSEvent.h>

NSString *fl_fps_label(NSInteger fps) {
    return (fps <= 0) ? @"Off" : [NSString stringWithFormat:@"%ld", (long)fps];
}

@implementation FLGameEntry

- (instancetype)init {
    self = [super init];
    if (self) {
        _appPath = @"";
        _name = @"";
        _steamAppId = @"";
        _api = @"Metal";
        _arch = @"arm64";
        _signStatus = @"ok";
        _fpsPreset = 60;
        _customFps = @"";
        _bgLimitEnabled = YES;
        _bgFps = 10;
        _batteryFps = 0;
        _metalHud = NO;
        _useCustomHotkeyPair = NO;
        _hotkeyFpsA = 60;
        _hotkeyFpsB = 30;
    }
    return self;
}

- (NSInteger)effectiveFps {
    if (self.fpsPreset == -1 && self.customFps.length > 0) {
        NSInteger v = [self.customFps integerValue];
        if (v > 0 && v <= 1000) return v;
    }
    return MAX(0, self.fpsPreset);
}

- (NSInteger)effectiveBgFps {
    if (!self.bgLimitEnabled) return 0;
    if (self.bgFps == 1 || self.bgFps == 5 || self.bgFps == 10) return self.bgFps;
    return 10;
}

- (void)applyInspectionResult:(FLBundleInspectionResult *)res isNewEntry:(BOOL)isNewEntry {
    self.appPath = res.appPath;
    if (res.missingOnDisk) {
        self.missingOnDisk = YES;
        self.wrapperPresent = NO;
        self.outdated = NO;
        return;
    }
    self.missingOnDisk = NO;
    if (self.steamAppId.length == 0 && res.steamAppId.length > 0) {
        self.steamAppId = res.steamAppId;
    }
    if (isNewEntry && res.name.length > 0) {
        self.name = res.name;
    }
    self.wrapperPresent = res.wrapperPresent;
    if (isNewEntry) {
        self.enabled = res.wrapperPresent;
        self.outdated = NO;
    } else {
        self.outdated = (self.enabled && !res.wrapperPresent);
    }
    if (res.validMachO) {
        self.arch = res.arch;
        self.api = res.api;
        self.signStatus = res.signStatus;
    }
}

- (NSDictionary *)toDictionary {
    return @{
        @"appPath": self.appPath ?: @"",
        @"name": self.name ?: @"",
        @"steamAppId": self.steamAppId ?: @"",
        @"api": self.api ?: @"Metal",
        @"arch": self.arch ?: @"arm64",
        @"signStatus": self.signStatus ?: @"ok",
        @"enabled": @(self.enabled),
        @"fpsPreset": @(self.fpsPreset),
        @"customFps": self.customFps ?: @"",
        @"bgLimitEnabled": @(self.bgLimitEnabled),
        @"bgFps": @(self.bgFps),
        @"batteryFps": @(self.batteryFps),
        @"metalHud": @(self.metalHud),
        @"useCustomHotkeyPair": @(self.useCustomHotkeyPair),
        @"hotkeyFpsA": @(self.hotkeyFpsA),
        @"hotkeyFpsB": @(self.hotkeyFpsB)
    };
}

+ (instancetype)fromDictionary:(NSDictionary *)d {
    FLGameEntry *g = [[FLGameEntry alloc] init];
    g.appPath = d[@"appPath"] ?: @"";
    g.name = d[@"name"] ?: [[g.appPath lastPathComponent] stringByDeletingPathExtension];
    g.steamAppId = d[@"steamAppId"] ?: @"";
    g.api = d[@"api"] ?: @"Metal";
    g.arch = d[@"arch"] ?: @"arm64";
    g.signStatus = d[@"signStatus"] ?: @"ok";
    g.enabled = [d[@"enabled"] boolValue];
    g.wrapperPresent = g.enabled; // Provisional until async disk check completes
    g.fpsPreset = d[@"fpsPreset"] ? [d[@"fpsPreset"] integerValue] : 60;
    g.customFps = d[@"customFps"] ?: @"";
    g.bgLimitEnabled = d[@"bgLimitEnabled"] ? [d[@"bgLimitEnabled"] boolValue] : YES;
    g.bgFps = d[@"bgFps"] ? [d[@"bgFps"] integerValue] : 10;
    if (g.bgFps != 1 && g.bgFps != 5 && g.bgFps != 10) g.bgFps = 10;
    g.batteryFps = d[@"batteryFps"] ? [d[@"batteryFps"] integerValue] : 0;
    g.metalHud = [d[@"metalHud"] boolValue];
    g.useCustomHotkeyPair = [d[@"useCustomHotkeyPair"] boolValue];
    g.hotkeyFpsA = d[@"hotkeyFpsA"] ? [d[@"hotkeyFpsA"] integerValue] : 60;
    g.hotkeyFpsB = d[@"hotkeyFpsB"] ? [d[@"hotkeyFpsB"] integerValue] : 30;
    return g;
}

@end

@implementation FLLiveStatus

- (int)effectiveDisplayFps {
    int rounded = (int)llround(self.measuredFps);
    if (self.background && self.targetFps > 0 &&
        (self.measuredFps <= 0.5 || rounded > self.targetFps + 2)) {
        return self.targetFps;
    }
    return rounded;
}

@end

@implementation FLHotkeyBinding

+ (instancetype)defaultFpsBinding {
    FLHotkeyBinding *b = [[FLHotkeyBinding alloc] init];
    b.bindingId = @"fps_toggle";
    b.title = @"Atajo rápido de FPS";
    b.enabled = YES;
    b.keyCode = 37; // 'L'
    b.modifiers = (NSEventModifierFlagOption | NSEventModifierFlagCommand);
    b.mode = @"toggle";
    b.fpsA = 60;
    b.fpsB = 30;
    b.cyclePresets = @[@60, @30, @20, @0];
    return b;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _bindingId = @"fps_toggle";
        _title = @"Atajo rápido de FPS";
        _enabled = YES;
        _keyCode = 37;
        _modifiers = (NSEventModifierFlagOption | NSEventModifierFlagCommand);
        _mode = @"toggle";
        _fpsA = 60;
        _fpsB = 30;
        _cyclePresets = @[@60, @30, @20, @0];
    }
    return self;
}

- (void)resetKeyToDefault {
    self.keyCode = 37;
    self.modifiers = (NSEventModifierFlagOption | NSEventModifierFlagCommand);
}

- (NSDictionary *)toDictionary {
    return @{
        @"bindingId": self.bindingId ?: @"fps_toggle",
        @"title": self.title ?: @"Atajo rápido de FPS",
        @"enabled": @(self.enabled),
        @"keyCode": @(self.keyCode),
        @"modifiers": @(self.modifiers),
        @"mode": self.mode ?: @"toggle",
        @"fpsA": @(self.fpsA),
        @"fpsB": @(self.fpsB),
        @"cyclePresets": self.cyclePresets ?: @[@60, @30, @20, @0]
    };
}

+ (instancetype)fromDictionary:(NSDictionary *)d {
    FLHotkeyBinding *b = [FLHotkeyBinding defaultFpsBinding];
    if (d[@"bindingId"]) b.bindingId = d[@"bindingId"];
    if (d[@"title"]) b.title = d[@"title"];
    if (d[@"enabled"]) b.enabled = [d[@"enabled"] boolValue];
    if (d[@"keyCode"]) b.keyCode = (uint16_t)[d[@"keyCode"] unsignedIntValue];
    if (d[@"modifiers"]) b.modifiers = [d[@"modifiers"] unsignedIntegerValue];
    if (d[@"mode"]) b.mode = d[@"mode"];
    if (d[@"fpsA"]) b.fpsA = [d[@"fpsA"] integerValue];
    if (d[@"fpsB"]) b.fpsB = [d[@"fpsB"] integerValue];
    if ([d[@"cyclePresets"] isKindOfClass:[NSArray class]] && [(NSArray *)d[@"cyclePresets"] count] > 0) {
        b.cyclePresets = d[@"cyclePresets"];
    }
    return b;
}

@end

@implementation FLAppSettings

- (instancetype)init {
    self = [super init];
    if (self) {
        _globalHotkeyEnabled = NO;
        _hotkeyKeyCode = 37;
        _hotkeyModifiers = (NSEventModifierFlagOption | NSEventModifierFlagCommand);
        _hotkeyMode = @"toggle";
        _globalFpsA = 60;
        _globalFpsB = 30;
        _hotkeyBindings = [NSMutableArray arrayWithObject:[FLHotkeyBinding defaultFpsBinding]];
        _autoPowerProfileEnabled = NO;
        _thermalGuardEnabled = NO;
        _themeId = @"obsidiana";
        _language = @"";
    }
    return self;
}

- (FLHotkeyBinding *)primaryHotkeyBinding {
    for (FLHotkeyBinding *b in self.hotkeyBindings) {
        if ([b.bindingId isEqualToString:@"fps_toggle"]) return b;
    }
    FLHotkeyBinding *b = [FLHotkeyBinding defaultFpsBinding];
    [self.hotkeyBindings insertObject:b atIndex:0];
    return b;
}

- (void)syncPrimaryBindingFromFlatProperties {
    FLHotkeyBinding *b = [self primaryHotkeyBinding];
    b.keyCode = self.hotkeyKeyCode;
    b.modifiers = self.hotkeyModifiers;
    b.mode = self.hotkeyMode ?: @"toggle";
    b.fpsA = self.globalFpsA;
    b.fpsB = self.globalFpsB;
}

- (void)syncFlatPropertiesFromPrimaryBinding {
    FLHotkeyBinding *b = [self primaryHotkeyBinding];
    self.hotkeyKeyCode = b.keyCode;
    self.hotkeyModifiers = b.modifiers;
    self.hotkeyMode = b.mode ?: @"toggle";
    self.globalFpsA = b.fpsA;
    self.globalFpsB = b.fpsB;
}

- (void)resetHotkeyToDefault {
    self.hotkeyKeyCode = 37;
    self.hotkeyModifiers = (NSEventModifierFlagOption | NSEventModifierFlagCommand);
    [self syncPrimaryBindingFromFlatProperties];
}

- (NSDictionary *)toDictionary {
    [self syncPrimaryBindingFromFlatProperties];
    NSMutableArray *bindingsArr = [NSMutableArray arrayWithCapacity:self.hotkeyBindings.count];
    for (FLHotkeyBinding *b in self.hotkeyBindings) {
        [bindingsArr addObject:[b toDictionary]];
    }
    return @{
        @"globalHotkeyEnabled": @(self.globalHotkeyEnabled),
        @"hotkeyKeyCode": @(self.hotkeyKeyCode),
        @"hotkeyModifiers": @(self.hotkeyModifiers),
        @"hotkeyMode": self.hotkeyMode ?: @"toggle",
        @"globalFpsA": @(self.globalFpsA),
        @"globalFpsB": @(self.globalFpsB),
        @"hotkeyBindings": bindingsArr,
        @"autoPowerProfileEnabled": @(self.autoPowerProfileEnabled),
        @"thermalGuardEnabled": @(self.thermalGuardEnabled),
        @"themeId": self.themeId.length > 0 ? self.themeId : @"obsidiana",
        @"language": self.language ?: @""
    };
}

+ (instancetype)fromDictionary:(NSDictionary *)d {
    FLAppSettings *s = [[FLAppSettings alloc] init];
    s.globalHotkeyEnabled = [d[@"globalHotkeyEnabled"] boolValue];
    if (d[@"hotkeyKeyCode"]) s.hotkeyKeyCode = (uint16_t)[d[@"hotkeyKeyCode"] unsignedIntValue];
    if (d[@"hotkeyModifiers"]) s.hotkeyModifiers = [d[@"hotkeyModifiers"] unsignedIntegerValue];
    s.hotkeyMode = d[@"hotkeyMode"] ?: @"toggle";
    if (d[@"globalFpsA"]) s.globalFpsA = [d[@"globalFpsA"] integerValue];
    if (d[@"globalFpsB"]) s.globalFpsB = [d[@"globalFpsB"] integerValue];

    if ([d[@"hotkeyBindings"] isKindOfClass:[NSArray class]]) {
        [s.hotkeyBindings removeAllObjects];
        for (id item in (NSArray *)d[@"hotkeyBindings"]) {
            if ([item isKindOfClass:[NSDictionary class]]) {
                [s.hotkeyBindings addObject:[FLHotkeyBinding fromDictionary:item]];
            }
        }
        if (s.hotkeyBindings.count == 0) {
            [s.hotkeyBindings addObject:[FLHotkeyBinding defaultFpsBinding]];
        }
        [s syncFlatPropertiesFromPrimaryBinding];
    } else {
        [s syncPrimaryBindingFromFlatProperties];
    }

    s.autoPowerProfileEnabled = [d[@"autoPowerProfileEnabled"] boolValue];
    s.thermalGuardEnabled = [d[@"thermalGuardEnabled"] boolValue];
    if ([d[@"themeId"] isKindOfClass:[NSString class]] && ((NSString *)d[@"themeId"]).length > 0) {
        s.themeId = d[@"themeId"];
    }
    if ([d[@"language"] isKindOfClass:[NSString class]]) {
        NSString *lang = [((NSString *)d[@"language"]) lowercaseString];
        if ([lang isEqualToString:@"en"] || [lang isEqualToString:@"es"]) {
            s.language = lang;
        }
    }
    return s;
}

@end
