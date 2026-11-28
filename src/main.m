#import <Cocoa/Cocoa.h>
#import "FLAppCoordinator.h"

int main(int argc, const char *argv[]) {
    (void)argc; (void)argv;
    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];
        [app setActivationPolicy:NSApplicationActivationPolicyRegular];
        FLAppCoordinator *coordinator = [[FLAppCoordinator alloc] init];
        app.delegate = coordinator;
        [app run];
    }
    return 0;
}
