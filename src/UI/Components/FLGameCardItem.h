#import <Cocoa/Cocoa.h>
#import "FLModels.h"
#import "FLGameStore.h"

NS_ASSUME_NONNULL_BEGIN

/// Library grid card displaying 1:1 icon (grayscale when stopped, color + green ring when live).
@interface FLGameCardItem : NSCollectionViewItem
@property (nonatomic, copy, nullable) void (^onSelect)(void);
@property (nonatomic, copy, nullable) void (^onDelete)(void);

- (void)configureWithGame:(FLGameEntry *)game
                    store:(FLGameStore *)store
               liveStatus:(FLLiveStatus *)live
               removeMode:(BOOL)removeMode;
@end

NS_ASSUME_NONNULL_END
