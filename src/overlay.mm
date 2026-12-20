// overlay.mm — floating overlay window above the Unity view (UIKit, no deps).
#import <UIKit/UIKit.h>
#include "overlay.h"
#include "features.h"
#include "config.h"

// Window that only captures touches landing on the panel; everything else
// falls through to the game underneath.
@interface MCXWindow : UIWindow
@property(nonatomic, weak) UIView* panel;
@end
@implementation MCXWindow
- (UIView*)hitTest:(CGPoint)point withEvent:(UIEvent*)event {
    UIView* hit = [super hitTest:point withEvent:event];
    if (self.panel && hit && [hit isDescendantOfView:self.panel]) return hit;
    return nil;
}
@end

@interface MCXController : UIViewController
@property(nonatomic, strong) UIView* panel;
@property(nonatomic, strong) UILabel* fpsValue;
@property(nonatomic, strong) UILabel* status;
@end

@implementation MCXController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.clearColor;

    UIView* p = [[UIView alloc] initWithFrame:CGRectMake(24, 80, 232, 176)];
    p.backgroundColor = [UIColor colorWithWhite:0.07 alpha:0.92];
    p.layer.cornerRadius = 12;
    p.layer.borderWidth = 1;
    p.layer.borderColor = [UIColor colorWithRed:0.85 green:0.70 blue:0.20 alpha:1].CGColor;
    self.panel = p;
    [self.view addSubview:p];

    UILabel* title = [[UILabel alloc] initWithFrame:CGRectMake(0, 6, 232, 22)];
    title.text = @"mcx";
    title.textColor = [UIColor colorWithRed:0.95 green:0.80 blue:0.25 alpha:1];
    title.textAlignment = NSTextAlignmentCenter;
    title.font = [UIFont boldSystemFontOfSize:16];
    [p addSubview:title];

    // Row 1: defog
    [p addSubview:[self labelAt:CGRectMake(14, 38, 120, 24) text:@"안개 제거"]];
    UISwitch* sDefog = [[UISwitch alloc] initWithFrame:CGRectMake(150, 34, 60, 30)];
    sDefog.on = mcx_get_defog() ? YES : NO;
    [sDefog addTarget:self action:@selector(onDefog:) forControlEvents:UIControlEventValueChanged];
    [p addSubview:sDefog];

    // Row 2: FPS on/off
    [p addSubview:[self labelAt:CGRectMake(14, 74, 120, 24) text:@"FPS 언락"]];
    UISwitch* sFps = [[UISwitch alloc] initWithFrame:CGRectMake(150, 70, 60, 30)];
    sFps.on = mcx_get_fps_on() ? YES : NO;
    [sFps addTarget:self action:@selector(onFps:) forControlEvents:UIControlEventValueChanged];
    [p addSubview:sFps];

    // Row 3: target FPS stepper
    [p addSubview:[self labelAt:CGRectMake(14, 110, 60, 24) text:@"target"]];
    self.fpsValue = [self labelAt:CGRectMake(74, 110, 48, 24) text:@""];
    [p addSubview:self.fpsValue];
    UIStepper* st = [[UIStepper alloc] initWithFrame:CGRectMake(132, 106, 90, 30)];
    st.minimumValue = MCX_FPS_MIN; st.maximumValue = MCX_FPS_MAX;
    st.stepValue = MCX_FPS_STEP; st.value = mcx_get_fps_target();
    [st addTarget:self action:@selector(onStep:) forControlEvents:UIControlEventValueChanged];
    [p addSubview:st];
    [self refreshFpsValue];

    // Status line
    self.status = [self labelAt:CGRectMake(10, 146, 212, 22) text:@""];
    self.status.font = [UIFont systemFontOfSize:11];
    self.status.textColor = [UIColor colorWithWhite:0.6 alpha:1];
    [p addSubview:self.status];

    UIPanGestureRecognizer* pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onPan:)];
    [p addGestureRecognizer:pan];

    [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(tick) userInfo:nil repeats:YES];
}

- (UILabel*)labelAt:(CGRect)f text:(NSString*)t {
    UILabel* l = [[UILabel alloc] initWithFrame:f];
    l.text = t; l.textColor = UIColor.whiteColor; l.font = [UIFont systemFontOfSize:14];
    return l;
}

- (void)refreshFpsValue { self.fpsValue.text = [NSString stringWithFormat:@"%d", mcx_get_fps_target()]; }
- (void)tick { self.status.text = [NSString stringWithUTF8String:mcx_status()]; }

- (void)onDefog:(UISwitch*)s { mcx_set_defog(s.on ? 1 : 0); }
- (void)onFps:(UISwitch*)s   { mcx_set_fps_on(s.on ? 1 : 0); }
- (void)onStep:(UIStepper*)s { mcx_set_fps_target((int)s.value); [self refreshFpsValue]; }

- (void)onPan:(UIPanGestureRecognizer*)g {
    CGPoint t = [g translationInView:self.view];
    self.panel.center = CGPointMake(self.panel.center.x + t.x, self.panel.center.y + t.y);
    [g setTranslation:CGPointZero inView:self.view];
}
@end

static MCXWindow* g_window = nil;

void mcx_overlay_show(void) {
    if (g_window) return;
    UIWindowScene* scene = nil;
    for (UIScene* s in UIApplication.sharedApplication.connectedScenes) {
        if ([s isKindOfClass:UIWindowScene.class] &&
            s.activationState == UISceneActivationStateForegroundActive) {
            scene = (UIWindowScene*)s; break;
        }
    }
    MCXWindow* w = scene ? [[MCXWindow alloc] initWithWindowScene:scene]
                         : [[MCXWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    w.frame = UIScreen.mainScreen.bounds;
    w.backgroundColor = UIColor.clearColor;
    w.windowLevel = UIWindowLevelAlert + 10;
    MCXController* c = [MCXController new];
    w.rootViewController = c;
    (void)c.view;               // force viewDidLoad so c.panel exists
    w.panel = c.panel;
    w.hidden = NO;              // show without becoming key (touches fall through)
    g_window = w;
}
