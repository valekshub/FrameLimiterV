#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Supported UI languages for FrameLimiterV ("en" or "es").
@interface FLLocalizer : NSObject

+ (NSString *)currentLanguage;
+ (void)setCurrentLanguage:(NSString *)language;
+ (BOOL)isSpanish;

+ (NSString *)stringForKey:(NSString *)key;

@end

/// Convenience lookup macro for localized strings.
static inline NSString *FLLoc(NSString *key) {
    return [FLLocalizer stringForKey:key];
}

NS_ASSUME_NONNULL_END
