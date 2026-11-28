#import <AppKit/AppKit.h>

@class FLHotkeyBinding;

NS_ASSUME_NONNULL_BEGIN

/// Maps a macOS virtual keyCode (with optional AppKit charactersIgnoringModifiers fallback) without Carbon.
NSString *fl_keycode_name(uint16_t keyCode, NSString * _Nullable charsIgnoringModifiers);

/// Compact display string (e.g., "⌥⌘L").
NSString *fl_hotkey_display_string(uint16_t keyCode, NSUInteger modifiers);

/// Ordered keycap tokens for visual keycap rendering (e.g., @[@"⌥", @"⌘", @"L"]).
NSArray<NSString *> *fl_hotkey_keycap_tokens(uint16_t keyCode, NSUInteger modifiers);

/// Manages global hotkeys via HIToolbox (RegisterEventHotKey) with NSEvent local/global fallback and debounce.
@interface FLHotkeyService : NSObject

@property (nonatomic, copy, nullable) void (^onBindingTriggered)(FLHotkeyBinding *binding);
@property (nonatomic, copy, nullable, readonly) NSString *registrationWarning;

- (BOOL)isAccessibilityTrusted;
- (BOOL)isHotkeyReady;
- (void)configureBindings:(NSArray<FLHotkeyBinding *> *)bindings enabled:(BOOL)enabled;
- (void)stop;

@end

NS_ASSUME_NONNULL_END
