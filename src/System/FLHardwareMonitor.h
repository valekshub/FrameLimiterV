#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Observes Apple Silicon power source (IOKit) and thermal pressure (NSProcessInfo).
@interface FLHardwareMonitor : NSObject

@property (nonatomic, assign, readonly) BOOL onBattery;
@property (nonatomic, assign, readonly) NSInteger batteryPercentage; // -1 if unavailable
@property (nonatomic, assign, readonly) NSProcessInfoThermalState thermalState;

@property (nonatomic, copy, nullable) void (^onPowerChanged)(BOOL onBattery, NSInteger percentage);
@property (nonatomic, copy, nullable) void (^onThermalChanged)(NSProcessInfoThermalState state);

- (void)startMonitoring;
- (void)stopMonitoring;
- (void)refreshNow;

- (NSString *)powerStatusDescription;
- (NSString *)thermalStatusDescription;

@end

NS_ASSUME_NONNULL_END
