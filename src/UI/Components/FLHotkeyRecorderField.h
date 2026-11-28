#import <Cocoa/Cocoa.h>
#import "FLTheme.h"

NS_ASSUME_NONNULL_BEGIN

/// Interactive keycap recorder button (e.g. [ ⌥ ] + [ ⌘ ] + [ L ]) without Carbon.
@interface FLHotkeyRecorderField : NSView <FLThemeable>
@property (nonatomic, assign) uint16_t keyCode;
@property (nonatomic, assign) NSUInteger modifiers;
@property (nonatomic, assign) BOOL recording;
@property (nonatomic, copy, nullable) void (^onHotkeyChanged)(uint16_t keyCode, NSUInteger modifiers);
@property (nonatomic, copy, nullable) void (^onConflict)(NSString *reason);
@property (nonatomic, copy, nullable) void (^onRecordingChanged)(BOOL recording);

- (void)startRecording;
- (void)stopRecording;
- (void)refreshDisplay;
@end

NS_ASSUME_NONNULL_END
