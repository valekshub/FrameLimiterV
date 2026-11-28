#import "FLTheme.h"
#include <math.h>
#include <sys/stat.h>

NSNotificationName const FLThemeDidChangeNotification = @"FLThemeDidChangeNotification";

NSColor *fl_hex(uint32_t rgb, CGFloat alpha) {
    return [NSColor colorWithSRGBRed:((rgb >> 16) & 0xFF) / 255.0
                               green:((rgb >> 8) & 0xFF) / 255.0
                                blue:(rgb & 0xFF) / 255.0
                               alpha:alpha];
}

@implementation FLCardView

- (void)refreshCardSurface {
    if (!self.wantsLayer) self.wantsLayer = YES;
    self.layer.backgroundColor = [FLTheme cardBackgroundColor].CGColor;
    self.layer.borderColor = [FLTheme cardBorderColor].CGColor;
}

@end

@implementation FLDividerView

- (void)refreshDividerSurface {
    if (!self.wantsLayer) self.wantsLayer = YES;
    self.layer.backgroundColor = [FLTheme dividerColor].CGColor;
}

@end

@interface FLThemeDescriptor ()
@property (nonatomic, copy, readwrite) NSString *themeId;
@property (nonatomic, copy, readwrite) NSString *displayName;
@property (nonatomic, copy, readwrite) NSString *subtitle;
@property (nonatomic, assign, readwrite) BOOL isDark;
@property (nonatomic, assign, readwrite) BOOL isBuiltIn;
@property (nonatomic, copy, readwrite, nullable) NSString *filePath;

@property (nonatomic, strong, readwrite) NSColor *sidebarBackgroundColor;
@property (nonatomic, strong, readwrite) NSColor *sidebarBorderColor;
@property (nonatomic, strong, readwrite) NSColor *sidebarSelectedBgColor;
@property (nonatomic, strong, readwrite) NSColor *canvasBackgroundColor;
@property (nonatomic, strong, readwrite) NSColor *cardBackgroundColor;
@property (nonatomic, strong, readwrite) NSColor *cardElevatedColor;
@property (nonatomic, strong, readwrite) NSColor *cardBorderColor;
@property (nonatomic, strong, readwrite) NSColor *dividerColor;
@property (nonatomic, strong, readwrite) NSColor *controlBorderColor;

@property (nonatomic, strong, readwrite) NSColor *textPrimaryColor;
@property (nonatomic, strong, readwrite) NSColor *textSecondaryColor;
@property (nonatomic, strong, readwrite) NSColor *textMutedColor;
@property (nonatomic, strong, readwrite) NSColor *accentTextOnFillColor;

@property (nonatomic, strong, readwrite) NSColor *accentBlueColor;
@property (nonatomic, strong, readwrite) NSColor *accentBlueBorderColor;
@property (nonatomic, strong, readwrite) NSColor *accentGreenColor;
@property (nonatomic, strong, readwrite) NSColor *accentAmberColor;
@property (nonatomic, strong, readwrite) NSColor *accentRedColor;
@property (nonatomic, strong, readwrite) NSColor *cooldownRedColor;
@property (nonatomic, strong, readwrite) NSColor *cooldownRedBorderColor;

@property (nonatomic, strong, readwrite) NSColor *primaryButtonBgColor;
@property (nonatomic, strong, readwrite) NSColor *primaryButtonTextColor;
@property (nonatomic, strong, readwrite) NSColor *secondaryButtonBgColor;
@property (nonatomic, strong, readwrite) NSColor *secondaryButtonBorderColor;
@property (nonatomic, strong, readwrite) NSColor *secondaryButtonTextColor;

@property (nonatomic, strong, readwrite) NSColor *switchOffTrackColor;
@property (nonatomic, strong, readwrite) NSColor *segmentOffBezelColor;
@property (nonatomic, strong, readwrite) NSColor *presetOffBgColor;
@property (nonatomic, strong, readwrite) NSColor *presetOffBorderColor;
@property (nonatomic, strong, readwrite) NSColor *presetOffTextColor;
@property (nonatomic, strong, readwrite) NSColor *presetOffSelectedBgColor;
@property (nonatomic, strong, readwrite) NSColor *presetOffSelectedBorderColor;
@property (nonatomic, strong, readwrite) NSColor *presetOffSelectedTextColor;

@property (nonatomic, strong, readwrite) NSColor *livePillIdleBgColor;
@property (nonatomic, strong, readwrite) NSColor *livePillIdleBorderColor;
@property (nonatomic, strong, readwrite) NSColor *livePillActiveBgColor;
@property (nonatomic, strong, readwrite) NSColor *livePillActiveBorderColor;

@property (nonatomic, strong, readwrite) NSColor *activeCardBgColor;
@property (nonatomic, strong, readwrite) NSColor *activeBadgeTextColor;
@property (nonatomic, strong, readwrite) NSColor *infoCardBgColor;
@property (nonatomic, strong, readwrite) NSColor *mutedSelectedBorderColor;
@property (nonatomic, strong, readwrite) NSColor *warningBannerBgColor;
@property (nonatomic, strong, readwrite) NSColor *warningBannerBorderColor;
@property (nonatomic, strong, readwrite) NSColor *errorCardBgColor;
@property (nonatomic, strong, readwrite) NSColor *errorCardBorderColor;
@property (nonatomic, strong, readwrite) NSColor *errorBannerBgColor;
@property (nonatomic, strong, readwrite) NSColor *errorBannerTextColor;

@property (nonatomic, strong, readwrite) NSColor *pillNeutralBgColor;
@property (nonatomic, strong, readwrite) NSColor *pillGreenBgColor;
@property (nonatomic, strong, readwrite) NSColor *pillAmberBgColor;
@property (nonatomic, strong, readwrite) NSColor *pillYellowBgColor;
@property (nonatomic, strong, readwrite) NSColor *pillYellowTextColor;
@property (nonatomic, strong, readwrite) NSColor *pillRedBgColor;
@property (nonatomic, strong, readwrite) NSColor *pillRedTextColor;

@property (nonatomic, strong, readwrite) NSColor *keycapBgColor;
@property (nonatomic, strong, readwrite) NSColor *keycapBorderColor;
@property (nonatomic, strong, readwrite) NSColor *dashedCardBgColor;
@property (nonatomic, strong, readwrite) NSColor *dashedCardBorderColor;
@property (nonatomic, strong, readwrite) NSColor *hotkeyRecordingBgColor;
@end

@implementation FLThemeDescriptor
@end

static NSArray<FLThemeDescriptor *> *sThemes = nil;
static FLThemeDescriptor *sCurrentTheme = nil;
static NSString *sCustomThemesDirOverride = nil;
static NSString *sLastDirFingerprint = nil;

static FLThemeDescriptor *fl_makeObsidianaTheme(void) {
    FLThemeDescriptor *t = [[FLThemeDescriptor alloc] init];
    t.themeId = @"obsidiana";
    t.displayName = @"Obsidiana";
    t.subtitle = @"Oscuro nativo";
    t.isDark = YES;
    t.isBuiltIn = YES;

    t.sidebarBackgroundColor = fl_hex(0x161618, 1.0);
    t.sidebarBorderColor     = fl_hex(0x2A2A2D, 1.0);
    t.sidebarSelectedBgColor = fl_hex(0x2F2F33, 1.0);
    t.canvasBackgroundColor  = fl_hex(0x1C1C1E, 1.0);
    t.cardBackgroundColor    = fl_hex(0x252528, 1.0);
    t.cardElevatedColor      = fl_hex(0x2C2C30, 1.0);
    t.cardBorderColor        = fl_hex(0x3A3A3D, 1.0);
    t.dividerColor           = fl_hex(0x36363A, 1.0);
    t.controlBorderColor     = fl_hex(0x48484A, 1.0);

    t.textPrimaryColor       = fl_hex(0xF5F5F7, 1.0);
    t.textSecondaryColor     = fl_hex(0x98989D, 1.0);
    t.textMutedColor         = fl_hex(0x6E6E73, 1.0);
    t.accentTextOnFillColor  = [NSColor whiteColor];

    t.accentBlueColor        = fl_hex(0x0A84FF, 1.0);
    t.accentBlueBorderColor  = fl_hex(0x409CFF, 0.9);
    t.accentGreenColor       = fl_hex(0x30D158, 1.0);
    t.accentAmberColor       = fl_hex(0xFF9F0A, 1.0);
    t.accentRedColor         = fl_hex(0xFF453A, 1.0);
    t.cooldownRedColor       = fl_hex(0xFF453A, 1.0);
    t.cooldownRedBorderColor = fl_hex(0xFF6961, 0.9);

    t.primaryButtonBgColor       = fl_hex(0xF2F2F7, 1.0);
    t.primaryButtonTextColor     = fl_hex(0x1C1C1E, 1.0);
    t.secondaryButtonBgColor     = fl_hex(0x2C2C2E, 1.0);
    t.secondaryButtonBorderColor = fl_hex(0x48484A, 1.0);
    t.secondaryButtonTextColor   = fl_hex(0xF5F5F7, 1.0);

    t.switchOffTrackColor          = fl_hex(0x3A3A3D, 1.0);
    t.segmentOffBezelColor         = fl_hex(0x48484A, 1.0);
    t.presetOffBgColor             = fl_hex(0x1E1E21, 1.0);
    t.presetOffBorderColor         = fl_hex(0x3A3A3E, 1.0);
    t.presetOffTextColor           = fl_hex(0xD1D1D6, 1.0);
    t.presetOffSelectedBgColor     = fl_hex(0x48484A, 1.0);
    t.presetOffSelectedBorderColor = fl_hex(0x636366, 1.0);
    t.presetOffSelectedTextColor   = [NSColor whiteColor];

    t.livePillIdleBgColor     = fl_hex(0x242427, 1.0);
    t.livePillIdleBorderColor = fl_hex(0x343438, 1.0);
    t.livePillActiveBgColor   = fl_hex(0x1E2822, 1.0);
    t.livePillActiveBorderColor = fl_hex(0x30D158, 0.45);

    t.activeCardBgColor        = fl_hex(0x1E2822, 1.0);
    t.activeBadgeTextColor     = fl_hex(0x0B1F10, 1.0);
    t.infoCardBgColor          = fl_hex(0x1F2735, 1.0);
    t.mutedSelectedBorderColor = fl_hex(0x5A5A5E, 1.0);
    t.warningBannerBgColor     = fl_hex(0x332714, 1.0);
    t.warningBannerBorderColor = fl_hex(0xFF9F0A, 0.70);
    t.errorCardBgColor         = fl_hex(0x262224, 1.0);
    t.errorCardBorderColor     = fl_hex(0xFF453A, 0.55);
    t.errorBannerBgColor       = fl_hex(0x3A1E20, 1.0);
    t.errorBannerTextColor     = fl_hex(0xFF9F9A, 1.0);

    t.pillNeutralBgColor  = fl_hex(0x323236, 1.0);
    t.pillGreenBgColor    = fl_hex(0x30D158, 0.18);
    t.pillAmberBgColor    = fl_hex(0xFF9F0A, 0.18);
    t.pillYellowBgColor   = fl_hex(0xFFD60A, 0.20);
    t.pillYellowTextColor = fl_hex(0xFFD60A, 1.0);
    t.pillRedBgColor      = fl_hex(0xFF453A, 0.20);
    t.pillRedTextColor    = fl_hex(0xFF453A, 1.0);

    t.keycapBgColor          = fl_hex(0x2C2C30, 1.0);
    t.keycapBorderColor      = fl_hex(0x4A4A4F, 1.0);
    t.dashedCardBgColor      = fl_hex(0x212124, 0.70);
    t.dashedCardBorderColor  = fl_hex(0x4A4A4F, 1.0);
    t.hotkeyRecordingBgColor = fl_hex(0x0A84FF, 0.16);
    return t;
}

static FLThemeDescriptor *fl_makeLuzDeDiaTheme(void) {
    FLThemeDescriptor *t = [[FLThemeDescriptor alloc] init];
    t.themeId = @"luz_de_dia";
    t.displayName = @"Luz de Día";
    t.subtitle = @"Claro para el día";
    t.isDark = NO;
    t.isBuiltIn = YES;

    t.sidebarBackgroundColor = fl_hex(0xECECEF, 1.0);
    t.sidebarBorderColor     = fl_hex(0xD8D8DF, 1.0);
    t.sidebarSelectedBgColor = fl_hex(0xDEDEE4, 1.0);
    t.canvasBackgroundColor  = fl_hex(0xF5F5F7, 1.0);
    t.cardBackgroundColor    = fl_hex(0xFFFFFF, 1.0);
    t.cardElevatedColor      = fl_hex(0xF0F0F5, 1.0);
    t.cardBorderColor        = fl_hex(0xD8D8E0, 1.0);
    t.dividerColor           = fl_hex(0xE2E2E8, 1.0);
    t.controlBorderColor     = fl_hex(0xC7C7D0, 1.0);

    t.textPrimaryColor       = fl_hex(0x1C1C1E, 1.0);
    t.textSecondaryColor     = fl_hex(0x5C5C64, 1.0);
    t.textMutedColor         = fl_hex(0x8E8E93, 1.0);
    t.accentTextOnFillColor  = [NSColor whiteColor];

    t.accentBlueColor        = fl_hex(0x007AFF, 1.0);
    t.accentBlueBorderColor  = fl_hex(0x0066D6, 0.90);
    t.accentGreenColor       = fl_hex(0x1E9E45, 1.0);
    t.accentAmberColor       = fl_hex(0xB86200, 1.0);
    t.accentRedColor         = fl_hex(0xD70015, 1.0);
    t.cooldownRedColor       = fl_hex(0xD70015, 1.0);
    t.cooldownRedBorderColor = fl_hex(0xA60010, 0.90);

    t.primaryButtonBgColor       = fl_hex(0x1C1C1E, 1.0);
    t.primaryButtonTextColor     = [NSColor whiteColor];
    t.secondaryButtonBgColor     = fl_hex(0xFFFFFF, 1.0);
    t.secondaryButtonBorderColor = fl_hex(0xC9C9D2, 1.0);
    t.secondaryButtonTextColor   = fl_hex(0x1C1C1E, 1.0);

    t.switchOffTrackColor          = fl_hex(0xC8C8D0, 1.0);
    t.segmentOffBezelColor         = fl_hex(0x63636A, 1.0);
    t.presetOffBgColor             = fl_hex(0xF2F2F6, 1.0);
    t.presetOffBorderColor         = fl_hex(0xD2D2DA, 1.0);
    t.presetOffTextColor           = fl_hex(0x2C2C30, 1.0);
    t.presetOffSelectedBgColor     = fl_hex(0x52525A, 1.0);
    t.presetOffSelectedBorderColor = fl_hex(0x3E3E44, 1.0);
    t.presetOffSelectedTextColor   = [NSColor whiteColor];

    t.livePillIdleBgColor       = fl_hex(0xFFFFFF, 1.0);
    t.livePillIdleBorderColor   = fl_hex(0xD4D4DC, 1.0);
    t.livePillActiveBgColor     = fl_hex(0xE8F7EC, 1.0);
    t.livePillActiveBorderColor = fl_hex(0x1E9E45, 0.45);

    t.activeCardBgColor        = fl_hex(0xECF9F0, 1.0);
    t.activeBadgeTextColor     = [NSColor whiteColor];
    t.infoCardBgColor          = fl_hex(0xEBF4FF, 1.0);
    t.mutedSelectedBorderColor = fl_hex(0x9A9AA3, 1.0);
    t.warningBannerBgColor     = fl_hex(0xFFF6E6, 1.0);
    t.warningBannerBorderColor = fl_hex(0xD98200, 0.55);
    t.errorCardBgColor         = fl_hex(0xFFF0F0, 1.0);
    t.errorCardBorderColor     = fl_hex(0xD70015, 0.45);
    t.errorBannerBgColor       = fl_hex(0xFDE8E8, 1.0);
    t.errorBannerTextColor     = fl_hex(0x9E0B16, 1.0);

    t.pillNeutralBgColor  = fl_hex(0xE6E6EC, 1.0);
    t.pillGreenBgColor    = fl_hex(0x1E9E45, 0.14);
    t.pillAmberBgColor    = fl_hex(0xD98200, 0.14);
    t.pillYellowBgColor   = fl_hex(0xC28A00, 0.16);
    t.pillYellowTextColor = fl_hex(0x8A5D00, 1.0);
    t.pillRedBgColor      = fl_hex(0xD70015, 0.13);
    t.pillRedTextColor    = fl_hex(0xC20013, 1.0);

    t.keycapBgColor          = fl_hex(0xFFFFFF, 1.0);
    t.keycapBorderColor      = fl_hex(0xC9C9D2, 1.0);
    t.dashedCardBgColor      = fl_hex(0xEFEFF4, 0.85);
    t.dashedCardBorderColor  = fl_hex(0xB8B8C2, 1.0);
    t.hotkeyRecordingBgColor = fl_hex(0x007AFF, 0.10);
    return t;
}

static FLThemeDescriptor *fl_makeBosqueTheme(void) {
    FLThemeDescriptor *t = [[FLThemeDescriptor alloc] init];
    t.themeId = @"bosque";
    t.displayName = @"Bosque";
    t.subtitle = @"Verde naturaleza";
    t.isDark = YES;
    t.isBuiltIn = YES;

    t.sidebarBackgroundColor = fl_hex(0x101914, 1.0);
    t.sidebarBorderColor     = fl_hex(0x24342B, 1.0);
    t.sidebarSelectedBgColor = fl_hex(0x213229, 1.0);
    t.canvasBackgroundColor  = fl_hex(0x15201A, 1.0);
    t.cardBackgroundColor    = fl_hex(0x1D2B23, 1.0);
    t.cardElevatedColor      = fl_hex(0x25362C, 1.0);
    t.cardBorderColor        = fl_hex(0x32483B, 1.0);
    t.dividerColor           = fl_hex(0x2B3F33, 1.0);
    t.controlBorderColor     = fl_hex(0x3E5749, 1.0);

    t.textPrimaryColor       = fl_hex(0xEDF5EF, 1.0);
    t.textSecondaryColor     = fl_hex(0x9BB5A4, 1.0);
    t.textMutedColor         = fl_hex(0x678271, 1.0);
    t.accentTextOnFillColor  = [NSColor whiteColor];

    t.accentBlueColor        = fl_hex(0x2DD4BF, 1.0);
    t.accentBlueBorderColor  = fl_hex(0x5EEAD4, 0.85);
    t.accentGreenColor       = fl_hex(0x3ECF72, 1.0);
    t.accentAmberColor       = fl_hex(0xE5A93B, 1.0);
    t.accentRedColor         = fl_hex(0xF26457, 1.0);
    t.cooldownRedColor       = fl_hex(0xE5484D, 1.0);
    t.cooldownRedBorderColor = fl_hex(0xFF7B7E, 0.90);

    t.primaryButtonBgColor       = fl_hex(0xE6F2EA, 1.0);
    t.primaryButtonTextColor     = fl_hex(0x101914, 1.0);
    t.secondaryButtonBgColor     = fl_hex(0x24352B, 1.0);
    t.secondaryButtonBorderColor = fl_hex(0x3E5749, 1.0);
    t.secondaryButtonTextColor   = fl_hex(0xEDF5EF, 1.0);

    t.switchOffTrackColor          = fl_hex(0x304539, 1.0);
    t.segmentOffBezelColor         = fl_hex(0x3E5749, 1.0);
    t.presetOffBgColor             = fl_hex(0x18241D, 1.0);
    t.presetOffBorderColor         = fl_hex(0x2E4337, 1.0);
    t.presetOffTextColor           = fl_hex(0xC9DDD0, 1.0);
    t.presetOffSelectedBgColor     = fl_hex(0x3E5749, 1.0);
    t.presetOffSelectedBorderColor = fl_hex(0x547563, 1.0);
    t.presetOffSelectedTextColor   = [NSColor whiteColor];

    t.livePillIdleBgColor       = fl_hex(0x1B2820, 1.0);
    t.livePillIdleBorderColor   = fl_hex(0x2D4135, 1.0);
    t.livePillActiveBgColor     = fl_hex(0x183424, 1.0);
    t.livePillActiveBorderColor = fl_hex(0x3ECF72, 0.45);

    t.activeCardBgColor        = fl_hex(0x193224, 1.0);
    t.activeBadgeTextColor     = fl_hex(0x091F12, 1.0);
    t.infoCardBgColor          = fl_hex(0x182E2D, 1.0);
    t.mutedSelectedBorderColor = fl_hex(0x4C6858, 1.0);
    t.warningBannerBgColor     = fl_hex(0x2D2816, 1.0);
    t.warningBannerBorderColor = fl_hex(0xE5A93B, 0.70);
    t.errorCardBgColor         = fl_hex(0x291E20, 1.0);
    t.errorCardBorderColor     = fl_hex(0xF26457, 0.55);
    t.errorBannerBgColor       = fl_hex(0x3A2022, 1.0);
    t.errorBannerTextColor     = fl_hex(0xFFA79E, 1.0);

    t.pillNeutralBgColor  = fl_hex(0x293B30, 1.0);
    t.pillGreenBgColor    = fl_hex(0x3ECF72, 0.18);
    t.pillAmberBgColor    = fl_hex(0xE5A93B, 0.18);
    t.pillYellowBgColor   = fl_hex(0xE5C63B, 0.20);
    t.pillYellowTextColor = fl_hex(0xF2D45C, 1.0);
    t.pillRedBgColor      = fl_hex(0xF26457, 0.20);
    t.pillRedTextColor    = fl_hex(0xF26457, 1.0);

    t.keycapBgColor          = fl_hex(0x24352B, 1.0);
    t.keycapBorderColor      = fl_hex(0x415C4D, 1.0);
    t.dashedCardBgColor      = fl_hex(0x1A2720, 0.75);
    t.dashedCardBorderColor  = fl_hex(0x3E5749, 1.0);
    t.hotkeyRecordingBgColor = fl_hex(0x2DD4BF, 0.16);
    return t;
}

static FLThemeDescriptor *fl_makeOverdriveTheme(void) {
    FLThemeDescriptor *t = [[FLThemeDescriptor alloc] init];
    t.themeId = @"overdrive";
    t.displayName = @"Overdrive";
    t.subtitle = @"Estilo gamer";
    t.isDark = YES;
    t.isBuiltIn = YES;

    t.sidebarBackgroundColor = fl_hex(0x0B0C14, 1.0);
    t.sidebarBorderColor     = fl_hex(0x222640, 1.0);
    t.sidebarSelectedBgColor = fl_hex(0x1E233B, 1.0);
    t.canvasBackgroundColor  = fl_hex(0x10121E, 1.0);
    t.cardBackgroundColor    = fl_hex(0x171A2B, 1.0);
    t.cardElevatedColor      = fl_hex(0x20253D, 1.0);
    t.cardBorderColor        = fl_hex(0x2F365B, 1.0);
    t.dividerColor           = fl_hex(0x272D4B, 1.0);
    t.controlBorderColor     = fl_hex(0x3D4673, 1.0);

    t.textPrimaryColor       = fl_hex(0xF4F6FF, 1.0);
    t.textSecondaryColor     = fl_hex(0x99A2C7, 1.0);
    t.textMutedColor         = fl_hex(0x636C94, 1.0);
    t.accentTextOnFillColor  = [NSColor whiteColor];

    t.accentBlueColor        = fl_hex(0x00A8E8, 1.0);
    t.accentBlueBorderColor  = fl_hex(0x00E5FF, 0.90);
    t.accentGreenColor       = fl_hex(0x00D977, 1.0);
    t.accentAmberColor       = fl_hex(0xFFB800, 1.0);
    t.accentRedColor         = fl_hex(0xFF3B6B, 1.0);
    t.cooldownRedColor       = fl_hex(0xE62E5C, 1.0);
    t.cooldownRedBorderColor = fl_hex(0xFF5C85, 0.90);

    t.primaryButtonBgColor       = fl_hex(0x00E5FF, 1.0);
    t.primaryButtonTextColor     = fl_hex(0x081018, 1.0);
    t.secondaryButtonBgColor     = fl_hex(0x1F243B, 1.0);
    t.secondaryButtonBorderColor = fl_hex(0x3D4673, 1.0);
    t.secondaryButtonTextColor   = fl_hex(0xF4F6FF, 1.0);

    t.switchOffTrackColor          = fl_hex(0x2E3454, 1.0);
    t.segmentOffBezelColor         = fl_hex(0x3D4673, 1.0);
    t.presetOffBgColor             = fl_hex(0x131626, 1.0);
    t.presetOffBorderColor         = fl_hex(0x2B3152, 1.0);
    t.presetOffTextColor           = fl_hex(0xCBD2EE, 1.0);
    t.presetOffSelectedBgColor     = fl_hex(0x3D4673, 1.0);
    t.presetOffSelectedBorderColor = fl_hex(0x556199, 1.0);
    t.presetOffSelectedTextColor   = [NSColor whiteColor];

    t.livePillIdleBgColor       = fl_hex(0x16192A, 1.0);
    t.livePillIdleBorderColor   = fl_hex(0x2A304E, 1.0);
    t.livePillActiveBgColor     = fl_hex(0x0E2924, 1.0);
    t.livePillActiveBorderColor = fl_hex(0x00FF85, 0.45);

    t.activeCardBgColor        = fl_hex(0x0E2924, 1.0);
    t.activeBadgeTextColor     = fl_hex(0x041F11, 1.0);
    t.infoCardBgColor          = fl_hex(0x13263E, 1.0);
    t.mutedSelectedBorderColor = fl_hex(0x4D578A, 1.0);
    t.warningBannerBgColor     = fl_hex(0x2E2410, 1.0);
    t.warningBannerBorderColor = fl_hex(0xFFB800, 0.70);
    t.errorCardBgColor         = fl_hex(0x2B1523, 1.0);
    t.errorCardBorderColor     = fl_hex(0xFF3B6B, 0.60);
    t.errorBannerBgColor       = fl_hex(0x3B1628, 1.0);
    t.errorBannerTextColor     = fl_hex(0xFF8FA8, 1.0);

    t.pillNeutralBgColor  = fl_hex(0x242A45, 1.0);
    t.pillGreenBgColor    = fl_hex(0x00FF85, 0.16);
    t.pillAmberBgColor    = fl_hex(0xFFB800, 0.18);
    t.pillYellowBgColor   = fl_hex(0xFFE600, 0.18);
    t.pillYellowTextColor = fl_hex(0xFFE600, 1.0);
    t.pillRedBgColor      = fl_hex(0xFF3B6B, 0.20);
    t.pillRedTextColor    = fl_hex(0xFF5480, 1.0);

    t.keycapBgColor          = fl_hex(0x1E233A, 1.0);
    t.keycapBorderColor      = fl_hex(0x3D4673, 1.0);
    t.dashedCardBgColor      = fl_hex(0x141727, 0.80);
    t.dashedCardBorderColor  = fl_hex(0x3A436E, 1.0);
    t.hotkeyRecordingBgColor = fl_hex(0x00E5FF, 0.14);
    return t;
}

static FLThemeDescriptor *fl_makeMinimalTheme(void) {
    FLThemeDescriptor *t = [[FLThemeDescriptor alloc] init];
    t.themeId = @"minimal";
    t.displayName = @"Minimal";
    t.subtitle = @"Minimalista puro";
    t.isDark = NO;
    t.isBuiltIn = YES;

    t.sidebarBackgroundColor = fl_hex(0xF2F2F2, 1.0);
    t.sidebarBorderColor     = fl_hex(0xE2E2E2, 1.0);
    t.sidebarSelectedBgColor = fl_hex(0xE4E4E6, 1.0);
    t.canvasBackgroundColor  = fl_hex(0xFAFAFA, 1.0);
    t.cardBackgroundColor    = fl_hex(0xFFFFFF, 1.0);
    t.cardElevatedColor      = fl_hex(0xF3F3F4, 1.0);
    t.cardBorderColor        = fl_hex(0xE4E4E7, 1.0);
    t.dividerColor           = fl_hex(0xEAEAEF, 1.0);
    t.controlBorderColor     = fl_hex(0xD0D0D5, 1.0);

    t.textPrimaryColor       = fl_hex(0x111111, 1.0);
    t.textSecondaryColor     = fl_hex(0x666666, 1.0);
    t.textMutedColor         = fl_hex(0x9B9B9B, 1.0);
    t.accentTextOnFillColor  = [NSColor whiteColor];

    t.accentBlueColor        = fl_hex(0x18181B, 1.0);
    t.accentBlueBorderColor  = fl_hex(0x3F3F46, 0.90);
    t.accentGreenColor       = fl_hex(0x2E8B57, 1.0);
    t.accentAmberColor       = fl_hex(0x9C6514, 1.0);
    t.accentRedColor         = fl_hex(0xC53030, 1.0);
    t.cooldownRedColor       = fl_hex(0xC53030, 1.0);
    t.cooldownRedBorderColor = fl_hex(0x9B2C2C, 0.90);

    t.primaryButtonBgColor       = fl_hex(0x18181B, 1.0);
    t.primaryButtonTextColor     = [NSColor whiteColor];
    t.secondaryButtonBgColor     = fl_hex(0xFFFFFF, 1.0);
    t.secondaryButtonBorderColor = fl_hex(0xD4D4D8, 1.0);
    t.secondaryButtonTextColor   = fl_hex(0x18181B, 1.0);

    t.switchOffTrackColor          = fl_hex(0xD4D4D8, 1.0);
    t.segmentOffBezelColor         = fl_hex(0x52525B, 1.0);
    t.presetOffBgColor             = fl_hex(0xF6F6F7, 1.0);
    t.presetOffBorderColor         = fl_hex(0xDEDEE2, 1.0);
    t.presetOffTextColor           = fl_hex(0x27272A, 1.0);
    t.presetOffSelectedBgColor     = fl_hex(0x52525B, 1.0);
    t.presetOffSelectedBorderColor = fl_hex(0x3F3F46, 1.0);
    t.presetOffSelectedTextColor   = [NSColor whiteColor];

    t.livePillIdleBgColor       = fl_hex(0xFFFFFF, 1.0);
    t.livePillIdleBorderColor   = fl_hex(0xDCDCE0, 1.0);
    t.livePillActiveBgColor     = fl_hex(0xEEF6F1, 1.0);
    t.livePillActiveBorderColor = fl_hex(0x2E8B57, 0.45);

    t.activeCardBgColor        = fl_hex(0xF2F8F4, 1.0);
    t.activeBadgeTextColor     = [NSColor whiteColor];
    t.infoCardBgColor          = fl_hex(0xF2F2F5, 1.0);
    t.mutedSelectedBorderColor = fl_hex(0xA1A1AA, 1.0);
    t.warningBannerBgColor     = fl_hex(0xFCF6EB, 1.0);
    t.warningBannerBorderColor = fl_hex(0xB7791F, 0.55);
    t.errorCardBgColor         = fl_hex(0xFDF2F2, 1.0);
    t.errorCardBorderColor     = fl_hex(0xC53030, 0.45);
    t.errorBannerBgColor       = fl_hex(0xFBEAEA, 1.0);
    t.errorBannerTextColor     = fl_hex(0x9B2C2C, 1.0);

    t.pillNeutralBgColor  = fl_hex(0xEAEAEF, 1.0);
    t.pillGreenBgColor    = fl_hex(0x2E8B57, 0.13);
    t.pillAmberBgColor    = fl_hex(0xB7791F, 0.13);
    t.pillYellowBgColor   = fl_hex(0xB7791F, 0.15);
    t.pillYellowTextColor = fl_hex(0x8A5A12, 1.0);
    t.pillRedBgColor      = fl_hex(0xC53030, 0.13);
    t.pillRedTextColor    = fl_hex(0xB02525, 1.0);

    t.keycapBgColor          = fl_hex(0xFFFFFF, 1.0);
    t.keycapBorderColor      = fl_hex(0xD4D4D8, 1.0);
    t.dashedCardBgColor      = fl_hex(0xF4F4F5, 0.90);
    t.dashedCardBorderColor  = fl_hex(0xC4C4CC, 1.0);
    t.hotkeyRecordingBgColor = fl_hex(0x18181B, 0.08);
    return t;
}

static CGFloat fl_srgb_linearize(CGFloat c) {
    return (c <= 0.04045) ? (c / 12.92) : pow((c + 0.055) / 1.055, 2.4);
}

static CGFloat fl_relative_luminance(NSColor *color) {
    NSColor *srgb = [color colorUsingColorSpace:[NSColorSpace sRGBColorSpace]] ?: color;
    CGFloat r = 0, g = 0, b = 0, a = 1;
    [srgb getRed:&r green:&g blue:&b alpha:&a];
    return 0.2126 * fl_srgb_linearize(r) + 0.7152 * fl_srgb_linearize(g) + 0.0722 * fl_srgb_linearize(b);
}

static NSColor *fl_contrasting_text_color(NSColor *bg) {
    // Crossover at L = 0.36 keeps white text on saturated Apple blue/green/red while switching to dark ink on bright pastels/neons.
    return (fl_relative_luminance(bg) > 0.36) ? fl_hex(0x111114, 1.0) : [NSColor whiteColor];
}

static NSColor *fl_mix_colors(NSColor *a, NSColor *b, CGFloat t) {
    NSColor *sa = [a colorUsingColorSpace:[NSColorSpace sRGBColorSpace]] ?: a;
    NSColor *sb = [b colorUsingColorSpace:[NSColorSpace sRGBColorSpace]] ?: b;
    CGFloat ar = 0, ag = 0, ab = 0, aa = 1;
    CGFloat br = 0, bg = 0, bb = 0, ba = 1;
    [sa getRed:&ar green:&ag blue:&ab alpha:&aa];
    [sb getRed:&br green:&bg blue:&bb alpha:&ba];
    CGFloat clamped = MAX(0.0, MIN(1.0, t));
    return [NSColor colorWithSRGBRed:ar + (br - ar) * clamped
                               green:ag + (bg - ag) * clamped
                                blue:ab + (bb - ab) * clamped
                               alpha:aa + (ba - aa) * clamped];
}

static NSColor * _Nullable fl_parse_hex_string(id value) {
    if (![value isKindOfClass:[NSString class]]) return nil;
    NSString *raw = [(NSString *)value stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([raw hasPrefix:@"#"]) {
        raw = [raw substringFromIndex:1];
    } else if ([raw hasPrefix:@"0x"] || [raw hasPrefix:@"0X"]) {
        raw = [raw substringFromIndex:2];
    }
    if (raw.length != 6 && raw.length != 8) return nil;
    for (NSUInteger i = 0; i < raw.length; i++) {
        unichar c = [raw characterAtIndex:i];
        BOOL hexChar = ((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F'));
        if (!hexChar) return nil;
    }
    unsigned long long val = 0;
    NSScanner *scanner = [NSScanner scannerWithString:raw];
    if (![scanner scanHexLongLong:&val]) return nil;
    if (raw.length == 6) {
        return fl_hex((uint32_t)val, 1.0);
    }
    uint32_t rgb = (uint32_t)((val >> 8) & 0xFFFFFF);
    CGFloat alpha = ((val & 0xFF) / 255.0);
    return fl_hex(rgb, alpha);
}

static NSColor * _Nullable fl_pick_color(NSDictionary *colors, NSArray<NSString *> *keys) {
    for (NSString *k in keys) {
        NSColor *c = fl_parse_hex_string(colors[k]);
        if (c) return c;
    }
    return nil;
}

static NSString *fl_sanitize_theme_id(NSString *rawId) {
    NSString *lower = [[rawId lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSMutableString *out = [NSMutableString string];
    for (NSUInteger i = 0; i < lower.length; i++) {
        unichar c = [lower characterAtIndex:i];
        if ((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '_' || c == '-') {
            [out appendFormat:@"%C", c];
        } else if (c == ' ') {
            [out appendString:@"_"];
        }
    }
    return out.length > 0 ? [out copy] : @"custom_theme";
}

static NSSet<NSString *> *fl_reserved_builtin_ids(void) {
    return [NSSet setWithArray:@[@"obsidiana", @"luz_de_dia", @"bosque", @"overdrive", @"minimal"]];
}

static NSString *fl_unique_external_theme_id(NSString *desiredId, NSSet<NSString *> *usedIds) {
    NSString *base = fl_sanitize_theme_id(desiredId);
    NSSet<NSString *> *reserved = fl_reserved_builtin_ids();
    if ([reserved containsObject:base]) {
        base = [base stringByAppendingString:@"_custom"];
    }
    if (![usedIds containsObject:base] && ![reserved containsObject:base]) {
        return base;
    }
    NSUInteger n = 2;
    while (YES) {
        NSString *cand = [NSString stringWithFormat:@"%@_%lu", base, (unsigned long)n];
        if (![usedIds containsObject:cand] && ![reserved containsObject:cand]) {
            return cand;
        }
        n++;
    }
}

static FLThemeDescriptor * _Nullable fl_theme_from_dictionary(NSDictionary *dict,
                                                            NSString * _Nullable filePath,
                                                            NSSet<NSString *> *usedIds,
                                                            NSError * _Nullable * _Nullable error) {
    if (![dict isKindOfClass:[NSDictionary class]]) {
        if (error) {
            *error = [NSError errorWithDomain:@"FLTheme" code:1 userInfo:@{
                NSLocalizedDescriptionKey: @"El archivo JSON no contiene un objeto raíz válido."
            }];
        }
        return nil;
    }

    NSString *name = [dict[@"name"] isKindOfClass:[NSString class]] ? dict[@"name"] : nil;
    if (name.length == 0 && [dict[@"displayName"] isKindOfClass:[NSString class]]) {
        name = dict[@"displayName"];
    }
    name = [name stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (name.length == 0) {
        if (error) {
            *error = [NSError errorWithDomain:@"FLTheme" code:2 userInfo:@{
                NSLocalizedDescriptionKey: @"El tema debe incluir un campo \"name\" no vacío."
            }];
        }
        return nil;
    }

    NSDictionary *colors = [dict[@"colors"] isKindOfClass:[NSDictionary class]] ? dict[@"colors"] : nil;
    if (!colors || colors.count == 0) {
        if (error) {
            *error = [NSError errorWithDomain:@"FLTheme" code:3 userInfo:@{
                NSLocalizedDescriptionKey: @"El tema debe incluir un objeto \"colors\" con colores hexadecimales."
            }];
        }
        return nil;
    }

    NSColor *canvas = fl_pick_color(colors, @[@"canvas", @"canvasBackgroundColor", @"background"]);
    NSColor *sidebar = fl_pick_color(colors, @[@"sidebar", @"sidebarBackgroundColor"]);
    NSColor *card = fl_pick_color(colors, @[@"card", @"cardBackgroundColor"]);
    if (!canvas && !sidebar && !card) {
        if (error) {
            *error = [NSError errorWithDomain:@"FLTheme" code:4 userInfo:@{
                NSLocalizedDescriptionKey: @"El objeto \"colors\" debe definir al menos \"canvas\", \"sidebar\" o \"card\" en formato hex (#RRGGBB)."
            }];
        }
        return nil;
    }

    if (!canvas) canvas = card ?: sidebar;
    BOOL isDark = (fl_relative_luminance(canvas) < 0.42);

    NSColor *neutralDark = fl_hex(0x000000, 1.0);
    NSColor *neutralLight = fl_hex(0xFFFFFF, 1.0);
    if (!sidebar) sidebar = fl_mix_colors(canvas, isDark ? neutralDark : neutralLight, isDark ? 0.22 : 0.05);
    if (!card) card = isDark ? fl_mix_colors(canvas, neutralLight, 0.05) : fl_hex(0xFFFFFF, 1.0);

    NSColor *cardElevated = fl_pick_color(colors, @[@"cardElevated", @"cardElevatedColor"])
        ?: fl_mix_colors(card, isDark ? neutralLight : canvas, isDark ? 0.06 : 0.45);
    NSColor *border = fl_pick_color(colors, @[@"border", @"cardBorderColor"])
        ?: fl_mix_colors(card, isDark ? neutralLight : neutralDark, isDark ? 0.14 : 0.14);
    NSColor *divider = fl_pick_color(colors, @[@"divider", @"dividerColor"])
        ?: fl_mix_colors(card, isDark ? neutralLight : neutralDark, 0.10);
    NSColor *controlBorder = fl_pick_color(colors, @[@"controlBorder", @"controlBorderColor"])
        ?: fl_mix_colors(border, isDark ? neutralLight : neutralDark, 0.14);

    NSColor *textPrimary = fl_pick_color(colors, @[@"textPrimary", @"textPrimaryColor"])
        ?: (isDark ? fl_hex(0xF5F5F7, 1.0) : fl_hex(0x1C1C1E, 1.0));
    NSColor *textSecondary = fl_pick_color(colors, @[@"textSecondary", @"textSecondaryColor"])
        ?: fl_mix_colors(textPrimary, canvas, 0.42);
    NSColor *textMuted = fl_pick_color(colors, @[@"textMuted", @"textMutedColor"])
        ?: fl_mix_colors(textPrimary, canvas, 0.62);

    NSColor *accentBlue = fl_pick_color(colors, @[@"accentBlue", @"accentBlueColor"])
        ?: (isDark ? fl_hex(0x0A84FF, 1.0) : fl_hex(0x007AFF, 1.0));
    NSColor *accentGreen = fl_pick_color(colors, @[@"accentGreen", @"accentGreenColor"])
        ?: (isDark ? fl_hex(0x30D158, 1.0) : fl_hex(0x1E9E45, 1.0));
    NSColor *accentAmber = fl_pick_color(colors, @[@"accentAmber", @"accentAmberColor"])
        ?: (isDark ? fl_hex(0xFF9F0A, 1.0) : fl_hex(0xB86200, 1.0));
    NSColor *accentRed = fl_pick_color(colors, @[@"accentRed", @"accentRedColor"])
        ?: (isDark ? fl_hex(0xFF453A, 1.0) : fl_hex(0xD70015, 1.0));

    NSColor *cooldownRed = fl_pick_color(colors, @[@"cooldownRed", @"cooldownRedColor"]) ?: accentRed;
    if (!isDark && fl_relative_luminance(cooldownRed) > 0.32) {
        cooldownRed = fl_mix_colors(cooldownRed, fl_hex(0x990012, 1.0), 0.45);
    }

    NSColor *primaryButtonBg = fl_pick_color(colors, @[@"primaryButtonBg", @"primaryButtonBgColor"]) ?: textPrimary;
    NSColor *primaryButtonText = fl_pick_color(colors, @[@"primaryButtonText", @"primaryButtonTextColor"])
        ?: fl_contrasting_text_color(primaryButtonBg);

    NSColor *secondaryButtonBg = fl_pick_color(colors, @[@"secondaryButtonBg", @"secondaryButtonBgColor"])
        ?: (isDark ? cardElevated : card);
    NSColor *secondaryButtonBorder = fl_pick_color(colors, @[@"secondaryButtonBorder", @"secondaryButtonBorderColor"])
        ?: controlBorder;
    NSColor *secondaryButtonText = fl_pick_color(colors, @[@"secondaryButtonText", @"secondaryButtonTextColor"])
        ?: fl_contrasting_text_color(secondaryButtonBg);

    NSColor *accentTextOnFill = fl_pick_color(colors, @[@"accentOnColor", @"accentTextOnFill", @"accentTextOnFillColor"])
        ?: fl_contrasting_text_color(accentBlue);
    NSColor *activeBadgeText = fl_pick_color(colors, @[@"activeBadgeText", @"activeBadgeTextColor"])
        ?: fl_contrasting_text_color(accentGreen);

    NSString *rawId = [dict[@"id"] isKindOfClass:[NSString class]] ? dict[@"id"] : nil;
    if (rawId.length == 0) {
        rawId = [[filePath lastPathComponent] stringByDeletingPathExtension] ?: name;
    }
    NSString *subtitle = [dict[@"subtitle"] isKindOfClass:[NSString class]] ? dict[@"subtitle"] : @"";
    if (subtitle.length == 0) subtitle = @"Tema personalizado";

    FLThemeDescriptor *t = [[FLThemeDescriptor alloc] init];
    t.themeId = fl_unique_external_theme_id(rawId, usedIds);
    t.displayName = name;
    t.subtitle = subtitle;
    t.isDark = isDark;
    t.isBuiltIn = NO;
    t.filePath = filePath;

    t.sidebarBackgroundColor = sidebar;
    t.sidebarBorderColor = fl_pick_color(colors, @[@"sidebarBorder", @"sidebarBorderColor"])
        ?: fl_mix_colors(sidebar, isDark ? neutralLight : neutralDark, 0.10);
    t.sidebarSelectedBgColor = fl_pick_color(colors, @[@"sidebarSelectedBg", @"sidebarSelectedBgColor"])
        ?: fl_mix_colors(sidebar, isDark ? neutralLight : neutralDark, isDark ? 0.12 : 0.08);
    t.canvasBackgroundColor = canvas;
    t.cardBackgroundColor = card;
    t.cardElevatedColor = cardElevated;
    t.cardBorderColor = border;
    t.dividerColor = divider;
    t.controlBorderColor = controlBorder;

    t.textPrimaryColor = textPrimary;
    t.textSecondaryColor = textSecondary;
    t.textMutedColor = textMuted;
    t.accentTextOnFillColor = accentTextOnFill;

    t.accentBlueColor = accentBlue;
    t.accentBlueBorderColor = fl_pick_color(colors, @[@"accentBlueBorder", @"accentBlueBorderColor"])
        ?: [fl_mix_colors(accentBlue, neutralLight, 0.25) colorWithAlphaComponent:0.90];
    t.accentGreenColor = accentGreen;
    t.accentAmberColor = accentAmber;
    t.accentRedColor = accentRed;
    t.cooldownRedColor = cooldownRed;
    t.cooldownRedBorderColor = fl_pick_color(colors, @[@"cooldownRedBorder", @"cooldownRedBorderColor"])
        ?: [fl_mix_colors(cooldownRed, isDark ? neutralLight : neutralDark, 0.25) colorWithAlphaComponent:0.90];

    t.primaryButtonBgColor = primaryButtonBg;
    t.primaryButtonTextColor = primaryButtonText;
    t.secondaryButtonBgColor = secondaryButtonBg;
    t.secondaryButtonBorderColor = secondaryButtonBorder;
    t.secondaryButtonTextColor = secondaryButtonText;

    t.switchOffTrackColor = fl_pick_color(colors, @[@"switchOffTrack", @"switchOffTrackColor"]) ?: border;
    t.segmentOffBezelColor = fl_pick_color(colors, @[@"segmentOffBezel", @"segmentOffBezelColor"])
        ?: (isDark ? controlBorder : fl_mix_colors(textSecondary, canvas, 0.20));
    t.presetOffBgColor = fl_pick_color(colors, @[@"presetOffBg", @"presetOffBgColor"])
        ?: fl_mix_colors(card, canvas, 0.45);
    t.presetOffBorderColor = fl_pick_color(colors, @[@"presetOffBorder", @"presetOffBorderColor"]) ?: border;
    t.presetOffTextColor = fl_pick_color(colors, @[@"presetOffText", @"presetOffTextColor"])
        ?: fl_mix_colors(textPrimary, textSecondary, 0.30);
    t.presetOffSelectedBgColor = fl_pick_color(colors, @[@"presetOffSelectedBg", @"presetOffSelectedBgColor"])
        ?: (isDark ? controlBorder : fl_mix_colors(textPrimary, canvas, 0.25));
    t.presetOffSelectedBorderColor = fl_pick_color(colors, @[@"presetOffSelectedBorder", @"presetOffSelectedBorderColor"])
        ?: fl_mix_colors(t.presetOffSelectedBgColor, isDark ? neutralLight : neutralDark, 0.20);
    t.presetOffSelectedTextColor = fl_contrasting_text_color(t.presetOffSelectedBgColor);

    t.livePillIdleBgColor = fl_pick_color(colors, @[@"livePillIdleBg", @"livePillIdleBgColor"])
        ?: (isDark ? fl_mix_colors(sidebar, neutralLight, 0.06) : card);
    t.livePillIdleBorderColor = fl_pick_color(colors, @[@"livePillIdleBorder", @"livePillIdleBorderColor"]) ?: border;
    t.livePillActiveBgColor = fl_mix_colors(sidebar, accentGreen, isDark ? 0.14 : 0.12);
    t.livePillActiveBorderColor = [accentGreen colorWithAlphaComponent:0.45];

    t.activeCardBgColor = fl_pick_color(colors, @[@"activeCardBg", @"activeCardBgColor"])
        ?: fl_mix_colors(card, accentGreen, isDark ? 0.14 : 0.12);
    t.activeBadgeTextColor = activeBadgeText;
    t.infoCardBgColor = fl_pick_color(colors, @[@"infoCardBg", @"infoCardBgColor"])
        ?: fl_mix_colors(card, accentBlue, isDark ? 0.15 : 0.10);
    t.mutedSelectedBorderColor = fl_mix_colors(border, textSecondary, 0.35);
    t.warningBannerBgColor = fl_mix_colors(card, accentAmber, isDark ? 0.18 : 0.12);
    t.warningBannerBorderColor = [accentAmber colorWithAlphaComponent:isDark ? 0.70 : 0.55];
    t.errorCardBgColor = fl_mix_colors(card, accentRed, isDark ? 0.12 : 0.08);
    t.errorCardBorderColor = [accentRed colorWithAlphaComponent:isDark ? 0.55 : 0.45];
    t.errorBannerBgColor = fl_mix_colors(card, accentRed, isDark ? 0.22 : 0.14);
    t.errorBannerTextColor = isDark
        ? fl_mix_colors(accentRed, neutralLight, 0.45)
        : fl_mix_colors(accentRed, neutralDark, 0.28);

    t.pillNeutralBgColor = fl_pick_color(colors, @[@"pillNeutralBg", @"pillNeutralBgColor"])
        ?: fl_mix_colors(card, isDark ? neutralLight : neutralDark, 0.09);
    t.pillGreenBgColor = [accentGreen colorWithAlphaComponent:isDark ? 0.18 : 0.14];
    t.pillAmberBgColor = [accentAmber colorWithAlphaComponent:isDark ? 0.18 : 0.14];
    NSColor *yellow = isDark ? fl_hex(0xFFD60A, 1.0) : fl_hex(0xA66E00, 1.0);
    t.pillYellowBgColor = [yellow colorWithAlphaComponent:0.18];
    t.pillYellowTextColor = yellow;
    t.pillRedBgColor = [accentRed colorWithAlphaComponent:isDark ? 0.20 : 0.13];
    t.pillRedTextColor = isDark ? accentRed : fl_mix_colors(accentRed, neutralDark, 0.18);

    t.keycapBgColor = isDark ? cardElevated : card;
    t.keycapBorderColor = controlBorder;
    t.dashedCardBgColor = [fl_mix_colors(canvas, card, 0.50) colorWithAlphaComponent:0.80];
    t.dashedCardBorderColor = controlBorder;
    t.hotkeyRecordingBgColor = [accentBlue colorWithAlphaComponent:isDark ? 0.16 : 0.10];
    return t;
}

@implementation FLTheme

+ (NSArray<FLThemeDescriptor *> *)builtInThemes {
    static NSArray<FLThemeDescriptor *> *builtIns = nil;
    if (!builtIns) {
        builtIns = @[
            fl_makeObsidianaTheme(),
            fl_makeLuzDeDiaTheme(),
            fl_makeBosqueTheme(),
            fl_makeOverdriveTheme(),
            fl_makeMinimalTheme()
        ];
    }
    return builtIns;
}

+ (NSString *)themesDirectoryPath {
    if (sCustomThemesDirOverride.length > 0) {
        return sCustomThemesDirOverride;
    }
    return [[NSHomeDirectory() stringByAppendingPathComponent:@".framelimiter"]
            stringByAppendingPathComponent:@"themes"];
}

+ (void)setCustomThemesDirectoryOverride:(nullable NSString *)overridePath {
    sCustomThemesDirOverride = [overridePath copy];
    sLastDirFingerprint = nil;
    sThemes = nil;
}

+ (NSString *)computeDirectoryFingerprint:(NSString *)dirPath sortedJsonFiles:(NSArray<NSString *> * _Nullable * _Nullable)outFiles {
    NSFileManager *fm = [NSFileManager defaultManager];
    BOOL isDir = NO;
    if (![fm fileExistsAtPath:dirPath isDirectory:&isDir] || !isDir) {
        if (outFiles) *outFiles = @[];
        return @"missing";
    }
    NSArray<NSString *> *entries = [fm contentsOfDirectoryAtPath:dirPath error:nil];
    if (!entries) {
        if (outFiles) *outFiles = @[];
        return @"empty";
    }
    NSMutableArray<NSString *> *jsonNames = [NSMutableArray array];
    for (NSString *name in entries) {
        if ([[name pathExtension].lowercaseString isEqualToString:@"json"] && ![name hasPrefix:@"."]) {
            [jsonNames addObject:name];
        }
    }
    [jsonNames sortUsingSelector:@selector(localizedStandardCompare:)];
    if (outFiles) *outFiles = [jsonNames copy];

    NSMutableString *fp = [NSMutableString string];
    for (NSString *name in jsonNames) {
        NSString *full = [dirPath stringByAppendingPathComponent:name];
        struct stat st;
        if (stat(full.fileSystemRepresentation, &st) == 0) {
            [fp appendFormat:@"%@:%ld.%ld:%lld|",
             name, (long)st.st_mtimespec.tv_sec, (long)st.st_mtimespec.tv_nsec, (long long)st.st_size];
        } else {
            [fp appendFormat:@"%@:err|", name];
        }
    }
    return [fp copy];
}

+ (BOOL)reloadCustomThemesIfNeeded {
    NSString *dir = [self themesDirectoryPath];
    NSArray<NSString *> *jsonNames = nil;
    NSString *fp = [self computeDirectoryFingerprint:dir sortedJsonFiles:&jsonNames];
    if (sThemes && sLastDirFingerprint && [fp isEqualToString:sLastDirFingerprint]) {
        return NO;
    }

    NSString *prevActiveId = sCurrentTheme.themeId;
    NSMutableArray<FLThemeDescriptor *> *loaded = [[self builtInThemes] mutableCopy];
    NSMutableSet<NSString *> *usedIds = [NSMutableSet set];
    for (FLThemeDescriptor *b in loaded) {
        [usedIds addObject:b.themeId];
    }

    for (NSString *name in jsonNames) {
        NSString *fullPath = [dir stringByAppendingPathComponent:name];
        NSData *data = [NSData dataWithContentsOfFile:fullPath];
        if (!data) continue;
        id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if (![obj isKindOfClass:[NSDictionary class]]) continue;
        FLThemeDescriptor *custom = fl_theme_from_dictionary((NSDictionary *)obj, fullPath, usedIds, nil);
        if (custom) {
            [usedIds addObject:custom.themeId];
            [loaded addObject:custom];
        }
    }

    sThemes = [loaded copy];
    sLastDirFingerprint = fp;

    FLThemeDescriptor *match = nil;
    if (prevActiveId.length > 0) {
        for (FLThemeDescriptor *t in sThemes) {
            if ([t.themeId isEqualToString:prevActiveId]) {
                match = t;
                break;
            }
        }
    }
    if (!match) {
        match = sThemes.firstObject;
        if (sCurrentTheme && prevActiveId.length > 0 && ![match.themeId isEqualToString:prevActiveId]) {
            sCurrentTheme = match;
            [[NSNotificationCenter defaultCenter] postNotificationName:FLThemeDidChangeNotification object:self];
        } else {
            sCurrentTheme = match;
        }
    } else {
        sCurrentTheme = match;
    }
    return YES;
}

+ (void)ensureThemesInitialized {
    if (!sThemes) {
        [self reloadCustomThemesIfNeeded];
    }
}

+ (NSArray<FLThemeDescriptor *> *)allThemes {
    [self ensureThemesInitialized];
    return sThemes;
}

+ (FLThemeDescriptor *)currentTheme {
    [self ensureThemesInitialized];
    return sCurrentTheme;
}

+ (nullable FLThemeDescriptor *)themeWithId:(NSString *)themeId {
    [self ensureThemesInitialized];
    for (FLThemeDescriptor *t in sThemes) {
        if ([t.themeId isEqualToString:themeId]) {
            return t;
        }
    }
    return nil;
}

+ (void)applyThemeWithId:(NSString *)themeId {
    [self ensureThemesInitialized];
    FLThemeDescriptor *found = [self themeWithId:themeId] ?: sThemes.firstObject;
    BOOL changed = (sCurrentTheme != found);
    sCurrentTheme = found;
    if (changed) {
        [[NSNotificationCenter defaultCenter] postNotificationName:FLThemeDidChangeNotification object:self];
    }
}

+ (BOOL)isDarkTheme {
    return [self currentTheme].isDark;
}

+ (NSAppearance *)preferredAppearance {
    NSAppearanceName name = [self isDarkTheme] ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua;
    return [NSAppearance appearanceNamed:name];
}

+ (NSColor *)contrastingTextColorForColor:(NSColor *)backgroundColor {
    return fl_contrasting_text_color(backgroundColor ?: [self canvasBackgroundColor]);
}

+ (nullable FLThemeDescriptor *)importThemeFromURL:(NSURL *)url error:(NSError **)error {
    [self ensureThemesInitialized];
    NSData *data = [NSData dataWithContentsOfURL:url options:0 error:error];
    if (!data) return nil;

    NSError *jsonErr = nil;
    id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonErr];
    if (![obj isKindOfClass:[NSDictionary class]]) {
        if (error) {
            *error = jsonErr ?: [NSError errorWithDomain:@"FLTheme" code:10 userInfo:@{
                NSLocalizedDescriptionKey: @"El archivo seleccionado no es un JSON válido."
            }];
        }
        return nil;
    }

    NSMutableSet<NSString *> *usedIds = [NSMutableSet set];
    for (FLThemeDescriptor *t in sThemes) {
        [usedIds addObject:t.themeId];
    }

    NSDictionary *dict = (NSDictionary *)obj;
    FLThemeDescriptor *parsed = fl_theme_from_dictionary(dict, nil, usedIds, error);
    if (!parsed) return nil;

    NSString *dir = [self themesDirectoryPath];
    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:error]) {
        return nil;
    }

    NSString *destName = [NSString stringWithFormat:@"%@.json", parsed.themeId];
    NSString *destPath = [dir stringByAppendingPathComponent:destName];
    NSUInteger idx = 2;
    while ([fm fileExistsAtPath:destPath]) {
        destName = [NSString stringWithFormat:@"%@_%lu.json", parsed.themeId, (unsigned long)idx++];
        destPath = [dir stringByAppendingPathComponent:destName];
    }

    NSMutableDictionary *writable = [dict mutableCopy];
    writable[@"id"] = parsed.themeId;
    NSData *outData = [NSJSONSerialization dataWithJSONObject:writable
                                                      options:NSJSONWritingPrettyPrinted
                                                        error:error];
    if (!outData || ![outData writeToFile:destPath options:NSDataWritingAtomic error:error]) {
        return nil;
    }

    sLastDirFingerprint = nil;
    [self reloadCustomThemesIfNeeded];
    return [self themeWithId:parsed.themeId];
}

+ (nullable NSString *)createExampleThemeTemplateReturningPath:(NSError **)error {
    [self ensureThemesInitialized];
    NSString *dir = [self themesDirectoryPath];
    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:error]) {
        return nil;
    }

    NSString *fileName = @"mi-tema-ejemplo.json";
    NSString *destPath = [dir stringByAppendingPathComponent:fileName];
    NSString *themeId = @"mi_tema_ejemplo";
    NSString *displayName = @"Mi Tema";
    NSUInteger n = 2;
    while ([fm fileExistsAtPath:destPath]) {
        fileName = [NSString stringWithFormat:@"mi-tema-ejemplo-%lu.json", (unsigned long)n];
        destPath = [dir stringByAppendingPathComponent:fileName];
        themeId = [NSString stringWithFormat:@"mi_tema_ejemplo_%lu", (unsigned long)n];
        displayName = [NSString stringWithFormat:@"Mi Tema %lu", (unsigned long)n];
        n++;
    }

    NSDictionary *templateDict = @{
        @"id": themeId,
        @"name": displayName,
        @"subtitle": @"Tema personalizado",
        @"colors": @{
            @"sidebar": @"#141820",
            @"canvas": @"#1B202B",
            @"card": @"#242B38",
            @"cardElevated": @"#2C3545",
            @"border": @"#384356",
            @"textPrimary": @"#F3F6FA",
            @"textSecondary": @"#9BA6B8",
            @"textMuted": @"#69758A",
            @"accentBlue": @"#3B82F6",
            @"accentGreen": @"#22C55E",
            @"accentAmber": @"#F59E0B",
            @"accentRed": @"#EF4444"
        }
    };

    NSData *data = [NSJSONSerialization dataWithJSONObject:templateDict
                                                   options:NSJSONWritingPrettyPrinted
                                                     error:error];
    if (!data || ![data writeToFile:destPath options:NSDataWritingAtomic error:error]) {
        return nil;
    }

    sLastDirFingerprint = nil;
    [self reloadCustomThemesIfNeeded];
    return destPath;
}

+ (BOOL)removeCustomThemeWithId:(NSString *)themeId error:(NSError **)error {
    [self ensureThemesInitialized];
    FLThemeDescriptor *target = [self themeWithId:themeId];
    if (!target || target.isBuiltIn || target.filePath.length == 0) {
        if (error) {
            *error = [NSError errorWithDomain:@"FLTheme" code:20 userInfo:@{
                NSLocalizedDescriptionKey: @"Los temas base integrados están protegidos y no se pueden eliminar."
            }];
        }
        return NO;
    }

    NSFileManager *fm = [NSFileManager defaultManager];
    if ([fm fileExistsAtPath:target.filePath]) {
        if (![fm removeItemAtPath:target.filePath error:error]) {
            return NO;
        }
    }

    sLastDirFingerprint = nil;
    [self reloadCustomThemesIfNeeded];
    return YES;
}

+ (NSColor *)sidebarBackgroundColor { return [self currentTheme].sidebarBackgroundColor; }
+ (NSColor *)sidebarBorderColor     { return [self currentTheme].sidebarBorderColor; }
+ (NSColor *)sidebarSelectedBgColor { return [self currentTheme].sidebarSelectedBgColor; }
+ (NSColor *)canvasBackgroundColor  { return [self currentTheme].canvasBackgroundColor; }
+ (NSColor *)cardBackgroundColor    { return [self currentTheme].cardBackgroundColor; }
+ (NSColor *)cardElevatedColor      { return [self currentTheme].cardElevatedColor; }
+ (NSColor *)cardBorderColor        { return [self currentTheme].cardBorderColor; }
+ (NSColor *)dividerColor           { return [self currentTheme].dividerColor; }
+ (NSColor *)controlBorderColor     { return [self currentTheme].controlBorderColor; }

+ (NSColor *)textPrimaryColor       { return [self currentTheme].textPrimaryColor; }
+ (NSColor *)textSecondaryColor     { return [self currentTheme].textSecondaryColor; }
+ (NSColor *)textMutedColor         { return [self currentTheme].textMutedColor; }
+ (NSColor *)accentTextOnFillColor  { return [self currentTheme].accentTextOnFillColor; }

+ (NSColor *)accentBlueColor        { return [self currentTheme].accentBlueColor; }
+ (NSColor *)accentBlueBorderColor  { return [self currentTheme].accentBlueBorderColor; }
+ (NSColor *)accentGreenColor       { return [self currentTheme].accentGreenColor; }
+ (NSColor *)accentAmberColor       { return [self currentTheme].accentAmberColor; }
+ (NSColor *)accentRedColor         { return [self currentTheme].accentRedColor; }
+ (NSColor *)cooldownRedColor       { return [self currentTheme].cooldownRedColor; }
+ (NSColor *)cooldownRedBorderColor { return [self currentTheme].cooldownRedBorderColor; }

+ (NSColor *)primaryButtonBgColor       { return [self currentTheme].primaryButtonBgColor; }
+ (NSColor *)primaryButtonTextColor     { return [self currentTheme].primaryButtonTextColor; }
+ (NSColor *)secondaryButtonBgColor     { return [self currentTheme].secondaryButtonBgColor; }
+ (NSColor *)secondaryButtonBorderColor { return [self currentTheme].secondaryButtonBorderColor; }
+ (NSColor *)secondaryButtonTextColor   { return [self currentTheme].secondaryButtonTextColor; }

+ (NSColor *)switchOffTrackColor          { return [self currentTheme].switchOffTrackColor; }
+ (NSColor *)segmentOffBezelColor         { return [self currentTheme].segmentOffBezelColor; }
+ (NSColor *)presetOffBgColor             { return [self currentTheme].presetOffBgColor; }
+ (NSColor *)presetOffBorderColor         { return [self currentTheme].presetOffBorderColor; }
+ (NSColor *)presetOffTextColor           { return [self currentTheme].presetOffTextColor; }
+ (NSColor *)presetOffSelectedBgColor     { return [self currentTheme].presetOffSelectedBgColor; }
+ (NSColor *)presetOffSelectedBorderColor { return [self currentTheme].presetOffSelectedBorderColor; }
+ (NSColor *)presetOffSelectedTextColor   { return [self currentTheme].presetOffSelectedTextColor; }

+ (NSColor *)livePillIdleBgColor       { return [self currentTheme].livePillIdleBgColor; }
+ (NSColor *)livePillIdleBorderColor   { return [self currentTheme].livePillIdleBorderColor; }
+ (NSColor *)livePillActiveBgColor     { return [self currentTheme].livePillActiveBgColor; }
+ (NSColor *)livePillActiveBorderColor { return [self currentTheme].livePillActiveBorderColor; }

+ (NSColor *)activeCardBgColor        { return [self currentTheme].activeCardBgColor; }
+ (NSColor *)activeBadgeTextColor     { return [self currentTheme].activeBadgeTextColor; }
+ (NSColor *)infoCardBgColor          { return [self currentTheme].infoCardBgColor; }
+ (NSColor *)mutedSelectedBorderColor { return [self currentTheme].mutedSelectedBorderColor; }
+ (NSColor *)warningBannerBgColor     { return [self currentTheme].warningBannerBgColor; }
+ (NSColor *)warningBannerBorderColor { return [self currentTheme].warningBannerBorderColor; }
+ (NSColor *)errorCardBgColor         { return [self currentTheme].errorCardBgColor; }
+ (NSColor *)errorCardBorderColor     { return [self currentTheme].errorCardBorderColor; }
+ (NSColor *)errorBannerBgColor       { return [self currentTheme].errorBannerBgColor; }
+ (NSColor *)errorBannerTextColor     { return [self currentTheme].errorBannerTextColor; }

+ (NSColor *)pillNeutralBgColor  { return [self currentTheme].pillNeutralBgColor; }
+ (NSColor *)pillGreenBgColor    { return [self currentTheme].pillGreenBgColor; }
+ (NSColor *)pillAmberBgColor    { return [self currentTheme].pillAmberBgColor; }
+ (NSColor *)pillYellowBgColor   { return [self currentTheme].pillYellowBgColor; }
+ (NSColor *)pillYellowTextColor { return [self currentTheme].pillYellowTextColor; }
+ (NSColor *)pillRedBgColor      { return [self currentTheme].pillRedBgColor; }
+ (NSColor *)pillRedTextColor    { return [self currentTheme].pillRedTextColor; }

+ (NSColor *)keycapBgColor          { return [self currentTheme].keycapBgColor; }
+ (NSColor *)keycapBorderColor      { return [self currentTheme].keycapBorderColor; }
+ (NSColor *)dashedCardBgColor      { return [self currentTheme].dashedCardBgColor; }
+ (NSColor *)dashedCardBorderColor  { return [self currentTheme].dashedCardBorderColor; }
+ (NSColor *)hotkeyRecordingBgColor { return [self currentTheme].hotkeyRecordingBgColor; }

+ (NSView *)makeCardView {
    FLCardView *c = [[FLCardView alloc] init];
    c.translatesAutoresizingMaskIntoConstraints = NO;
    c.wantsLayer = YES;
    c.layer.cornerRadius = 14.0;
    c.layer.borderWidth = 1.0;
    [c refreshCardSurface];
    return c;
}

+ (NSView *)makeDividerView {
    FLDividerView *s = [[FLDividerView alloc] init];
    s.translatesAutoresizingMaskIntoConstraints = NO;
    s.wantsLayer = YES;
    [s refreshDividerSurface];
    return s;
}

+ (void)refreshThemedSurfaceHierarchy:(nullable NSView *)rootView {
    if (!rootView) return;
    if ([rootView isKindOfClass:[FLCardView class]]) {
        [(FLCardView *)rootView refreshCardSurface];
    } else if ([rootView isKindOfClass:[FLDividerView class]]) {
        [(FLDividerView *)rootView refreshDividerSurface];
    }
    if ([rootView conformsToProtocol:@protocol(FLThemeable)]) {
        [(id<FLThemeable>)rootView applyTheme];
    }
    for (NSView *sub in rootView.subviews) {
        [self refreshThemedSurfaceHierarchy:sub];
    }
}

@end
