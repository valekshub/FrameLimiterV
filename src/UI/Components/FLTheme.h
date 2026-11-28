#import <AppKit/AppKit.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSNotificationName const FLThemeDidChangeNotification;

NSColor *fl_hex(uint32_t rgb, CGFloat alpha);

/// Views or controllers that can refresh their colors/layers when the active theme changes.
@protocol FLThemeable <NSObject>
- (void)applyTheme;
@end

/// Lightweight surface classes so cards and dividers refresh automatically on -applyTheme.
@interface FLCardView : NSView
- (void)refreshCardSurface;
@end

@interface FLDividerView : NSView
- (void)refreshDividerSurface;
@end

/// Immutable theme descriptor used both for live styling and Theme Picker previews.
@interface FLThemeDescriptor : NSObject

@property (nonatomic, copy, readonly) NSString *themeId;
@property (nonatomic, copy, readonly) NSString *displayName;
@property (nonatomic, copy, readonly) NSString *subtitle;
@property (nonatomic, assign, readonly) BOOL isDark;
@property (nonatomic, assign, readonly) BOOL isBuiltIn;
@property (nonatomic, copy, readonly, nullable) NSString *filePath;

@property (nonatomic, strong, readonly) NSColor *sidebarBackgroundColor;
@property (nonatomic, strong, readonly) NSColor *sidebarBorderColor;
@property (nonatomic, strong, readonly) NSColor *sidebarSelectedBgColor;
@property (nonatomic, strong, readonly) NSColor *canvasBackgroundColor;
@property (nonatomic, strong, readonly) NSColor *cardBackgroundColor;
@property (nonatomic, strong, readonly) NSColor *cardElevatedColor;
@property (nonatomic, strong, readonly) NSColor *cardBorderColor;
@property (nonatomic, strong, readonly) NSColor *dividerColor;
@property (nonatomic, strong, readonly) NSColor *controlBorderColor;

@property (nonatomic, strong, readonly) NSColor *textPrimaryColor;
@property (nonatomic, strong, readonly) NSColor *textSecondaryColor;
@property (nonatomic, strong, readonly) NSColor *textMutedColor;
@property (nonatomic, strong, readonly) NSColor *accentTextOnFillColor;

@property (nonatomic, strong, readonly) NSColor *accentBlueColor;
@property (nonatomic, strong, readonly) NSColor *accentBlueBorderColor;
@property (nonatomic, strong, readonly) NSColor *accentGreenColor;
@property (nonatomic, strong, readonly) NSColor *accentAmberColor;
@property (nonatomic, strong, readonly) NSColor *accentRedColor;
@property (nonatomic, strong, readonly) NSColor *cooldownRedColor;
@property (nonatomic, strong, readonly) NSColor *cooldownRedBorderColor;

@property (nonatomic, strong, readonly) NSColor *primaryButtonBgColor;
@property (nonatomic, strong, readonly) NSColor *primaryButtonTextColor;
@property (nonatomic, strong, readonly) NSColor *secondaryButtonBgColor;
@property (nonatomic, strong, readonly) NSColor *secondaryButtonBorderColor;
@property (nonatomic, strong, readonly) NSColor *secondaryButtonTextColor;

@property (nonatomic, strong, readonly) NSColor *switchOffTrackColor;
@property (nonatomic, strong, readonly) NSColor *segmentOffBezelColor;
@property (nonatomic, strong, readonly) NSColor *presetOffBgColor;
@property (nonatomic, strong, readonly) NSColor *presetOffBorderColor;
@property (nonatomic, strong, readonly) NSColor *presetOffTextColor;
@property (nonatomic, strong, readonly) NSColor *presetOffSelectedBgColor;
@property (nonatomic, strong, readonly) NSColor *presetOffSelectedBorderColor;
@property (nonatomic, strong, readonly) NSColor *presetOffSelectedTextColor;

@property (nonatomic, strong, readonly) NSColor *livePillIdleBgColor;
@property (nonatomic, strong, readonly) NSColor *livePillIdleBorderColor;
@property (nonatomic, strong, readonly) NSColor *livePillActiveBgColor;
@property (nonatomic, strong, readonly) NSColor *livePillActiveBorderColor;

@property (nonatomic, strong, readonly) NSColor *activeCardBgColor;
@property (nonatomic, strong, readonly) NSColor *activeBadgeTextColor;
@property (nonatomic, strong, readonly) NSColor *infoCardBgColor;
@property (nonatomic, strong, readonly) NSColor *mutedSelectedBorderColor;
@property (nonatomic, strong, readonly) NSColor *warningBannerBgColor;
@property (nonatomic, strong, readonly) NSColor *warningBannerBorderColor;
@property (nonatomic, strong, readonly) NSColor *errorCardBgColor;
@property (nonatomic, strong, readonly) NSColor *errorCardBorderColor;
@property (nonatomic, strong, readonly) NSColor *errorBannerBgColor;
@property (nonatomic, strong, readonly) NSColor *errorBannerTextColor;

@property (nonatomic, strong, readonly) NSColor *pillNeutralBgColor;
@property (nonatomic, strong, readonly) NSColor *pillGreenBgColor;
@property (nonatomic, strong, readonly) NSColor *pillAmberBgColor;
@property (nonatomic, strong, readonly) NSColor *pillYellowBgColor;
@property (nonatomic, strong, readonly) NSColor *pillYellowTextColor;
@property (nonatomic, strong, readonly) NSColor *pillRedBgColor;
@property (nonatomic, strong, readonly) NSColor *pillRedTextColor;

@property (nonatomic, strong, readonly) NSColor *keycapBgColor;
@property (nonatomic, strong, readonly) NSColor *keycapBorderColor;
@property (nonatomic, strong, readonly) NSColor *dashedCardBgColor;
@property (nonatomic, strong, readonly) NSColor *dashedCardBorderColor;
@property (nonatomic, strong, readonly) NSColor *hotkeyRecordingBgColor;

@end

/// Central theme registry, design tokens & reusable surface builders.
@interface FLTheme : NSObject

+ (NSArray<FLThemeDescriptor *> *)allThemes;
+ (FLThemeDescriptor *)currentTheme;
+ (nullable FLThemeDescriptor *)themeWithId:(NSString *)themeId;
+ (void)applyThemeWithId:(NSString *)themeId;
+ (BOOL)isDarkTheme;
+ (NSAppearance *)preferredAppearance;
+ (NSColor *)contrastingTextColorForColor:(NSColor *)backgroundColor;

+ (NSString *)themesDirectoryPath;
+ (void)setCustomThemesDirectoryOverride:(nullable NSString *)overridePath;
+ (BOOL)reloadCustomThemesIfNeeded;
+ (nullable FLThemeDescriptor *)importThemeFromURL:(NSURL *)url error:(NSError * _Nullable * _Nullable)error;
+ (nullable NSString *)createExampleThemeTemplateReturningPath:(NSError * _Nullable * _Nullable)error;
+ (BOOL)removeCustomThemeWithId:(NSString *)themeId error:(NSError * _Nullable * _Nullable)error;

+ (NSColor *)sidebarBackgroundColor;
+ (NSColor *)sidebarBorderColor;
+ (NSColor *)sidebarSelectedBgColor;
+ (NSColor *)canvasBackgroundColor;
+ (NSColor *)cardBackgroundColor;
+ (NSColor *)cardElevatedColor;
+ (NSColor *)cardBorderColor;
+ (NSColor *)dividerColor;
+ (NSColor *)controlBorderColor;

+ (NSColor *)textPrimaryColor;
+ (NSColor *)textSecondaryColor;
+ (NSColor *)textMutedColor;
+ (NSColor *)accentTextOnFillColor;

+ (NSColor *)accentBlueColor;
+ (NSColor *)accentBlueBorderColor;
+ (NSColor *)accentGreenColor;
+ (NSColor *)accentAmberColor;
+ (NSColor *)accentRedColor;
+ (NSColor *)cooldownRedColor;
+ (NSColor *)cooldownRedBorderColor;

+ (NSColor *)primaryButtonBgColor;
+ (NSColor *)primaryButtonTextColor;
+ (NSColor *)secondaryButtonBgColor;
+ (NSColor *)secondaryButtonBorderColor;
+ (NSColor *)secondaryButtonTextColor;

+ (NSColor *)switchOffTrackColor;
+ (NSColor *)segmentOffBezelColor;
+ (NSColor *)presetOffBgColor;
+ (NSColor *)presetOffBorderColor;
+ (NSColor *)presetOffTextColor;
+ (NSColor *)presetOffSelectedBgColor;
+ (NSColor *)presetOffSelectedBorderColor;
+ (NSColor *)presetOffSelectedTextColor;

+ (NSColor *)livePillIdleBgColor;
+ (NSColor *)livePillIdleBorderColor;
+ (NSColor *)livePillActiveBgColor;
+ (NSColor *)livePillActiveBorderColor;

+ (NSColor *)activeCardBgColor;
+ (NSColor *)activeBadgeTextColor;
+ (NSColor *)infoCardBgColor;
+ (NSColor *)mutedSelectedBorderColor;
+ (NSColor *)warningBannerBgColor;
+ (NSColor *)warningBannerBorderColor;
+ (NSColor *)errorCardBgColor;
+ (NSColor *)errorCardBorderColor;
+ (NSColor *)errorBannerBgColor;
+ (NSColor *)errorBannerTextColor;

+ (NSColor *)pillNeutralBgColor;
+ (NSColor *)pillGreenBgColor;
+ (NSColor *)pillAmberBgColor;
+ (NSColor *)pillYellowBgColor;
+ (NSColor *)pillYellowTextColor;
+ (NSColor *)pillRedBgColor;
+ (NSColor *)pillRedTextColor;

+ (NSColor *)keycapBgColor;
+ (NSColor *)keycapBorderColor;
+ (NSColor *)dashedCardBgColor;
+ (NSColor *)dashedCardBorderColor;
+ (NSColor *)hotkeyRecordingBgColor;

+ (NSView *)makeCardView;
+ (NSView *)makeDividerView;

/// Recursively refreshes all FLCardView / FLDividerView instances and any subview responding to -applyTheme.
+ (void)refreshThemedSurfaceHierarchy:(nullable NSView *)rootView;

@end

NS_ASSUME_NONNULL_END
