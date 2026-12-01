#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <dlfcn.h>

// Minimal runtime declarations to avoid private header dependency issues across iOS 17.x
@interface PHBottomBar : UIView
- (void)ld_updateDeclineButtonVisibility;
- (void)ld_handleDeclineTapped;


@property (nonatomic, assign) NSInteger currentState;
@property (nonatomic, strong, readonly) UIView *slidingButton;
@property (nonatomic, strong, readonly) UIButton *declineButton;
@end

@interface TUCall : NSObject
@property (nonatomic, assign, readonly) int status;
@end

@interface TUCallCenter : NSObject
+ (instancetype)sharedInstance;
- (TUCall *)incomingCall;
- (TUCall *)incomingVideoCall;
- (NSArray<TUCall *> *)currentAudioAndVideoCalls;
- (void)disconnectCall:(TUCall *)call;
- (void)disconnectCurrentCallAndActivateHeld;
@end

static const void *kLockDeclineButtonKey = &kLockDeclineButtonKey;

@interface LockDeclineButton : UIControl
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *tintOverlay;
@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, strong) UILabel *titleLabel;
@end

@implementation LockDeclineButton

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.translatesAutoresizingMaskIntoConstraints = NO;
        self.backgroundColor = [UIColor clearColor];

        // Subtle glassmorphic circular backing matching iOS 17 Contact Poster & Lock Screen UI
        UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark];
        _blurView = [[UIVisualEffectView alloc] initWithEffect:blur];
        _blurView.translatesAutoresizingMaskIntoConstraints = NO;
        _blurView.userInteractionEnabled = NO;
        _blurView.layer.cornerRadius = 33.0;
        _blurView.layer.masksToBounds = YES;
        [self addSubview:_blurView];

        // iOS system red tint overlay
        _tintOverlay = [[UIView alloc] init];
        _tintOverlay.translatesAutoresizingMaskIntoConstraints = NO;
        _tintOverlay.userInteractionEnabled = NO;
        _tintOverlay.backgroundColor = [UIColor colorWithRed:1.0 green:0.231 blue:0.188 alpha:0.86];
        _tintOverlay.layer.cornerRadius = 33.0;
        _tintOverlay.layer.borderWidth = 0.5;
        _tintOverlay.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.22].CGColor;
        [self addSubview:_tintOverlay];

        // SF Symbol phone.down.fill
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:25.0 weight:UIImageSymbolWeightMedium];
        UIImage *icon = [UIImage systemImageNamed:@"phone.down.fill" withConfiguration:config];
        _iconView = [[UIImageView alloc] initWithImage:icon];
        _iconView.translatesAutoresizingMaskIntoConstraints = NO;
        _iconView.tintColor = [UIColor whiteColor];
        _iconView.contentMode = UIViewContentModeScaleAspectFit;
        [self addSubview:_iconView];

        // Minimalist caption below circle
        _titleLabel = [[UILabel alloc] init];
        _titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
        _titleLabel.text = @"拒接";
        _titleLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.92];
        _titleLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightRegular];
        _titleLabel.textAlignment = NSTextAlignmentCenter;
        [self addSubview:_titleLabel];

        [NSLayoutConstraint activateConstraints:@[
            [_blurView.topAnchor constraintEqualToAnchor:self.topAnchor],
            [_blurView.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
            [_blurView.widthAnchor constraintEqualToConstant:66.0],
            [_blurView.heightAnchor constraintEqualToConstant:66.0],

            [_tintOverlay.topAnchor constraintEqualToAnchor:_blurView.topAnchor],
            [_tintOverlay.leadingAnchor constraintEqualToAnchor:_blurView.leadingAnchor],
            [_tintOverlay.trailingAnchor constraintEqualToAnchor:_blurView.trailingAnchor],
            [_tintOverlay.bottomAnchor constraintEqualToAnchor:_blurView.bottomAnchor],

            [_iconView.centerXAnchor constraintEqualToAnchor:_blurView.centerXAnchor],
            [_iconView.centerYAnchor constraintEqualToAnchor:_blurView.centerYAnchor],

            [_titleLabel.topAnchor constraintEqualToAnchor:_blurView.bottomAnchor constant:6.0],
            [_titleLabel.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
            [_titleLabel.bottomAnchor constraintEqualToAnchor:self.bottomAnchor]
        ]];

        // Soft shadow for readability over bright Contact Posters
        self.layer.shadowColor = [UIColor blackColor].CGColor;
        self.layer.shadowOpacity = 0.25;
        self.layer.shadowOffset = CGSizeMake(0, 4);
        self.layer.shadowRadius = 10.0;
    }
    return self;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.12 delay:0 options:UIViewAnimationOptionAllowUserInteraction animations:^{
        CGFloat scale = highlighted ? 0.90 : 1.0;
        self.transform = CGAffineTransformMakeScale(scale, scale);
        self.alpha = highlighted ? 0.85 : 1.0;
    } completion:nil];
}

@end

static void DisconnectIncomingCall(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        dlopen("/System/Library/PrivateFrameworks/TelephonyUtilities.framework/TelephonyUtilities", RTLD_LAZY);
    });

    Class callCenterCls = NSClassFromString(@"TUCallCenter");
    if (!callCenterCls || ![callCenterCls respondsToSelector:@selector(sharedInstance)]) {
        return;
    }

    TUCallCenter *center = [callCenterCls sharedInstance];
    TUCall *targetCall = nil;

    if ([center respondsToSelector:@selector(incomingCall)]) {
        targetCall = [center incomingCall];
    }
    if (!targetCall && [center respondsToSelector:@selector(incomingVideoCall)]) {
        targetCall = [center incomingVideoCall];
    }
    if (!targetCall && [center respondsToSelector:@selector(currentAudioAndVideoCalls)]) {
        for (TUCall *call in [center currentAudioAndVideoCalls]) {
            if ([call respondsToSelector:@selector(status)] && call.status == 4) { // Incoming ringing
                targetCall = call;
                break;
            }
        }
    }

    if (targetCall && [center respondsToSelector:@selector(disconnectCall:)]) {
        [center disconnectCall:targetCall];
    } else if ([center respondsToSelector:@selector(disconnectCurrentCallAndActivateHeld)]) {
        [center disconnectCurrentCallAndActivateHeld];
    }
}

static BOOL IsLockScreenSliderVisible(PHBottomBar *bar) {
    if ([bar respondsToSelector:@selector(slidingButton)]) {
        UIView *slider = bar.slidingButton;
        if (slider && !slider.hidden && slider.alpha > 0.05 && slider.superview != nil) {
            // Ensure no native decline button is already visible
            if ([bar respondsToSelector:@selector(declineButton)]) {
                UIButton *nativeDecline = bar.declineButton;
                if (nativeDecline && !nativeDecline.hidden && nativeDecline.alpha > 0.05 && nativeDecline.superview != nil) {
                    return NO;
                }
            }
            return YES;
        }
    }
    return NO;
}

%hook PHBottomBar

- (void)layoutSubviews {
    %orig;
    [self ld_updateDeclineButtonVisibility];
}

- (void)setCurrentState:(NSInteger)state animated:(BOOL)animated {
    %orig;
    [self ld_updateDeclineButtonVisibility];
}

%new
- (void)ld_updateDeclineButtonVisibility {
    BOOL shouldShow = IsLockScreenSliderVisible(self);
    LockDeclineButton *btn = objc_getAssociatedObject(self, kLockDeclineButtonKey);

    if (shouldShow) {
        if (!btn) {
            btn = [[LockDeclineButton alloc] initWithFrame:CGRectZero];
            [btn addTarget:self action:@selector(ld_handleDeclineTapped) forControlEvents:UIControlEventTouchUpInside];
            btn.alpha = 0.0;
            [self addSubview:btn];

            [NSLayoutConstraint activateConstraints:@[
                [btn.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
                [btn.bottomAnchor constraintEqualToAnchor:self.slidingButton.topAnchor constant:-22.0],
                [btn.widthAnchor constraintEqualToConstant:66.0]
            ]];

            objc_setAssociatedObject(self, kLockDeclineButtonKey, btn, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }

        if (btn.hidden || btn.alpha < 0.99) {
            btn.hidden = NO;
            [UIView animateWithDuration:0.20 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
                btn.alpha = 1.0;
            } completion:nil];
        }
    } else if (btn && !btn.hidden) {
        btn.hidden = YES;
        btn.alpha = 0.0;
    }
}

%new
- (void)ld_handleDeclineTapped {
    UIImpactFeedbackGenerator *haptic = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
    [haptic impactOccurred];
    DisconnectIncomingCall();
}

%end
