// entry.mm — dylib entry point. Starts the feature engine and shows the overlay.
#import <UIKit/UIKit.h>
#include <dispatch/dispatch.h>
#include "features.h"
#include "overlay.h"
#include "config.h"

static void mcx_show_once(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        dispatch_async(dispatch_get_main_queue(), ^{ mcx_overlay_show(); });
    });
}

__attribute__((constructor))
static void mcx_init(void) {
    NSLog(@"%sloaded — resolving il2cpp, waiting for app", MCX_LOG_PREFIX);
    mcx_features_start();   // background: waits for il2cpp, applies FPS/defog/guard

    // Show the overlay once the UI is up.
    [[NSNotificationCenter defaultCenter]
        addObserverForName:UIApplicationDidBecomeActiveNotification
                    object:nil
                     queue:[NSOperationQueue mainQueue]
                usingBlock:^(NSNotification* _){ mcx_show_once(); }];

    // Fallback in case the notification was already sent before we loaded.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(6 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{ mcx_show_once(); });
}
