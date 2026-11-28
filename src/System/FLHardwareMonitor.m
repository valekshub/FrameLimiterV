#import "FLHardwareMonitor.h"
#import "FLLocalizer.h"
#import <IOKit/ps/IOPowerSources.h>
#import <IOKit/ps/IOPSKeys.h>

@interface FLHardwareMonitor ()
@property (nonatomic, assign, readwrite) BOOL onBattery;
@property (nonatomic, assign, readwrite) NSInteger batteryPercentage;
@property (nonatomic, assign, readwrite) NSProcessInfoThermalState thermalState;
@property (nonatomic, assign) CFRunLoopSourceRef powerRunLoopSource;
@property (nonatomic, strong) id thermalObserver;
- (void)handlePowerCallback;
@end

static void fl_hw_power_callback(void *context) {
    FLHardwareMonitor *mon = (__bridge FLHardwareMonitor *)context;
    dispatch_async(dispatch_get_main_queue(), ^{
        [mon handlePowerCallback];
    });
}

@implementation FLHardwareMonitor

- (instancetype)init {
    self = [super init];
    if (self) {
        _batteryPercentage = -1;
        _thermalState = NSProcessInfoThermalStateNominal;
    }
    return self;
}

- (void)dealloc {
    [self stopMonitoring];
}

- (void)readPowerStateOnBattery:(BOOL *)outBatt percentage:(NSInteger *)outPct {
    BOOL batt = NO;
    NSInteger pct = -1;

    CFTypeRef blob = IOPSCopyPowerSourcesInfo();
    if (blob) {
        CFStringRef type = IOPSGetProvidingPowerSourceType(blob);
        batt = (type && CFEqual(type, CFSTR(kIOPSBatteryPowerValue)));

        CFArrayRef list = IOPSCopyPowerSourcesList(blob);
        if (list) {
            CFIndex count = CFArrayGetCount(list);
            for (CFIndex i = 0; i < count; i++) {
                CFTypeRef ps = CFArrayGetValueAtIndex(list, i);
                CFDictionaryRef desc = IOPSGetPowerSourceDescription(blob, ps);
                if (!desc) continue;
                NSDictionary *d = (__bridge NSDictionary *)desc;
                NSNumber *cur = d[@kIOPSCurrentCapacityKey];
                NSNumber *max = d[@kIOPSMaxCapacityKey];
                if (cur && max && max.integerValue > 0) {
                    pct = (NSInteger)llround((cur.doubleValue * 100.0) / max.doubleValue);
                    break;
                }
            }
            CFRelease(list);
        }
        CFRelease(blob);
    }

    if (outBatt) *outBatt = batt;
    if (outPct) *outPct = pct;
}

- (void)startMonitoring {
    [self stopMonitoring];

    [self refreshNow];

    self.powerRunLoopSource = IOPSNotificationCreateRunLoopSource(fl_hw_power_callback, (__bridge void *)self);
    if (self.powerRunLoopSource) {
        CFRunLoopAddSource(CFRunLoopGetMain(), self.powerRunLoopSource, kCFRunLoopDefaultMode);
    }

    __weak typeof(self) weakSelf = self;
    self.thermalObserver = [[NSNotificationCenter defaultCenter]
        addObserverForName:NSProcessInfoThermalStateDidChangeNotification
                    object:nil
                     queue:[NSOperationQueue mainQueue]
                usingBlock:^(NSNotification *n) {
        (void)n;
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        NSProcessInfoThermalState nowState = [[NSProcessInfo processInfo] thermalState];
        if (nowState != s.thermalState) {
            s.thermalState = nowState;
            if (s.onThermalChanged) s.onThermalChanged(nowState);
        }
    }];
}

- (void)stopMonitoring {
    if (self.powerRunLoopSource) {
        CFRunLoopRemoveSource(CFRunLoopGetMain(), self.powerRunLoopSource, kCFRunLoopDefaultMode);
        CFRelease(self.powerRunLoopSource);
        self.powerRunLoopSource = NULL;
    }
    if (self.thermalObserver) {
        [[NSNotificationCenter defaultCenter] removeObserver:self.thermalObserver];
        self.thermalObserver = nil;
    }
}

- (void)refreshNow {
    BOOL batt = NO;
    NSInteger pct = -1;
    [self readPowerStateOnBattery:&batt percentage:&pct];
    self.onBattery = batt;
    self.batteryPercentage = pct;
    self.thermalState = [[NSProcessInfo processInfo] thermalState];
}

- (void)handlePowerCallback {
    BOOL batt = NO;
    NSInteger pct = -1;
    [self readPowerStateOnBattery:&batt percentage:&pct];
    BOOL sourceChanged = (batt != self.onBattery);
    BOOL pctChanged = (pct != self.batteryPercentage);
    self.onBattery = batt;
    self.batteryPercentage = pct;
    if ((sourceChanged || pctChanged) && self.onPowerChanged) {
        self.onPowerChanged(batt, pct);
    }
}

- (NSString *)powerStatusDescription {
    if (self.onBattery) {
        if (self.batteryPercentage >= 0) {
            return [NSString stringWithFormat:FLLoc(@"hw.batt_pct"), (long)self.batteryPercentage];
        }
        return FLLoc(@"hw.batt");
    }
    if (self.batteryPercentage >= 0 && self.batteryPercentage < 100) {
        return [NSString stringWithFormat:FLLoc(@"hw.ac_pct"), (long)self.batteryPercentage];
    }
    return FLLoc(@"hw.ac");
}

- (NSString *)thermalStatusDescription {
    switch (self.thermalState) {
        case NSProcessInfoThermalStateNominal:  return FLLoc(@"hw.th_nom");
        case NSProcessInfoThermalStateFair:     return FLLoc(@"hw.th_fair");
        case NSProcessInfoThermalStateSerious:  return FLLoc(@"hw.th_ser");
        case NSProcessInfoThermalStateCritical: return FLLoc(@"hw.th_crit");
    }
    return FLLoc(@"hw.th_nom");
}

@end
