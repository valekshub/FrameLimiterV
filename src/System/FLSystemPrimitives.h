#import <Foundation/Foundation.h>
#include <stdint.h>

NS_ASSUME_NONNULL_BEGIN

/// Computes 64-bit FNV-1a hash matching wrapper.c.
uint64_t fl_fnv1a_64(const char * _Nullable s);

/// Returns 16-char lowercase hex FNV-1a hash for standardized app bundle path.
NSString *fl_config_hash(NSString *appPath);

/// Runs an external binary synchronously and returns combined stdout+stderr output.
NSString *fl_run_cmd(NSString *launchPath,
                     NSArray<NSString *> *args,
                     NSDictionary<NSString *, NSString *> * _Nullable extraEnv,
                     int * _Nullable outStatus);

/// Returns YES if running on native Apple Silicon (arm64).
BOOL fl_is_apple_silicon(void);

/// Returns the hardware chip brand string (e.g., "Apple M1", "Apple M4").
NSString *fl_chip_marketing_name(void);

NS_ASSUME_NONNULL_END
