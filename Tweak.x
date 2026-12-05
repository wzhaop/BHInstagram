static void bh_hookAllTabBarClasses(void);
static void bh_scanWindowsForTabBar(void);
#import <objc/message.h>
static void bh_initSideloadFix(void);
#import <Security/Security.h>
#import "InstagramHeaders.h"
#import <substrate.h>
#import <objc/runtime.h>

@interface NSObject (BH457Compat)
- (id)imageURLForWidth:(CGFloat)width;
- (NSArray *)carouselMedia;
- (NSArray *)videoVersions;
- (NSURL *)videoURLForCurrentNetworkConditions;
- (id)hdProfilePicUrlInfo;
- (NSURL *)profilePicURL;
- (NSURL *)profilePicUrl;
@end

@interface _TtC19IGProfileNavigation34IGProfileNavigationItemsController : NSObject
@end

@interface _TtC17IGDogfoodingFirst41DogfoodingProductionLockoutViewController : UIViewController
@end

static id bh_safeValueForKey(id obj, NSString *key) {
    if (!obj || !key) return nil;
    @try {
        return [obj valueForKey:key];
    } @catch (NSException *e) {
        return nil;
    }
}

static NSURL *bh_extractURL(id obj) {
    if (!obj) return nil;
    if ([obj isKindOfClass:[NSURL class]]) return (NSURL *)obj;
    if ([obj isKindOfClass:[NSString class]]) return [NSURL URLWithString:(NSString *)obj];
    id inner = bh_safeValueForKey(obj, @"url");
    if ([inner isKindOfClass:[NSURL class]]) return (NSURL *)inner;
    if ([inner isKindOfClass:[NSString class]]) return [NSURL URLWithString:(NSString *)inner];
    return nil;
}


static BOOL shouldBeSeen = false;
static JGProgressHUD *hud;
static NSString *fileExtension;
static BOOL seenButtonEnabled() {
    return [[NSUserDefaults standardUserDefaults] boolForKey:@"seenButtonEnabled"];
}

void createDirectoryIfNotExists(NSURL *URL) {
    if (![URL checkResourceIsReachableAndReturnError:nil]) {
        [[NSFileManager defaultManager] createDirectoryAtURL:URL withIntermediateDirectories:YES attributes:nil error:nil];
    }
}

static BOOL isNotch() {
    return [[[UIApplication sharedApplication] keyWindow] safeAreaInsets].bottom > 0;
}

static UIAlertController * _Nonnull showDownloadMediaAlert(IGMedia *media,
                                                           id<BHDownloadDelegate> delegate,
                                                           NSInteger currentMediaIndex) {
    hud = [JGProgressHUD progressHUDWithStyle:JGProgressHUDStyleDark];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"BHInsta, Hi" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    if (!media) {
        [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
        return alert;
    }

    id targetItem = media;
    NSArray *items = ([media respondsToSelector:@selector(items)] ? media.items : nil);
    if (!items.count && [media respondsToSelector:@selector(carouselMedia)]) {
        items = [media carouselMedia];
    }
    if (items.count > 1) {
        NSInteger idx = (currentMediaIndex >= 0 && currentMediaIndex < (NSInteger)items.count) ? currentMediaIndex : 0;
        targetItem = items[idx];
    } else if (items.count == 1) {
        BOOL hasDirect = (([media respondsToSelector:@selector(video)] && media.video) ||
                          ([media respondsToSelector:@selector(photo)] && media.photo));
        if (!hasDirect) targetItem = items[0];
    }

    IGVideo *video = ([targetItem respondsToSelector:@selector(video)] ? [targetItem video] : nil);
    IGPhoto *photo = ([targetItem respondsToSelector:@selector(photo)] ? [targetItem photo] : nil);
    NSMutableSet *seenURLs = [NSMutableSet set];

    void (^addDownloadAction)(NSString *, NSURL *, NSString *) = ^(NSString *title, NSURL *url, NSString *ext) {
        if (!url || !url.absoluteString.length || [seenURLs containsObject:url.absoluteString]) return;
        [seenURLs addObject:url.absoluteString];
        [alert addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            fileExtension = ext;
            BHDownload *dwManager = [[BHDownload alloc] init];
            [dwManager downloadFileWithURL:url];
            [dwManager setDelegate:delegate];
            hud.textLabel.text = @"Downloading";
            [hud showInView:topMostController().view];
        }]];
    };

    if (video) {
        NSArray *videoVersions = bh_safeValueForKey(video, @"_videoVersionDictionaries");
        if (!videoVersions.count && [video respondsToSelector:@selector(videoVersions)]) {
            videoVersions = [video videoVersions];
        }
        for (id v in videoVersions) {
            NSURL *url = bh_extractURL(v);
            NSInteger w = [bh_safeValueForKey(v, @"width") integerValue];
            NSInteger h = [bh_safeValueForKey(v, @"height") integerValue];
            NSString *title = (w > 0 && h > 0)
                ? [NSString stringWithFormat:@"Download video - %ldx%ld", (long)w, (long)h]
                : @"Download video";
            addDownloadAction(title, url, @"mp4");
        }
        if (seenURLs.count == 0 && [video respondsToSelector:@selector(videoURLForCurrentNetworkConditions)]) {
            addDownloadAction(@"Download video (HD)", bh_extractURL([video videoURLForCurrentNetworkConditions]), @"mp4");
        }
        if (seenURLs.count == 0 && [video respondsToSelector:@selector(allVideoURLs)]) {
            for (id u in [video allVideoURLs]) {
                addDownloadAction(@"Download video", bh_extractURL(u), @"mp4");
            }
        }
    }

    if (photo && (!video || seenURLs.count == 0)) {
        NSArray *imgVersions = bh_safeValueForKey(photo, @"_originalImageVersions");
        if (!imgVersions.count) {
            imgVersions = bh_safeValueForKey(photo, @"_imageVersions");
        }
        for (id iv in imgVersions) {
            NSURL *url = bh_extractURL(iv);
            NSInteger w = [bh_safeValueForKey(iv, @"width") integerValue];
            NSInteger h = [bh_safeValueForKey(iv, @"height") integerValue];
            NSString *title = (w > 0 && h > 0)
                ? [NSString stringWithFormat:@"Download photo - %ldx%ld", (long)w, (long)h]
                : @"Download photo";
            addDownloadAction(title, url, @"png");
        }
        if (seenURLs.count == 0 && [photo respondsToSelector:@selector(imageURLForWidth:)]) {
            addDownloadAction(@"Download photo (HD)", bh_extractURL([photo imageURLForWidth:4096.0]), @"png");
        }
    }

    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    return alert;
}

static UIAlertController * _Nonnull showDownloadProfilePictureImage(IGUser *user, id<BHDownloadDelegate> delegate) {
    hud = [JGProgressHUD progressHUDWithStyle:JGProgressHUDStyleDark];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"BHInsta, Hi" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    
    [alert addAction:[UIAlertAction actionWithTitle:@"Download profile picture" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSURL *url = nil;
        if ([user respondsToSelector:@selector(hdProfilePicUrlInfo)]) {
            url = bh_extractURL([user hdProfilePicUrlInfo]);
        }
        if (!url && [user respondsToSelector:@selector(profilePicURL)]) {
            url = bh_extractURL([user profilePicURL]);
        }
        if (!url && [user respondsToSelector:@selector(profilePicUrl)]) {
            url = bh_extractURL([user profilePicUrl]);
        }
        if (!url) return;
        fileExtension = @"png";
        BHDownload *dwManager = [[BHDownload alloc] init];
        [dwManager downloadFileWithURL:url];
        [dwManager setDelegate:delegate];
        hud.textLabel.text = @"Downloading";
        [hud showInView:topMostController().view];
    }]];
    
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    return alert;
}
static void showConfirmation(void (^okHandler)(void)) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:nil message:@"Are you sure?" preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Yes" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        okHandler();
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"NO" style:UIAlertActionStyleCancel handler:nil]];
    
    [topMostController() presentViewController:alert animated:YES completion:nil];
}

static NSArray *removeAdsItemsInList(NSArray *list) {
    NSMutableArray *orig = [list mutableCopy];
    [orig enumerateObjectsWithOptions:NSEnumerationReverse usingBlock:^(id obj,
                                                                        NSUInteger idx,
                                                                        BOOL *stop) {
        
        if ([BHIManager removeSuggestedPost]) {
            if ([obj respondsToSelector:@selector(explorePostInFeed)] && [obj performSelector:@selector(explorePostInFeed)]) {
                [orig removeObjectAtIndex:idx];
            }
        }
        
        if (([obj isKindOfClass:%c(IGFeedItem)] && ([obj isSponsored] || [obj isSponsoredApp])) || [obj isKindOfClass:%c(IGAdItem)] || [obj isKindOfClass:%c(IGSundialViewerVideoCell)] || [obj isKindOfClass:%c(IGSundialAdsMultiAdsCell)] || [obj isKindOfClass:%c(IGSundialAdsVideoCell)]) {
            [orig removeObjectAtIndex:idx];
        }
    }];
    return [orig copy];
}

// App setup
%hook IGInstagramAppDelegate
- (_Bool)application:(UIApplication *)application didFinishLaunchingWithOptions:(id)arg2 {
    %orig;
    if (![[NSUserDefaults standardUserDefaults] objectForKey:@"BHInstaFirstRun"]) {
        [[NSUserDefaults standardUserDefaults] setValue:@"BHInstaFirstRun" forKey:@"BHInstaFirstRun"];
        [[NSUserDefaults standardUserDefaults] setBool:true forKey:@"hide_ads"];
        [[NSUserDefaults standardUserDefaults] setBool:true forKey:@"dw_videos"];
        [[NSUserDefaults standardUserDefaults] setBool:true forKey:@"save_profile"];
        [[NSUserDefaults standardUserDefaults] setBool:true forKey:@"remove_screenshot_alert"];
        [[NSUserDefaults standardUserDefaults] setBool:true forKey:@"show_like_count"];
        [[NSUserDefaults standardUserDefaults] setBool:true forKey:@"copy_description"];
        [[NSUserDefaults standardUserDefaults] setBool:true forKey:@"keep_deleted_message"];
    }
    [BHIManager cleanCache];
    return true;
}

static BOOL isAuthenticationShowed = FALSE;
- (void)applicationDidBecomeActive:(id)arg1 {
    %orig;
    
    if ([BHIManager Padlock] && !isAuthenticationShowed) {
        UIViewController *rootController = [[self window] rootViewController];
        SecurityViewController *securityViewController = [SecurityViewController new];
        securityViewController.modalPresentationStyle = UIModalPresentationOverFullScreen;
        [rootController presentViewController:securityViewController animated:YES completion:nil];
        isAuthenticationShowed = TRUE;
    }
}

- (void)applicationWillEnterForeground:(id)arg1 {
    %orig;
    isAuthenticationShowed = FALSE;
}
%end

// tweak settings
%hook IGProfileNavigationItemsController
- (void)_onSideTrayButton:(id)sender {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:nil message:@"Which settings you want?" preferredStyle:UIAlertControllerStyleActionSheet];
    [alert addAction:[UIAlertAction actionWithTitle:@"Instagram settings" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        %orig;
    }]];

    [alert addAction:[UIAlertAction actionWithTitle:@"BHInstagram settings" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        UINavigationController *navVC = [[UINavigationController alloc] initWithRootViewController:[[SettingsViewController alloc] init]];
        [topMostController() presentViewController:navVC animated:YES completion:nil];
    }]];
    
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [topMostController() presentViewController:alert animated:YES completion:nil];
}
%end

%hook IGTabBarController
- (void)_homeButtonLongPressed:(id)arg1 {
    UINavigationController *navVC = [[UINavigationController alloc] initWithRootViewController:[[SettingsViewController alloc] init]];
    [Vibration vibrateWithType:VibrationTypeSuccess];
    [self presentViewController:navVC animated:true completion:nil];
}
%end

%hook IGDirectMessageCell
- (void)configureWithViewModel:(id)viewModel ringViewSpecFactory:(id)specFactory launcherSet:(id)launcher {
    %orig(viewModel, specFactory, launcher);
    
    if (![viewModel conformsToProtocol:@protocol(IGDirectMessageViewModelProtocol)]) return;
    IGDirectUIMessageMetadata *metadata = [(id<IGDirectMessageViewModelProtocol>)viewModel messageMetadata];
    NSString *serverId = metadata.key.serverId;
    
    if ([[DeletedMessagesManager sharedManager] messageExistsWithID:serverId]) {
        UIButton *deletedButton = [UIButton buttonWithType:UIButtonTypeSystem];
        [deletedButton setImage:[UIImage systemImageNamed:@"trash.circle"] forState:UIControlStateNormal];
        [deletedButton setTintColor:UIColor.systemRedColor];
        [deletedButton setTranslatesAutoresizingMaskIntoConstraints:false];
        [self.contentView addSubview:deletedButton];
        
        [NSLayoutConstraint activateConstraints:@[
            [deletedButton.centerYAnchor constraintEqualToAnchor:self.contentViewForVisualMessageViewerPresentation.centerYAnchor],
            [deletedButton.leadingAnchor constraintEqualToAnchor:self.contentViewForVisualMessageViewerPresentation.trailingAnchor constant:8],
            [deletedButton.widthAnchor constraintEqualToConstant:20],
            [deletedButton.heightAnchor constraintEqualToConstant:20],
        ]];
        
        [deletedButton addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull action) {
            NSString *deletedMessageDate = [[DeletedMessagesManager sharedManager] dateForDeletedMessageWithID:serverId];
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"BHInsta, Hi" message:[NSString stringWithFormat:@"Message deleted at: %@",
                                                                                                           deletedMessageDate] preferredStyle:UIAlertControllerStyleAlert];
            [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
            [topMostController() presentViewController:alert animated:YES completion:nil];
        }] forControlEvents:UIControlEventTouchUpInside];
    }
}
%end

%hook IGDirectCache
- (void)_applyThreadUpdates:(NSArray *)updates toThreadWithId:(NSString *)threadId mutationId:(NSString *)mutationId sequenceId:(NSString *)sequenceId {
    if (![BHIManager keepDeletedMessage]) return %orig(updates,
                                                       threadId,
                                                       mutationId,
                                                       sequenceId);
    
    for (id update in updates) {
        if (![update isKindOfClass:%c(IGDirectThreadUpdate)]) return %orig(updates,
                                                                           threadId,
                                                                           mutationId,
                                                                           sequenceId);
        IGDirectThreadUpdate *threadUpdate = update;
        
        if (![threadUpdate valueForKey:@"_messageUpdate"]) return %orig(updates,
                                                                        threadId,
                                                                        mutationId,
                                                                        sequenceId);
        IGDirectMessageUpdate *messageUpdate = [threadUpdate valueForKey:@"_messageUpdate"];
        
        if (![messageUpdate valueForKey:@"_removeMessages_messageKeys"]) return %orig(updates,
                                                                                      threadId,
                                                                                      mutationId,
                                                                                      sequenceId);
        NSArray *removeMessages_messageKeys = [messageUpdate valueForKey:@"_removeMessages_messageKeys"];
        
        if (removeMessages_messageKeys.count == 0) return %orig(updates,
                                                                threadId,
                                                                mutationId,
                                                                sequenceId);
        
        for (id messageKey in removeMessages_messageKeys) {
            if (![messageKey isKindOfClass:%c(IGDirectMessageUpdateMessageKey)]) return %orig(updates,
                                                                                              threadId,
                                                                                              mutationId,
                                                                                              sequenceId);
            IGDirectMessageUpdateMessageKey *updateKey = messageKey;
            
            if (![updateKey valueForKey:@"_messageServerId"]) return %orig(updates,
                                                                           threadId,
                                                                           mutationId,
                                                                           sequenceId);
            
            NSString *MsgKey = [updateKey valueForKey:@"_messageServerId"];
            [[DeletedMessagesManager sharedManager] saveDeletedMessageWithID:MsgKey];
            return %orig(NULL, threadId, mutationId, sequenceId);
        }
    }
    return %orig(updates, threadId, mutationId, sequenceId);
}
%end

%hook IGDirectRealtimeIrisThreadDelta
+ (id)removeItemWithMessageId:(id)arg1 {
    if ([BHIManager keepDeletedMessage]) {
        arg1 = NULL;
    }
    return %orig(arg1);
}
%end
%hook IGDirectMessageUpdate
+ (id)removeMessageWithMessageId:(id)arg1{
    if ([BHIManager keepDeletedMessage]) {
        arg1 = NULL;
    }
    return %orig(arg1);
}
%end
%hook IGDirectThreadViewListAdapterDataSource
- (BOOL)shouldUpdateLastSeenMessage {
    if ([BHIManager hideLastSeen]) {
        if (!seenButtonEnabled()) {
            return %orig;
        }
        return false;
    }
    return %orig;
}
%end
%hook IGDirectMessageMarkType
+ (id)visualItemScreenshotted {
    if ([BHIManager noScreenShotAlert]) {
        return nil;
    }
    return %orig;
}
%end
%hook IGStoryPhotoView
- (void)progressImageView:(id)arg1 didLoadImage:(id)arg2 loadSource:(id)arg3 networkRequestSummary:(id)arg4 {
    if ([BHIManager unlimtedReply]) {} else {
        return %orig;
    }
}
%end

// seen button
%hook IGTallNavigationBarView
- (void)setRightBarButtonItems:(NSArray <UIBarButtonItem *> *)items {
    NSMutableArray *new_items = [items mutableCopy];
    
    if ([BHIManager hideLastSeen]) {
        UIBarButtonItem *seenButton = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"eye.fill"] style:UIBarButtonItemStylePlain target:self action:@selector(seenButtonHandler:)];
        [new_items addObject:seenButton];
        
        if (seenButtonEnabled()) {
            [seenButton setImage:[UIImage systemImageNamed:@"eye.slash.fill"]];
        } else {
            [seenButton setImage:[UIImage systemImageNamed:@"eye.fill"]];
        }
    }
    
    %orig([new_items copy]);
}
%new - (void)seenButtonHandler:(UIBarButtonItem *)sender {
    if (seenButtonEnabled()) {
        [sender setImage:[UIImage systemImageNamed:@"eye.fill"]];
        [[NSUserDefaults standardUserDefaults] setBool:false forKey:@"seenButtonEnabled"];
    } else {
        [sender setImage:[UIImage systemImageNamed:@"eye.slash.fill"]];
        [[NSUserDefaults standardUserDefaults] setBool:true forKey:@"seenButtonEnabled"];
    }
}
%end

// copy text
%hook IGCoreTextView
- (id)initWithWidth:(CGFloat)width {
    self = %orig;
    if ([BHIManager copyDecription]) {
        [self addHandleLongPress];
    }
    return self;
}
%new - (void)addHandleLongPress {
    UILongPressGestureRecognizer *longPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
    longPress.minimumPressDuration = 0.3;
    [self addGestureRecognizer:longPress];
}

%new - (void)handleLongPress:(UILongPressGestureRecognizer *)sender {
    if (sender.state == UIGestureRecognizerStateBegan) {
        UIPasteboard *pasteboard = [UIPasteboard generalPasteboard];
        pasteboard.string = self.text;
        
    }
}
%end


// Copy Bio
%hook IGProfileBioView
- (void)_handleLongPressOnBio:(UILongPressGestureRecognizer *)arg1 {
    %orig(arg1);
    if (arg1.state == UIGestureRecognizerStateBegan) {
        IGCoreTextView *bioTextView = [self valueForKey:@"_infoLabelView"];
        NSString *bioText = bioTextView.text;
        UIPasteboard *pasteboard = [UIPasteboard generalPasteboard];
        
        [Vibration vibrateWithType:VibrationTypeSuccess];
        pasteboard.string = bioText;
    }
}
%end

// Follow Confirm

%hook IGFollowController
-(void)_didPressFollowButton {
    NSInteger UserFollowStatus = self.user.followStatus;
    if ([BHIManager followConfirmation]) {
        if (UserFollowStatus == 2){
            showConfirmation(^(void) { %orig; });
        }else {
            %orig;
            
        }
    }else {
        return %orig;
    }
    
}
%end

// like confirm
%hook IGUFIInteractionCountsView
- (void)_onLikeButtonPressed:(id)arg1 {
    if ([BHIManager likeConfirmation]) {
        showConfirmation(^(void) { %orig; });
    } else {
        return %orig;
    }
}
%end
%hook IGFeedPhotoView
- (void)_onDoubleTap:(id)arg1 {
    if ([BHIManager likeConfirmation]) {
        showConfirmation(^(void) { %orig; });
    } else {
        return %orig;
    }
}
%end
%hook IGFeedItemVideoView
- (void)_handleOverlayDoubleTap {
    if ([BHIManager likeConfirmation]) {
        showConfirmation(^(void) { %orig; });
    } else {
        return %orig;
    }
}
%end
%hook IGSundialViewerVideoCell
- (void)_handleDoubleTap:(id)arg1 {
    if ([BHIManager likeConfirmation]) {
        showConfirmation(^(void) { %orig; });
    } else {
        return %orig;
    }
}
%end
%hook IGSundialViewerLikeButton
- (void)touchDetector:(id)arg1 touchesEnded:(id)arg2 withEvent:(id)arg3 {
    if ([BHIManager likeConfirmation]) {
        showConfirmation(^(void) { %orig; });
    } else {
        return %orig;
    }
}
%end
%hook IGCommentCell
- (void)_didDoubleTap:(id)arg1 {
    if ([BHIManager likeConfirmation]) {
        showConfirmation(^(void) { %orig; });
    } else {
        return %orig;
    }
}
- (void)contentView:(id)arg1 didTapOnLikeButton:(id)arg2 {
    if ([BHIManager likeConfirmation]) {
        showConfirmation(^(void) { %orig; });
    } else {
        return %orig;
    }
}
%end

// Like Confirm For Reels
%hook IGSundialViewerVerticalUFI
-(void)_didTapLikeButton:(id)arg1 {
    if ([BHIManager likeConfirmation]) {
        showConfirmation(^(void) { %orig; });
    } else {
        return %orig;
    }
}
%end



// Hide Ads
%hook IGMainFeedListAdapterDataSource
- (NSArray *)objectsForListAdapter:(id)arg1 {
    if ([BHIManager hideAds]) {
        return removeAdsItemsInList(%orig);
    }
    return %orig;
}
%end

%hook IGSundialFeedDataSource
- (NSArray *)objectsForListAdapter:(id)arg1 {
    if ([BHIManager hideAds]) {
        return removeAdsItemsInList(%orig);
    }
    return %orig;
}
%end

%hook IGVideoFeedViewController
- (NSArray *)objectsForListAdapter:(id)arg1 {
    if ([BHIManager hideAds]) {
        return removeAdsItemsInList(%orig);
    }
    return %orig;
}
%end

%hook IGListAdapter
- (void)setRegisteredCellIdentifiers:(NSArray *)cellIdentifiers {
    NSArray *filteredIdentifiers = removeAdsItemsInList(cellIdentifiers);
    %orig(filteredIdentifiers);
}
%end

%hook IGChainingFeedViewController
- (NSArray *)objectsForListAdapter:(id)arg1 {
    if ([BHIManager hideAds]) {
        return removeAdsItemsInList(%orig);
    }
    return %orig;
}
%end

%hook IGStoryAdPool
- (id)initWithUserSession:(id)arg1 {
    if ([BHIManager hideAds]) {
        return nil;
    }
    return %orig;
}
%end

%hook IGStoryAdsManager
- (id)initWithUserSession:(id)arg1 storyViewerLoggingContext:(id)arg2 storyFullscreenSectionLoggingContext:(id)arg3 viewController:(id)arg4 {
    if ([BHIManager hideAds]) {
        return nil;
    }
    return %orig;
}
%end

%hook IGStoryAdsFetcher
- (id)initWithUserSession:(id)arg1 delegate:(id)arg2 {
    if ([BHIManager hideAds]) {
        return nil;
    }
    return %orig;
}
%end

// IG 148.0
%hook IGStoryAdsResponseParser
- (id)parsedObjectFromResponse:(id)arg1 {
    if ([BHIManager hideAds]) {
        return nil;
    }
    return %orig;
}

- (id)initWithReelStore:(id)arg1 {
    if ([BHIManager hideAds]) {
        return nil;
    }
    return %orig;
}
%end

%hook IGStoryAdsOptInTextView
- (id)initWithBrandedContentStyledString:(id)arg1 sponsoredPostLabel:(id)arg2 {
    if ([BHIManager hideAds]) {
        return nil;
    }
    return %orig;
}
%end

%hook IGSundialAdsResponseParser
- (id)parsedObjectFromResponse:(id)arg1 {
    if ([BHIManager hideAds]) {
        return nil;
    }
    return %orig;
}

- (id)initWithMediaStore:(id)arg1 userStore:(id)arg2 {
    if ([BHIManager hideAds]) {
        return nil;
    }
    return %orig;
}
%end

// Save Media
%hook IGUFIInteractionCountsView
- (void)layoutSubviews {
    %orig;
    if ([BHIManager downloadVideos]) {
        [self setupBHInsta];
    }
}
%new - (void)setupBHInsta {
    // Prevent duplicate buttons by checking if it already exists
    if ([self viewWithTag:999] != nil) {
        return;
    }
    
    if (![self valueForKey:@"_sendView"]) return;
    UIView *sendView = [self valueForKey:@"_sendView"];
    
    UIButton *downloadButton = [UIButton buttonWithType:UIButtonTypeSystem];
    downloadButton.tag = 999;
    [downloadButton setTintColor:UIColor.labelColor];
    [downloadButton setImage:[UIImage systemImageNamed:@"arrow.down"] forState:UIControlStateNormal];
    downloadButton.layer.shadowColor = [UIColor blackColor].CGColor;
    downloadButton.layer.shadowOpacity = 0.4;
    downloadButton.layer.shadowOffset = CGSizeMake(-2, 0);
    downloadButton.layer.shadowRadius = 3;
    downloadButton.layer.masksToBounds = NO;
    [downloadButton setTranslatesAutoresizingMaskIntoConstraints:false];
    
    [downloadButton addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull action) {
        if (![self.delegate isKindOfClass:%c(IGFeedItemUFICell)]) return;
        IGFeedItemUFICell *cell = self.delegate;
        if (![cell.delegate isKindOfClass:%c(IGFeedItemUFICellConfigurableDelegateImpl)]) return;
        IGFeedItemUFICellConfigurableDelegateImpl *delegateImpl = cell.delegate;
        if (![delegateImpl valueForKey:@"_media"]) return;
        IGMedia *currentMedia = [delegateImpl valueForKey:@"_media"];
        UIAlertController *alert = showDownloadMediaAlert(currentMedia, self, cell.pageControlCurrentPage);
        [topMostController() presentViewController:alert animated:YES completion:nil];
    }] forControlEvents:UIControlEventTouchUpInside];
    
    [self addSubview:downloadButton];
    [NSLayoutConstraint activateConstraints:@[
        [downloadButton.topAnchor constraintEqualToAnchor:self.sendButton.topAnchor],
        [downloadButton.leadingAnchor constraintEqualToAnchor:sendView.trailingAnchor],
        [downloadButton.widthAnchor constraintEqualToConstant:40],
        [downloadButton.heightAnchor constraintEqualToConstant:40]
    ]];
}
%new - (void)downloadProgress:(float)progress {
    hud.detailTextLabel.text = [BHIManager getDownloadingPersent:progress];
}
%new - (void)downloadDidFinish:(NSURL *)filePath Filename:(NSString *)fileName {
    NSString *DocPath = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory,
                                                            NSUserDomainMask,
                                                            true).firstObject;
    NSFileManager *manager = [NSFileManager defaultManager];
    NSURL *newFilePath = [[NSURL fileURLWithPath:DocPath] URLByAppendingPathComponent:[NSString stringWithFormat:@"%@.%@",
                                                                                       NSUUID.UUID.UUIDString,
                                                                                       fileExtension]];
    [manager moveItemAtURL:filePath toURL:newFilePath error:nil];
    
    [hud dismiss];
    [BHIManager showSaveVC:newFilePath];
}
%new - (void)downloadDidFailureWithError:(NSError *)error {
    if (error) {
        [hud dismiss];
    }
}
%end

%hook IGSundialViewerVerticalUFI
- (void)configureWithViewModel:(IGSundialViewerUFIViewModel *)viewModel {
    %orig;
    if ([BHIManager downloadVideos]) {
        [self setupBHInsta];
    }
}
%new - (void)setupBHInsta {
    // Prevent duplicate buttons by checking if it already exists
    if ([self viewWithTag:999] != nil) {
        return;
    }

    UIButton *downloadButton = [UIButton buttonWithType:UIButtonTypeSystem];
    downloadButton.tag = 999;
    [downloadButton setTintColor:UIColor.labelColor];
    [downloadButton setImage:[UIImage systemImageNamed:@"arrow.down"] forState:UIControlStateNormal];
    [downloadButton setTranslatesAutoresizingMaskIntoConstraints:false];
    downloadButton.layer.shadowColor = [UIColor blackColor].CGColor;
    downloadButton.layer.shadowOpacity = 0.4;
    downloadButton.layer.shadowOffset = CGSizeMake(-2, 0);
    downloadButton.layer.shadowRadius = 3;
    downloadButton.layer.masksToBounds = NO;

    [downloadButton addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull action) {
        if ([self.delegate isKindOfClass:%c(IGSundialViewerControlsOverlayView)]) {
            IGSundialViewerControlsOverlayView *delegate = self.delegate;
            UIAlertController *alert = showDownloadMediaAlert(delegate.media, self, 0);
            [topMostController() presentViewController:alert animated:YES completion:nil];
        } else if ([self.delegate isKindOfClass:%c(_TtC30IGSundialViewerControlsOverlay40IGSundialViewerModernControlsOverlayView)]) {
            _TtC30IGSundialViewerControlsOverlay40IGSundialViewerModernControlsOverlayView *delegate = self.delegate;
            UIAlertController *alert = showDownloadMediaAlert(delegate.media, self, 0);
            [topMostController() presentViewController:alert animated:YES completion:nil];
        } else if ([self.delegate isKindOfClass:%c(_TtC30IGSundialViewerControlsOverlay34IGSundialViewerControlsOverlayView)]) {
            _TtC30IGSundialViewerControlsOverlay34IGSundialViewerControlsOverlayView *delegate = self.delegate;
            UIAlertController *alert = showDownloadMediaAlert(delegate.media, self, 0);
            [topMostController() presentViewController:alert animated:YES completion:nil];
        }
    }] forControlEvents:UIControlEventTouchUpInside];


        [self addSubview:downloadButton];
        [self addSubview:downloadButton];
        
    [self addSubview:downloadButton];
        
    [NSLayoutConstraint activateConstraints:@[
        [downloadButton.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
        [downloadButton.bottomAnchor constraintEqualToAnchor:self.ufiLikeButton.topAnchor],
        [downloadButton.widthAnchor constraintEqualToConstant:44],
        [downloadButton.heightAnchor constraintEqualToConstant:44],
    ]];
}
%new - (void)downloadProgress:(float)progress {
    hud.detailTextLabel.text = [BHIManager getDownloadingPersent:progress];
}
%new - (void)downloadDidFinish:(NSURL *)filePath Filename:(NSString *)fileName {
    NSString *DocPath = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory,
                                                            NSUserDomainMask,
                                                            true).firstObject;
    NSFileManager *manager = [NSFileManager defaultManager];
    NSURL *newFilePath = [[NSURL fileURLWithPath:DocPath] URLByAppendingPathComponent:[NSString stringWithFormat:@"%@.%@",
                                                                                       NSUUID.UUID.UUIDString,
                                                                                       fileExtension]];
    [manager moveItemAtURL:filePath toURL:newFilePath error:nil];
    
    [hud dismiss];
    [BHIManager showSaveVC:newFilePath];
}
%new - (void)downloadDidFailureWithError:(NSError *)error {
    if (error) {
        [hud dismiss];
    }
}
%end


%hook IGStoryFullscreenSectionController
- (void)advanceToNextItemWithNavigationAction:(NSInteger)arg1 {
    if (arg1 == 5 && [BHIManager disableAutoAdvance]) {
        return;
    }
    
    return %orig;
}
%end

%hook IGStoryFullscreenCell
- (id)initWithFrame:(CGRect)arg1 {
    id orig = %orig;
    [self setupBHInsta];
    return orig;
}
%new - (void)setupBHInsta {
    UIButton *downloadButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [downloadButton setTintColor:UIColor.labelColor];
    [downloadButton setImage:[UIImage systemImageNamed:@"arrow.down"] forState:UIControlStateNormal];
    downloadButton.layer.shadowColor = [UIColor blackColor].CGColor;
    downloadButton.layer.shadowOpacity = 0.4;
    downloadButton.layer.shadowOffset = CGSizeMake(-2, 0);
    downloadButton.layer.shadowRadius = 3;
    downloadButton.layer.masksToBounds = NO;
    [downloadButton setTranslatesAutoresizingMaskIntoConstraints:false];
    
    UIButton *seenButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [seenButton addTarget:self action:@selector(seenButtonPressed:) forControlEvents:UIControlEventTouchUpInside];
    [seenButton setTintColor:UIColor.labelColor];
    [seenButton setImage:[UIImage systemImageNamed:@"eye"] forState:UIControlStateNormal];
    seenButton.layer.shadowColor = [UIColor blackColor].CGColor;
    seenButton.layer.shadowOpacity = 0.4;
    seenButton.layer.shadowOffset = CGSizeMake(-2, 0);
    seenButton.layer.shadowRadius = 3;
    seenButton.layer.masksToBounds = NO;
    [seenButton setTranslatesAutoresizingMaskIntoConstraints:false];
    
    if (NO && [BHIManager downloadVideos]) {
        [self addSubview:downloadButton];
        [NSLayoutConstraint activateConstraints:@[
            [downloadButton.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-105],
            [downloadButton.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-8],
            [downloadButton.widthAnchor constraintEqualToConstant:30],
            [downloadButton.heightAnchor constraintEqualToConstant:30]
        ]];
    }
    if ([BHIManager noSeenReceipt]) {
        [self addSubview:seenButton];
        [NSLayoutConstraint activateConstraints:@[
            [seenButton.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-105],
            [seenButton.trailingAnchor constraintEqualToAnchor:downloadButton.leadingAnchor constant:-20],
            [seenButton.widthAnchor constraintEqualToConstant:30],
            [seenButton.heightAnchor constraintEqualToConstant:30],
        ]];
    }
    
    UIAction *downloadAction = [UIAction actionWithHandler:^(__kindof UIAction * _Nonnull action) {
        if (![self.delegate isKindOfClass:%c(IGStoryFullscreenSectionController)]) return;
        IGStoryFullscreenSectionController *firstDelegate = self.delegate;
        [firstDelegate fullscreenOverlay:nil didLongPressWithGesture:nil];
        if (![firstDelegate.currentStoryItem isKindOfClass:%c(IGMedia)]) return;
        IGMedia *currentMedia = firstDelegate.currentStoryItem;
        
        UIAlertController *alert = showDownloadMediaAlert(currentMedia, self, 0);
        [topMostController() presentViewController:alert animated:YES completion:nil];
    }];
    [downloadButton addAction:downloadAction forControlEvents:UIControlEventTouchUpInside];
}

%new - (void)seenButtonPressed:(UIButton *)sender {
    if (![self.delegate isKindOfClass:%c(IGStoryFullscreenSectionController)]) return;
    IGStoryFullscreenSectionController *firstDelegate = self.delegate;
    if (![firstDelegate.delegate isKindOfClass:%c(IGStoryViewerViewController)]) return;
    IGStoryViewerViewController *secondDelegate = firstDelegate.delegate;
    
    [Vibration vibrateWithType:VibrationTypeSuccess];
    shouldBeSeen = true;
    [secondDelegate fullscreenSectionController:firstDelegate didMarkItemAsSeen:[firstDelegate currentStoryItem]];
    [firstDelegate fullscreenOverlayDidTapNextStoryButton:nil];
}

%new - (void)downloadProgress:(float)progress {
    hud.detailTextLabel.text = [BHIManager getDownloadingPersent:progress];
}
%new - (void)downloadDidFinish:(NSURL *)filePath Filename:(NSString *)fileName {
    NSString *DocPath = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory,
                                                            NSUserDomainMask,
                                                            true).firstObject;
    NSFileManager *manager = [NSFileManager defaultManager];
    NSURL *newFilePath = [[NSURL fileURLWithPath:DocPath] URLByAppendingPathComponent:[NSString stringWithFormat:@"%@.%@",
                                                                                       NSUUID.UUID.UUIDString,
                                                                                       fileExtension]];
    [manager moveItemAtURL:filePath toURL:newFilePath error:nil];
    
    [hud dismiss];
    [BHIManager showSaveVC:newFilePath];
}
%new - (void)downloadDidFailureWithError:(NSError *)error {
    if (error) {
        [hud dismiss];
    }
}
%end

%hook IGStoryViewerViewController
- (void)fullscreenSectionController:(id)arg1 didMarkItemAsSeen:(id)arg2 {
    if (![BHIManager noSeenReceipt]) return %orig;
    if (shouldBeSeen) {
        shouldBeSeen = false;
        return %orig;
    }
    return;
}
%end

// Show Profile image
%hook IGProfilePictureImageView
- (id)initWithFrame:(CGRect)frame imagePriority:(NSInteger)imagePriority placeholderImage:(id)placeholderImage buttonDisabled:(BOOL)buttonDisabled loggingEnabled:(BOOL)loggingEnabled {
    self = %orig(frame, imagePriority, placeholderImage, buttonDisabled, loggingEnabled);
    if (self) {
        if (![BHIManager profileImageSave]) return self;
        
        UILongPressGestureRecognizer *longPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
        longPress.minimumPressDuration = 0.3;
        [self addGestureRecognizer:longPress];
    }
    return self;
}
%new - (void)handleLongPress:(UILongPressGestureRecognizer *)sender {
    if (sender.state == UIGestureRecognizerStateBegan) {
        UIAlertController *alert = showDownloadProfilePictureImage(self.user, self);
        [topMostController() presentViewController:alert animated:YES completion:nil];
    }
}
%new - (void)downloadProgress:(float)progress {
    hud.detailTextLabel.text = [BHIManager getDownloadingPersent:progress];
}
%new - (void)downloadDidFinish:(NSURL *)filePath Filename:(NSString *)fileName {
    NSString *DocPath = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, true).firstObject;
    NSFileManager *manager = [NSFileManager defaultManager];
    NSURL *newFilePath = [[NSURL fileURLWithPath:DocPath] URLByAppendingPathComponent:[NSString stringWithFormat:@"%@.png", NSUUID.UUID.UUIDString]];
    [manager moveItemAtURL:filePath toURL:newFilePath error:nil];
    
    [hud dismiss];
    [BHIManager showSaveVC:newFilePath];
}
%new - (void)downloadDidFailureWithError:(NSError *)error {
    if (error) {
        [hud dismiss];
    }
}
%end

// show like count
%hook IGFeedItem
- (id)buildLikeCellStyledStringWithIcon:(id)arg1 andText:(id)arg2 style:(id)arg3 {
    if ([BHIManager showLikeCount]) {
        NSNumberFormatter *formatter = [NSNumberFormatter new];
        [formatter setNumberStyle:NSNumberFormatterDecimalStyle];
        NSString *formatted = [formatter stringFromNumber:[NSNumber numberWithInteger:self.likeCount]];
        NSString *newArg2 = [NSString stringWithFormat:@"%@ (%@)",
                             arg2 ?: @"Liked:",
                             formatted];
        return %orig(arg1, newArg2, arg3);
    }
    
    return %orig(arg1, arg2, arg3);
}
%end

// for instagram v178.0
%hook IGFeedItemLikeCountCell
+ (IGStyledString *)buildStyledStringWithMedia:(IGMedia *)arg1 feedItemRow:(id)arg2 pageCellState:(id)arg3 configuration:(id)arg4 feedConfiguration:(id)arg5 contentWidth:(double)arg6 textWidth:(double)arg7 combinedContextOptions:(long long)arg8 userSession:(id)arg9 {
    IGStyledString *orig = %orig;
    if ([BHIManager showLikeCount]) {
        if (orig != nil
            && orig.attributedString != nil
            && orig.attributedString.string != nil
            && ![orig.attributedString.string containsString:@"("]
            && ![orig.attributedString.string containsString:@")"]) {
            NSNumberFormatter *formatter = [NSNumberFormatter new];
            [formatter setNumberStyle:NSNumberFormatterDecimalStyle];
            NSString *formatted = [formatter stringFromNumber:[NSNumber numberWithInteger:arg1.likeCount]];
            [orig appendString:[NSString stringWithFormat:@" (%@)", formatted]];
        }
    }
    
    return orig;
}
%end

%hook HBForceCepheiPrefs
+ (BOOL)forceCepheiPrefsWhichIReallyNeedToAccessAndIKnowWhatImDoingISwear {
    return YES;
}
%end


// Enable all these lines of code if you want to compile for sideload
// NSString *keychainAccessGroup;
// NSURL *fakeGroupContainerURL;

// void loadKeychainAccessGroup() {
//     NSDictionary* dummyItem = @{
//         (__bridge id)kSecClass : (__bridge id)kSecClassGenericPassword,
//         (__bridge id)kSecAttrAccount : @"dummyItem",
//         (__bridge id)kSecAttrService : @"dummyService",
//         (__bridge id)kSecReturnAttributes : @YES,
//     };

//     CFTypeRef result;
//     OSStatus ret = SecItemCopyMatching((__bridge CFDictionaryRef)dummyItem, &result);
//     if (ret == -25300) {
//         ret = SecItemAdd((__bridge CFDictionaryRef)dummyItem, &result);
//     }

//     if (ret == 0 && result) {
//         NSDictionary* resultDict = (__bridge id)result;
//         keychainAccessGroup = resultDict[(__bridge id)kSecAttrAccessGroup];
//         NSLog(@"loaded keychainAccessGroup: %@", keychainAccessGroup);
//     }
// }

// %hook NSFileManager
// - (NSURL *)containerURLForSecurityApplicationGroupIdentifier:(NSString*)groupIdentifier {
//     NSURL *fakeURL = [fakeGroupContainerURL URLByAppendingPathComponent:groupIdentifier];
//     createDirectoryIfNotExists(fakeURL);
//     createDirectoryIfNotExists([fakeURL URLByAppendingPathComponent:@"Library"]);
//     createDirectoryIfNotExists([fakeURL URLByAppendingPathComponent:@"Library/Caches"]);

//     return fakeURL;
// }
// %end

// %hook FBSDKKeychainStore
// - (NSString*)accessGroup{
//     return keychainAccessGroup;
// }
// %end

// %hook FBKeychainItemController
// - (NSString*)accessGroup {
//     return keychainAccessGroup;
// }
// %end

// %hook UICKeyChainStore
// - (NSString*)accessGroup {
//     return keychainAccessGroup;
// }
// %end

%ctor {
    bh_initSideloadFix();
    bh_hookAllTabBarClasses();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        bh_hookAllTabBarClasses();
        bh_scanWindowsForTabBar();
    });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        bh_hookAllTabBarClasses();
        bh_scanWindowsForTabBar();
    });
    // fakeGroupContainerURL = [NSURL fileURLWithPath:[NSHomeDirectory() stringByAppendingPathComponent:@"Documents/FakeGroupContainers"] isDirectory:YES];
    // loadKeychainAccessGroup();
    
    %init;
}

// === 457 适配补丁：恢复“我的”页面右上角 BH 设置入口 ===
%hook _TtC19IGProfileNavigation34IGProfileNavigationItemsController
- (void)onSideTrayButton {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:nil message:@"Which settings you want?" preferredStyle:UIAlertControllerStyleActionSheet];
    [alert addAction:[UIAlertAction actionWithTitle:@"Instagram settings" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        %orig;
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"BHInstagram settings" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        UINavigationController *navVC = [[UINavigationController alloc] initWithRootViewController:[[SettingsViewController alloc] init]];
        [topMostController() presentViewController:navVC animated:YES completion:nil];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [topMostController() presentViewController:alert animated:YES completion:nil];
}
%end
// === 457 适配补丁：全功能修复 v2 ===

// ------------------------------------------------------------
// 1. SideStore 免重登修复（Keychain 合法访问组接管 + AppGroup 本地持久化）
// ------------------------------------------------------------
static NSString *bh_keychainAccessGroup = nil;
static NSURL *bh_fakeGroupBaseURL = nil;

static void bh_probeKeychainAccessGroup(void) {
    NSDictionary *query = @{
        (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
        (__bridge id)kSecAttrAccount: @"bh_kc_probe_acct",
        (__bridge id)kSecAttrService: @"bh_kc_probe_svc",
        (__bridge id)kSecReturnAttributes: @YES
    };
    CFTypeRef result = NULL;
    OSStatus status = SecItemCopyMatching((__bridge CFDictionaryRef)query, &result);
    if (status == errSecItemNotFound) {
        NSMutableDictionary *addQ = [query mutableCopy];
        addQ[(__bridge id)kSecValueData] = [@"1" dataUsingEncoding:NSUTF8StringEncoding];
        status = SecItemAdd((__bridge CFDictionaryRef)addQ, &result);
    }
    if (status == errSecSuccess && result && CFGetTypeID(result) == CFDictionaryGetTypeID()) {
        NSDictionary *dict = (__bridge_transfer NSDictionary *)result;
        NSString *grp = dict[(__bridge id)kSecAttrAccessGroup];
        if ([grp isKindOfClass:[NSString class]] && grp.length > 0) {
            bh_keychainAccessGroup = [grp copy];
        }
    } else if (result) {
        CFRelease(result);
    }
    SecItemDelete((__bridge CFDictionaryRef)@{
        (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
        (__bridge id)kSecAttrAccount: @"bh_kc_probe_acct",
        (__bridge id)kSecAttrService: @"bh_kc_probe_svc"
    });
}

static void bh_patchKeychainGettersAndSetters(void) {
    if (!bh_keychainAccessGroup.length) return;
    unsigned int clsCount = 0;
    Class *classes = objc_copyClassList(&clsCount);
    if (!classes) return;

    NSArray<NSString *> *getterNames = @[@"accessGroup", @"keychainAccessGroup", @"sharedAccessGroup"];
    SEL setAccessGroupSel = @selector(setAccessGroup:);

    for (unsigned int i = 0; i < clsCount; i++) {
        Class cls = classes[i];
        const char *name = class_getName(cls);
        if (!name) continue;
        if (!strstr(name, "Keychain") && !strstr(name, "KeyChain")) continue;

        for (NSString *gName in getterNames) {
            SEL sel = NSSelectorFromString(gName);
            Method m = class_getInstanceMethod(cls, sel);
            if (m && method_getNumberOfArguments(m) == 2) {
                char retType[16] = {0};
                method_getReturnType(m, retType, sizeof(retType));
                if (retType[0] == '@') {
                    IMP newImp = imp_implementationWithBlock(^NSString *(id _self) {
                        return bh_keychainAccessGroup;
                    });
                    method_setImplementation(m, newImp);
                }
            }
        }

        Method sm = class_getInstanceMethod(cls, setAccessGroupSel);
        if (sm && method_getNumberOfArguments(sm) == 3) {
            IMP origImp = method_getImplementation(sm);
            IMP newImp = imp_implementationWithBlock(^(id _self, id grp) {
                ((void(*)(id, SEL, id))origImp)(_self, setAccessGroupSel, bh_keychainAccessGroup);
            });
            method_setImplementation(sm, newImp);
        }
    }
    free(classes);
}

static void bh_initSideloadFix(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSString *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
        if (docs.length) {
            bh_fakeGroupBaseURL = [NSURL fileURLWithPath:[docs stringByAppendingPathComponent:@"FakeGroupContainers"] isDirectory:YES];
            [[NSFileManager defaultManager] createDirectoryAtURL:bh_fakeGroupBaseURL withIntermediateDirectories:YES attributes:nil error:nil];
        }
        bh_probeKeychainAccessGroup();
        bh_patchKeychainGettersAndSetters();
    });
}

%hook NSFileManager
- (NSURL *)containerURLForSecurityApplicationGroupIdentifier:(NSString *)groupIdentifier {
    NSURL *origURL = %orig;
    if (origURL) return origURL;
    if (!groupIdentifier.length || !bh_fakeGroupBaseURL) return nil;
    NSURL *fakeURL = [bh_fakeGroupBaseURL URLByAppendingPathComponent:groupIdentifier isDirectory:YES];
    [self createDirectoryAtURL:fakeURL withIntermediateDirectories:YES attributes:nil error:nil];
    return fakeURL;
}
%end

%hook NSUserDefaults
- (instancetype)initWithSuiteName:(NSString *)suitename {
    if (suitename.length && [suitename hasPrefix:@"group."]) {
        return %orig([@"bh_local_" stringByAppendingString:suitename]);
    }
    return %orig;
}
%end

%hook UICKeyChainStore
- (instancetype)initWithService:(NSString *)service accessGroup:(NSString *)accessGroup {
    return %orig(service, bh_keychainAccessGroup ?: accessGroup);
}
+ (instancetype)keyChainStoreWithService:(NSString *)service accessGroup:(NSString *)accessGroup {
    return %orig(service, bh_keychainAccessGroup ?: accessGroup);
}
- (NSString *)accessGroup {
    return bh_keychainAccessGroup ?: %orig;
}
%end

%hook FBKeychainItemController
- (instancetype)initWithServiceID:(NSString *)serviceID accessGroup:(NSString *)accessGroup {
    return %orig(serviceID, bh_keychainAccessGroup ?: accessGroup);
}
- (instancetype)initWithServiceID:(NSString *)serviceID accessGroup:(NSString *)accessGroup userID:(NSString *)userID {
    return %orig(serviceID, bh_keychainAccessGroup ?: accessGroup, userID);
}
- (NSString *)accessGroup {
    return bh_keychainAccessGroup ?: %orig;
}
%end

%hook FBBaseKeychainStore
- (NSString *)accessGroup {
    return bh_keychainAccessGroup ?: %orig;
}
%end

%hook FBSDKKeychainStore
- (instancetype)initWithService:(NSString *)service accessGroup:(NSString *)accessGroup {
    return %orig(service, bh_keychainAccessGroup ?: accessGroup);
}
- (NSString *)accessGroup {
    return bh_keychainAccessGroup ?: %orig;
}
%end

// ------------------------------------------------------------
// 2. 彻底屏蔽 TestFlight Beta 过期弹窗与 Dogfooding 内测锁定页
// ------------------------------------------------------------
static BOOL bh_isBetaOrLockoutClassName(NSString *clsName) {
    if (!clsName.length) return NO;
    return [clsName containsString:@"DogfoodingProductionLockout"] ||
           [clsName containsString:@"DogfoodingLockout"] ||
           [clsName containsString:@"TestFlightUpdateNudge"] ||
           [clsName containsString:@"TestFlightUpdateNag"] ||
           [clsName containsString:@"TestFlightNag"] ||
           [clsName containsString:@"UpdateNudgeViewController"];
}

static BOOL bh_isBetaOrLockoutVC(UIViewController *vc) {
    if (!vc) return NO;
    if (bh_isBetaOrLockoutClassName(NSStringFromClass([vc class]))) return YES;
    if ([vc isKindOfClass:[UINavigationController class]]) {
        UINavigationController *nav = (UINavigationController *)vc;
        if (bh_isBetaOrLockoutVC(nav.topViewController)) return YES;
        if (bh_isBetaOrLockoutVC(nav.viewControllers.firstObject)) return YES;
    }
    return NO;
}

%hook UIViewController
- (void)presentViewController:(UIViewController *)viewControllerToPresent animated:(BOOL)flag completion:(void (^)(void))completion {
    if (bh_isBetaOrLockoutVC(viewControllerToPresent)) {
        if (completion) completion();
        return;
    }
    %orig;
}
- (void)viewWillAppear:(BOOL)animated {
    %orig;
    if (bh_isBetaOrLockoutVC(self)) {
        self.view.hidden = YES;
        dispatch_async(dispatch_get_main_queue(), ^{
            [(UIViewController *)self dismissViewControllerAnimated:NO completion:nil];
        });
    }
}
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    if (bh_isBetaOrLockoutVC(self)) {
        [(UIViewController *)self dismissViewControllerAnimated:NO completion:nil];
    }
}
%end

%hook _TtC17IGDogfoodingFirst41DogfoodingProductionLockoutViewController
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    [(UIViewController *)self dismissViewControllerAnimated:NO completion:nil];
}
%end

%hook TestFlightUpdateNudgeViewController
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    [(UIViewController *)self dismissViewControllerAnimated:NO completion:nil];
}
%end

// ------------------------------------------------------------
// 3. 真正隐藏底部栏 Reels 与私信（Direct）按钮（v4：动态全类 Hook + 过滤毛玻璃高亮层）
// ------------------------------------------------------------
static id bh_safeReadKey(id obj, NSString *key);

static const void *kBHOrigTabXKey = &kBHOrigTabXKey;
static const void *kBHOrigSpanMinXKey = &kBHOrigSpanMinXKey;
static const void *kBHOrigSpanMaxXKey = &kBHOrigSpanMaxXKey;
static const void *kBHForceHiddenKey = &kBHForceHiddenKey;

static BOOL bh_isUIViewSubclassSafe(Class cls) {
    Class uiViewCls = [UIView class];
    Class cur = cls;
    int guard = 0;
    while (cur && guard++ < 32) {
        if (cur == uiViewCls) return YES;
        cur = class_getSuperclass(cur);
    }
    return NO;
}

static BOOL bh_viewContainsImageView(UIView *v, int depth) {
    if (!v || depth > 4) return NO;
    if ([v isKindOfClass:[UIImageView class]]) {
        UIImageView *iv = (UIImageView *)v;
        if (iv.image != nil || (iv.bounds.size.width >= 14.0 && iv.bounds.size.height >= 14.0)) return YES;
    }
    for (UIView *sub in v.subviews) {
        if (bh_viewContainsImageView(sub, depth + 1)) return YES;
    }
    return NO;
}

static BOOL bh_isDecorationOrGlassLayer(UIView *v) {
    if (!v) return YES;
    if ([v isKindOfClass:[UIControl class]]) return NO;
    NSString *clsName = (NSStringFromClass([v class]) ?: @"").lowercaseString;
    if ([clsName containsString:@"button"] || [clsName containsString:@"tabitem"]) return NO;
    NSArray<NSString *> *skipWords = @[
        @"backdrop", @"background", @"shadow", @"selection", @"indicator",
        @"highlight", @"lens", @"platter", @"effect", @"border",
        @"separator", @"divider", @"blur", @"mask", @"portal", @"pill", @"capsule", @"glass"
    ];
    for (NSString *w in skipWords) {
        if ([clsName containsString:w]) return YES;
    }
    return NO;
}

static void bh_collectKnownTabButtons(UIView *root, NSMutableArray<UIView *> *outButtons) {
    for (UIView *sub in root.subviews) {
        NSString *clsName = NSStringFromClass([sub class]) ?: @"";
        NSString *accId = (sub.accessibilityIdentifier ?: @"").lowercaseString;
        BOOL isKnown = [clsName containsString:@"IGTabBarButton"] ||
                       [clsName containsString:@"UITabBarButton"] ||
                       [clsName containsString:@"_UITabButton"] ||
                       [clsName containsString:@"TabBarButton"] ||
                       [accId hasSuffix:@"-tab"];
        if (isKnown && sub.frame.size.width >= 18.0 && sub.frame.size.height >= 18.0 &&
            sub.frame.size.width <= 145.0 && sub.frame.size.height <= 110.0) {
            [outButtons addObject:sub];
        } else if (sub.subviews.count > 0) {
            bh_collectKnownTabButtons(sub, outButtons);
        }
    }
}

static void bh_findInteractiveTabRow(UIView *root, NSMutableArray<UIView *> *bestRow) {
    if (bestRow.count == 5) return;

    // 兼容 UICollectionView 渲染的底部栏
    if ([root isKindOfClass:[UICollectionView class]] && root.bounds.size.height <= 115.0 && root.bounds.size.width >= 180.0) {
        NSArray<UICollectionViewCell *> *cells = [(UICollectionView *)root visibleCells];
        if (cells.count == 5) {
            [bestRow removeAllObjects];
            [bestRow addObjectsFromArray:cells];
            return;
        }
    }

    NSMutableArray<UIView *> *candidates = [NSMutableArray array];
    for (UIView *sub in root.subviews) {
        BOOL wasLocked = [objc_getAssociatedObject(sub, kBHForceHiddenKey) boolValue];
        if (!wasLocked && (sub.hidden || sub.alpha <= 0.01)) continue;
        if (bh_isDecorationOrGlassLayer(sub)) continue;
        CGRect f = sub.frame;
        if (f.size.width < 22.0 || f.size.width > 135.0 || f.size.height < 22.0 || f.size.height > 95.0) continue;

        BOOL looksInteractive = [sub isKindOfClass:[UIControl class]] ||
                                sub.gestureRecognizers.count > 0 ||
                                sub.accessibilityIdentifier.length > 0 ||
                                sub.accessibilityLabel.length > 0 ||
                                bh_viewContainsImageView(sub, 0);
        if (looksInteractive) {
            [candidates addObject:sub];
        }
    }

    // 从候选视图中找处于同一水平行（midY 差 <= 18pt）的 5 个图标（自动排除毛玻璃高亮滑块等额外层）
    if (candidates.count >= 4) {
        for (UIView *anchor in candidates) {
            CGFloat ay = CGRectGetMidY(anchor.frame);
            NSMutableArray<UIView *> *sameRow = [NSMutableArray array];
            for (UIView *c in candidates) {
                if (fabs(CGRectGetMidY(c.frame) - ay) <= 18.0) {
                    [sameRow addObject:c];
                }
            }
            if (sameRow.count == 5) {
                [bestRow removeAllObjects];
                [bestRow addObjectsFromArray:sameRow];
                return;
            } else if (sameRow.count == 4 && bestRow.count < 4) {
                [bestRow removeAllObjects];
                [bestRow addObjectsFromArray:sameRow];
            }
        }
    }

    for (UIView *sub in root.subviews) {
        if (sub.subviews.count > 0) {
            bh_findInteractiveTabRow(sub, bestRow);
            if (bestRow.count == 5) return;
        }
    }
}

static NSString *bh_tabButtonSignature(UIView *btn) {
    NSMutableString *sig = [NSMutableString string];
    if (btn.accessibilityIdentifier.length) [sig appendFormat:@" %@ ", btn.accessibilityIdentifier];
    if (btn.accessibilityLabel.length) [sig appendFormat:@" %@ ", btn.accessibilityLabel];
    if ([btn isKindOfClass:[UIButton class]]) {
        NSString *t = [(UIButton *)btn currentTitle];
        if (t.length) [sig appendFormat:@" %@ ", t];
    }
    for (NSString *k in @[@"config", @"_config", @"item", @"_item", @"tabItem", @"barItem"]) {
        id obj = bh_safeReadKey(btn, k);
        if (obj) {
            for (NSString *subK in @[@"accessibilityIdentifier", @"accessibilityLabel", @"identifier", @"title"]) {
                id val = bh_safeReadKey(obj, subK);
                if ([val isKindOfClass:[NSString class]] && [(NSString *)val length] > 0) {
                    [sig appendFormat:@" %@ ", val];
                }
            }
        }
    }
    for (UIView *sub in btn.subviews) {
        if (sub.accessibilityIdentifier.length) [sig appendFormat:@" %@ ", sub.accessibilityIdentifier];
        if (sub.accessibilityLabel.length) [sig appendFormat:@" %@ ", sub.accessibilityLabel];
    }
    return sig.lowercaseString;
}

static void bh_applyTabBarHiding(UIView *tabBar, BOOL allowIndexFallback) {
    if (!tabBar) return;
    BOOL hideReels = [BHIManager hideReelsTab];
    BOOL hideDM = [BHIManager hideDMTab];

    NSMutableArray<UIView *> *buttons = [NSMutableArray array];
    bh_collectKnownTabButtons(tabBar, buttons);
    if (buttons.count < 4) {
        [buttons removeAllObjects];
        bh_findInteractiveTabRow(tabBar, buttons);
    }
    if (buttons.count < 3) return;

    // 只保留同一父视图下数量最多的一组按钮，避免混入嵌套子视图
    if (buttons.count > 5) {
        NSMapTable<UIView *, NSMutableArray<UIView *> *> *groups = [NSMapTable weakToStrongObjectsMapTable];
        for (UIView *b in buttons) {
            if (!b.superview) continue;
            NSMutableArray *arr = [groups objectForKey:b.superview];
            if (!arr) {
                arr = [NSMutableArray array];
                [groups setObject:arr forKey:b.superview];
            }
            [arr addObject:b];
        }
        NSMutableArray<UIView *> *picked = nil;
        for (UIView *key in groups) {
            NSMutableArray *arr = [groups objectForKey:key];
            if (arr.count == 5) { picked = arr; break; }
            if (!picked || arr.count > picked.count) picked = arr;
        }
        if (picked.count >= 3) buttons = picked;
    }

    for (UIView *btn in buttons) {
        if (!objc_getAssociatedObject(btn, kBHOrigTabXKey) && btn.frame.size.width > 1.0) {
            objc_setAssociatedObject(btn, kBHOrigTabXKey, @(btn.frame.origin.x), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }

    [buttons sortUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        NSNumber *xa = objc_getAssociatedObject(a, kBHOrigTabXKey) ?: @(a.frame.origin.x);
        NSNumber *xb = objc_getAssociatedObject(b, kBHOrigTabXKey) ?: @(b.frame.origin.x);
        return [xa compare:xb];
    }];

    UIView *parent = buttons.firstObject.superview;
    if (parent && !objc_getAssociatedObject(parent, kBHOrigSpanMinXKey)) {
        CGFloat minX = CGFLOAT_MAX, maxX = 0.0;
        for (UIView *btn in buttons) {
            if (btn.frame.origin.x < minX) minX = btn.frame.origin.x;
            if (CGRectGetMaxX(btn.frame) > maxX) maxX = CGRectGetMaxX(btn.frame);
        }
        if (maxX > minX + 100.0) {
            objc_setAssociatedObject(parent, kBHOrigSpanMinXKey, @(minX), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(parent, kBHOrigSpanMaxXKey, @(maxX), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }

    NSInteger reelsIdx = -1;
    NSInteger dmIdx = -1;
    for (NSUInteger i = 0; i < buttons.count; i++) {
        NSString *sig = bh_tabButtonSignature(buttons[i]);
        BOOL isProtected = [sig containsString:@"mainfeed-tab"] ||
                           [sig containsString:@"explore-tab"] ||
                           [sig containsString:@"profile-tab"] ||
                           [sig containsString:@"首页"] ||
                           [sig containsString:@"探索"] ||
                           [sig containsString:@"搜索"] ||
                           [sig containsString:@"个人主页"];
        if (isProtected) continue;

        if (reelsIdx < 0 && ([sig containsString:@"reels-tab"] || [sig containsString:@"reels"] ||
                             [sig containsString:@"sundial"] || [sig containsString:@"短视频"] ||
                             [sig containsString:@"连续短片"] || [sig containsString:@"リール"])) {
            reelsIdx = (NSInteger)i;
        }
        if (dmIdx < 0 && ([sig containsString:@"direct-inbox-tab"] || [sig containsString:@"direct"] ||
                          [sig containsString:@"inbox"] || [sig containsString:@"私信"] ||
                          [sig containsString:@"消息"] || [sig containsString:@"聊天"] ||
                          [sig containsString:@"メッセージ"])) {
            dmIdx = (NSInteger)i;
        }
    }

    // 457 标准 5 图标底部栏兜底位序：[0:主页, 1:Reels, 2:私信, 3:探索, 4:个人主页]
    if (allowIndexFallback && buttons.count == 5) {
        if (reelsIdx < 0) reelsIdx = 1;
        if (dmIdx < 0) dmIdx = 2;
    }

    NSMutableArray<UIView *> *visibleButtons = [NSMutableArray array];
    for (NSUInteger i = 0; i < buttons.count; i++) {
        UIView *btn = buttons[i];
        BOOL shouldHide = (hideReels && (NSInteger)i == reelsIdx) || (hideDM && (NSInteger)i == dmIdx);
        if (shouldHide) {
            objc_setAssociatedObject(btn, kBHForceHiddenKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            btn.hidden = YES;
            btn.alpha = 0.0;
            btn.userInteractionEnabled = NO;
        } else {
            objc_setAssociatedObject(btn, kBHForceHiddenKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            btn.hidden = NO;
            btn.alpha = 1.0;
            btn.userInteractionEnabled = YES;
            [visibleButtons addObject:btn];
        }
    }

    if ((hideReels || hideDM) && visibleButtons.count > 0 && visibleButtons.count < buttons.count && parent) {
        if ([parent isKindOfClass:[UIStackView class]]) {
            [parent setNeedsLayout];
        } else {
            NSNumber *minNum = objc_getAssociatedObject(parent, kBHOrigSpanMinXKey);
            NSNumber *maxNum = objc_getAssociatedObject(parent, kBHOrigSpanMaxXKey);
            CGFloat startX = minNum ? minNum.doubleValue : 0.0;
            CGFloat endX = maxNum ? maxNum.doubleValue : parent.bounds.size.width;
            CGFloat spanW = endX - startX;
            if (spanW < 100.0) {
                startX = 0.0;
                spanW = parent.bounds.size.width;
            }
            if (spanW > 100.0) {
                CGFloat slotW = spanW / (CGFloat)visibleButtons.count;
                for (NSUInteger i = 0; i < visibleButtons.count; i++) {
                    UIView *btn = visibleButtons[i];
                    CGRect f = btn.frame;
                    if (f.size.width < 10.0) f.size.width = slotW;
                    f.origin.x = round(startX + slotW * i + (slotW - f.size.width) * 0.5);
                    btn.frame = f;
                }
            }
        }
    }
}

static void bh_tryHideIfBottomTabBar(UIView *v) {
    if (!v) return;
    if (![BHIManager hideReelsTab] && ![BHIManager hideDMTab]) return;
    if (v.bounds.size.width < 180.0 || v.bounds.size.height < 32.0 || v.bounds.size.height > 145.0) return;

    BOOL isBottom = NO;
    if (v.window) {
        CGRect winRect = [v convertRect:v.bounds toView:v.window];
        if (CGRectGetMaxY(winRect) >= v.window.bounds.size.height - 145.0 &&
            winRect.origin.y >= v.window.bounds.size.height - 175.0) {
            isBottom = YES;
        }
    } else {
        NSString *cn = NSStringFromClass([v class]) ?: @"";
        if ([cn containsString:@"IGTabBar"] || [cn containsString:@"UITabBar"]) {
            isBottom = YES;
        }
    }
    if (isBottom) {
        bh_applyTabBarHiding(v, YES);
    }
}

static void bh_scanSubtreeForBottomTabBar(UIView *root, UIWindow *win, int depth) {
    if (!root || depth > 7 || root.hidden || root.alpha <= 0.01) return;
    CGRect f = root.bounds;
    if (f.size.width >= 180.0 && f.size.height >= 34.0 && f.size.height <= 125.0) {
        CGRect wr = [root convertRect:f toView:win];
        if (CGRectGetMaxY(wr) >= win.bounds.size.height - 140.0 &&
            wr.origin.y >= win.bounds.size.height - 165.0) {
            bh_applyTabBarHiding(root, YES);
        }
    }
    for (UIView *sub in root.subviews) {
        bh_scanSubtreeForBottomTabBar(sub, win, depth + 1);
    }
}

static void bh_scanWindowsForTabBar(void) {
    if (![BHIManager hideReelsTab] && ![BHIManager hideDMTab]) return;
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        for (UIWindow *win in [(UIWindowScene *)scene windows]) {
            if (win.hidden || win.alpha <= 0.01) continue;
            bh_scanSubtreeForBottomTabBar(win, win, 0);
        }
    }
}

static void bh_hookLayoutSubviewsDirect(Class cls) {
    if (!cls || !bh_isUIViewSubclassSafe(cls)) return;
    static NSMutableSet<NSString *> *hookedClasses = nil;
    if (!hookedClasses) hookedClasses = [NSMutableSet set];
    const char *rawName = class_getName(cls);
    if (!rawName) return;
    NSString *clsName = [NSString stringWithUTF8String:rawName];
    if (!clsName || [hookedClasses containsObject:clsName]) return;

    SEL layoutSel = @selector(layoutSubviews);
    unsigned int mCount = 0;
    Method *methods = class_copyMethodList(cls, &mCount);
    Method targetMethod = NULL;
    if (methods) {
        for (unsigned int j = 0; j < mCount; j++) {
            if (method_getName(methods[j]) == layoutSel) {
                targetMethod = methods[j];
                break;
            }
        }
        free(methods);
    }
    if (!targetMethod) return;

    [hookedClasses addObject:clsName];
    IMP origImp = method_getImplementation(targetMethod);
    IMP newImp = imp_implementationWithBlock(^(id _self) {
        ((void(*)(id, SEL))origImp)(_self, layoutSel);
        if ([_self isKindOfClass:[UIView class]]) {
            bh_tryHideIfBottomTabBar((UIView *)_self);
        }
    });
    method_setImplementation(targetMethod, newImp);
}

static void bh_hookAllTabBarClasses(void) {
    unsigned int clsCount = 0;
    Class *classes = objc_copyClassList(&clsCount);
    if (!classes) return;
    for (unsigned int i = 0; i < clsCount; i++) {
        Class cls = classes[i];
        const char *name = class_getName(cls);
        if (!name) continue;
        if (!strstr(name, "TabBar") && !strstr(name, "BottomBar") && !strstr(name, "TabDock")) continue;
        if ((strstr(name, "Button") && !strstr(name, "Container")) || strstr(name, "Item") || strstr(name, "Badge") ||
            strstr(name, "Tooltip") || strstr(name, "Picker") || strstr(name, "Scrollable") ||
            strstr(name, "DirectLightweight") || strstr(name, "Controller")) continue;
        bh_hookLayoutSubviewsDirect(cls);
    }
    free(classes);
}

%hook IGTabBarButton
- (void)setHidden:(BOOL)hidden {
    if ([objc_getAssociatedObject(self, kBHForceHiddenKey) boolValue]) {
        %orig(YES);
        return;
    }
    %orig;
}
- (void)setAlpha:(CGFloat)alpha {
    if ([objc_getAssociatedObject(self, kBHForceHiddenKey) boolValue]) {
        %orig(0.0);
        return;
    }
    %orig;
}
%end

%hook UITabBarButton
- (void)setHidden:(BOOL)hidden {
    if ([objc_getAssociatedObject(self, kBHForceHiddenKey) boolValue]) {
        %orig(YES);
        return;
    }
    %orig;
}
- (void)setAlpha:(CGFloat)alpha {
    if ([objc_getAssociatedObject(self, kBHForceHiddenKey) boolValue]) {
        %orig(0.0);
        return;
    }
    %orig;
}
%end

%hook IGTabBar
- (void)layoutSubviews {
    %orig;
    bh_tryHideIfBottomTabBar((UIView *)self);
}
%end

%hook UITabBar
- (void)layoutSubviews {
    %orig;
    bh_tryHideIfBottomTabBar((UIView *)self);
}
%end

%hook UITabBarController
- (void)viewDidLayoutSubviews {
    %orig;
    if (![BHIManager hideReelsTab] && ![BHIManager hideDMTab]) return;
    UIViewController *vc = (UIViewController *)self;
    if (vc.view.window) {
        bh_scanSubtreeForBottomTabBar(vc.view, vc.view.window, 0);
    }
}
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    bh_scanWindowsForTabBar();
}
%end

%hook IGTabBarController
- (void)viewDidLayoutSubviews {
    %orig;
    if (![BHIManager hideReelsTab] && ![BHIManager hideDMTab]) return;
    UIViewController *vc = (UIViewController *)self;
    if (vc.view.window) {
        bh_scanSubtreeForBottomTabBar(vc.view, vc.view.window, 0);
    }
}
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    bh_scanWindowsForTabBar();
}
%end

// ------------------------------------------------------------
// 4. 全场景通用下载管理器（同步移出临时文件 + 单图 IGListAdapter/同组 UFI 精准提取）
// ------------------------------------------------------------
static NSString *bh_detectExtensionForFile(NSURL *fileURL, NSString *fallbackExt) {
    NSString *ext = fallbackExt ?: @"";
    if ([ext hasPrefix:@"."]) ext = [ext substringFromIndex:1];
    NSFileHandle *fh = [NSFileHandle fileHandleForReadingFromURL:fileURL error:nil];
    NSData *head = [fh readDataOfLength:12];
    [fh closeFile];
    if (head.length >= 12) {
        const uint8_t *b = (const uint8_t *)head.bytes;
        if (b[0] == 0xFF && b[1] == 0xD8) return @"jpg";
        if (b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) return @"png";
        if (b[4] == 'f' && b[5] == 't' && b[6] == 'y' && b[7] == 'p') {
            if ((b[8] == 'h' && b[9] == 'e' && b[10] == 'i') ||
                (b[8] == 'm' && b[9] == 'i' && b[10] == 'f')) {
                return @"heic";
            }
            return @"mp4";
        }
        if (b[0] == 'R' && b[1] == 'I' && b[2] == 'F' && b[3] == 'F' &&
            b[8] == 'W' && b[9] == 'E' && b[10] == 'B' && b[11] == 'P') {
            return @"webp";
        }
    }
    return ext.length > 0 ? ext : @"mp4";
}

@interface BHUniversalDownloadHandler : NSObject <BHDownloadDelegate>
+ (instancetype)shared;
@end

@implementation BHUniversalDownloadHandler
+ (instancetype)shared {
    static BHUniversalDownloadHandler *inst = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ inst = [[self alloc] init]; });
    return inst;
}
- (void)downloadProgress:(float)progress {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (hud) {
            hud.detailTextLabel.text = [BHIManager getDownloadingPersent:progress];
        }
    });
}
- (void)downloadDidFinish:(NSURL *)filePath Filename:(NSString *)fileName {
    NSString *docPath = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    NSString *rawExt = (fileExtension.length > 0) ? fileExtension : (fileName.pathExtension.length > 0 ? fileName.pathExtension : filePath.pathExtension);
    NSFileManager *fm = [NSFileManager defaultManager];
    NSURL *tmpDest = [[NSURL fileURLWithPath:docPath] URLByAppendingPathComponent:[NSString stringWithFormat:@"%@.tmp", NSUUID.UUID.UUIDString]];

    BOOL saved = NO;
    if (filePath) {
        saved = [fm moveItemAtURL:filePath toURL:tmpDest error:nil];
        if (!saved) saved = [fm copyItemAtURL:filePath toURL:tmpDest error:nil];
        if (!saved) {
            NSData *rawData = [NSData dataWithContentsOfURL:filePath];
            if (rawData.length > 0) saved = [rawData writeToURL:tmpDest atomically:YES];
        }
    }

    NSURL *finalURL = tmpDest;
    if (saved) {
        NSString *realExt = bh_detectExtensionForFile(tmpDest, rawExt);
        NSURL *renamedURL = [[NSURL fileURLWithPath:docPath] URLByAppendingPathComponent:[NSString stringWithFormat:@"%@.%@", NSUUID.UUID.UUIDString, realExt]];
        if ([fm moveItemAtURL:tmpDest toURL:renamedURL error:nil]) {
            finalURL = renamedURL;
        }
    }

    dispatch_async(dispatch_get_main_queue(), ^{
        [hud dismiss];
        if (saved && [fm fileExistsAtPath:finalURL.path]) {
            [BHIManager showSaveVC:finalURL];
        } else {
            UIAlertController *err = [UIAlertController alertControllerWithTitle:@"BHInstagram" message:@"临时文件保存失败，请重试" preferredStyle:UIAlertControllerStyleAlert];
            [err addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleCancel handler:nil]];
            [topMostController() presentViewController:err animated:YES completion:nil];
        }
    });
}
- (void)downloadDidFailureWithError:(NSError *)error {
    dispatch_async(dispatch_get_main_queue(), ^{
        [hud dismiss];
    });
}
@end

static id bh_safeReadKey(id obj, NSString *key) {
    if (!obj || !key.length) return nil;
    SEL sel = NSSelectorFromString(key);
    if ([obj respondsToSelector:sel]) {
        Method m = class_getInstanceMethod([obj class], sel);
        if (m && method_getNumberOfArguments(m) == 2) {
            char retType[16] = {0};
            method_getReturnType(m, retType, sizeof(retType));
            if (retType[0] == '@') {
                @try {
                    return [obj valueForKey:key];
                } @catch (NSException *e) {
                    return nil;
                }
            }
        }
    }
    Ivar ivar = class_getInstanceVariable([obj class], key.UTF8String);
    if (ivar) {
        const char *enc = ivar_getTypeEncoding(ivar);
        if (enc && enc[0] == '@') {
            @try {
                return object_getIvar(obj, ivar);
            } @catch (NSException *e) {
                return nil;
            }
        }
    }
    return nil;
}

static BOOL bh_isRealIGMedia(id obj) {
    if (!obj) return NO;
    Class mediaCls = objc_getClass("IGMedia");
    if (mediaCls) return [obj isKindOfClass:mediaCls];
    return NO;
}

static UIAlertController *bh_buildValidAlert(id media, NSInteger pageIdx) {
    if (!bh_isRealIGMedia(media)) return nil;
    UIAlertController *alert = nil;
    @try {
        alert = showDownloadMediaAlert((IGMedia *)media, [BHUniversalDownloadHandler shared], pageIdx);
    } @catch (NSException *e) {
        alert = nil;
    }
    if (alert && alert.actions.count > 1) return alert;

    if (pageIdx != 0) {
        @try {
            alert = showDownloadMediaAlert((IGMedia *)media, [BHUniversalDownloadHandler shared], 0);
        } @catch (NSException *e) {
            alert = nil;
        }
        if (alert && alert.actions.count > 1) return alert;
    }
    return nil;
}

static UIAlertController *bh_findValidAlertInObject(id obj, NSInteger pageIdx, int depth, NSMutableSet *visited) {
    if (!obj || depth > 3) return nil;
    NSValue *ptr = [NSValue valueWithNonretainedObject:obj];
    if ([visited containsObject:ptr]) return nil;
    [visited addObject:ptr];

    if (bh_isRealIGMedia(obj)) {
        return bh_buildValidAlert(obj, pageIdx);
    }

    NSArray<NSString *> *directKeys = @[
        @"media", @"_media", @"feedItem", @"_feedItem",
        @"currentMedia", @"currentStoryItem", @"storyItem", @"_storyItem",
        @"post", @"_post", @"item", @"_item"
    ];
    for (NSString *k in directKeys) {
        id val = bh_safeReadKey(obj, k);
        if (bh_isRealIGMedia(val)) {
            UIAlertController *alert = bh_buildValidAlert(val, pageIdx);
            if (alert) return alert;
        }
    }

    // 仅扫描当前对象的 IGMedia 类型属性，绝不误认 MediaInfo/ViewModel 等包装类
    const char *cn = class_getName([obj class]);
    if (cn && (strncmp(cn, "IG", 2) == 0 || strncmp(cn, "_Tt", 3) == 0)) {
        unsigned int pCount = 0;
        objc_property_t *props = class_copyPropertyList([obj class], &pCount);
        if (props) {
            for (unsigned int i = 0; i < pCount; i++) {
                const char *pname = property_getName(props[i]);
                if (!pname) continue;
                NSString *key = [NSString stringWithUTF8String:pname];
                NSString *low = key.lowercaseString;
                if ([low containsString:@"media"] || [low containsString:@"post"] || [low containsString:@"feeditem"]) {
                    id val = bh_safeReadKey(obj, key);
                    if (bh_isRealIGMedia(val)) {
                        UIAlertController *alert = bh_buildValidAlert(val, pageIdx);
                        if (alert) {
                            free(props);
                            return alert;
                        }
                    }
                }
            }
            free(props);
        }
    }

    if (depth < 3) {
        NSArray<NSString *> *nestedKeys = @[
            @"controlsOverlay", @"_controlsOverlay", @"overlayView", @"_overlayView",
            @"delegate", @"_delegate", @"viewModel", @"_viewModel",
            @"sectionController", @"_sectionController", @"mediaInfo", @"_mediaInfo",
            @"mediaDelegate", @"model", @"_model", @"dataSource", @"video"
        ];
        for (NSString *k in nestedKeys) {
            id val = bh_safeReadKey(obj, k);
            if (val && ![val isKindOfClass:[NSString class]] && ![val isKindOfClass:[NSNumber class]]) {
                UIAlertController *alert = bh_findValidAlertInObject(val, pageIdx, depth + 1, visited);
                if (alert) return alert;
            }
        }
    }
    return nil;
}

static UIAlertController *bh_findValidAlertInSubviews(UIView *root, NSInteger pageIdx, int depth, NSMutableSet *visited) {
    if (!root || depth > 4) return nil;
    UIAlertController *alert = bh_findValidAlertInObject(root, pageIdx, 0, visited);
    if (alert) return alert;
    for (UIView *sub in root.subviews) {
        alert = bh_findValidAlertInSubviews(sub, pageIdx, depth + 1, visited);
        if (alert) return alert;
    }
    return nil;
}

static UIAlertController *bh_findValidAlertFromCollectionSection(UICollectionViewCell *cell, UICollectionView *cv, NSInteger pageIdx, NSMutableSet *visited) {
    if (!cell || !cv) return nil;
    NSIndexPath *ip = [cv indexPathForCell:cell];
    if (!ip) return nil;

    // 1. 查询 IGListAdapter（objectAtSection: / sectionControllerForSection:）
    NSMutableArray *adapters = [NSMutableArray array];
    if (cv.dataSource) [adapters addObject:cv.dataSource];
    if (cv.delegate && cv.delegate != cv.dataSource) [adapters addObject:cv.delegate];

    SEL objAtSecSel = @selector(objectAtSection:);
    SEL scAtSecSel = @selector(sectionControllerForSection:);

    for (id raw in adapters) {
        NSMutableArray *targets = [NSMutableArray arrayWithObject:raw];
        for (NSString *tk in @[@"_target", @"target", @"_collectionViewTarget", @"_adapter", @"adapter"]) {
            id unwrapped = bh_safeReadKey(raw, tk);
            if (unwrapped && ![targets containsObject:unwrapped]) [targets addObject:unwrapped];
        }
        for (id t in targets) {
            if ([t respondsToSelector:objAtSecSel]) {
                @try {
                    id secObj = ((id(*)(id, SEL, NSInteger))objc_msgSend)(t, objAtSecSel, ip.section);
                    UIAlertController *alert = bh_findValidAlertInObject(secObj, pageIdx, 0, visited);
                    if (alert) return alert;
                } @catch (NSException *e) {}
            }
            if ([t respondsToSelector:scAtSecSel]) {
                @try {
                    id sc = ((id(*)(id, SEL, NSInteger))objc_msgSend)(t, scAtSecSel, ip.section);
                    UIAlertController *alert = bh_findValidAlertInObject(sc, pageIdx, 0, visited);
                    if (alert) return alert;
                } @catch (NSException *e) {}
            }
        }
    }

    // 2. 同 Section 兄弟 Cell（直接复用主页下方 UFI 按钮的 IGFeedItemUFICell -> delegate -> _media 路径）
    for (UICollectionViewCell *sib in cv.visibleCells) {
        NSIndexPath *sibIP = [cv indexPathForCell:sib];
        if (!sibIP || sibIP.section != ip.section) continue;
        UIAlertController *alert = bh_findValidAlertInObject(sib, pageIdx, 0, visited);
        if (alert) return alert;
        for (UIView *sub in sib.contentView.subviews) {
            alert = bh_findValidAlertInObject(sub, pageIdx, 0, visited);
            if (alert) return alert;
        }
    }
    return nil;
}

static void bh_findLargestImage(UIView *v, UIImage *__strong *bestImg, CGFloat *bestArea, int depth) {
    if (!v || depth > 6) return;
    if ([v isKindOfClass:[UIImageView class]]) {
        UIImage *img = [(UIImageView *)v image];
        if (img) {
            CGFloat area = img.size.width * img.size.height;
            if (area > *bestArea && img.size.width >= 150.0 && img.size.height >= 150.0) {
                *bestArea = area;
                *bestImg = img;
            }
        }
    }
    for (UIView *sub in v.subviews) {
        bh_findLargestImage(sub, bestImg, bestArea, depth + 1);
    }
}

static NSInteger bh_detectCarouselPageIndex(UIView *startView) {
    UIResponder *cur = startView;
    for (int step = 0; step < 16 && cur; step++) {
        // 仅读取明确的轮播页码键，避免误把 Reels 纵向索引当成轮播页码
        for (NSString *idxKey in @[@"pageControlCurrentPage", @"currentCarouselIndex"]) {
            if ([cur respondsToSelector:NSSelectorFromString(idxKey)]) {
                @try {
                    id idxObj = [cur valueForKey:idxKey];
                    if ([idxObj isKindOfClass:[NSNumber class]]) {
                        return [idxObj integerValue];
                    }
                } @catch (NSException *e) {}
            }
        }
        if ([cur isKindOfClass:[UICollectionViewCell class]]) {
            UIView *sv = [(UIView *)cur superview];
            if ([sv isKindOfClass:[UICollectionView class]]) {
                UICollectionViewLayout *layout = [(UICollectionView *)sv collectionViewLayout];
                if ([layout isKindOfClass:[UICollectionViewFlowLayout class]] &&
                    [(UICollectionViewFlowLayout *)layout scrollDirection] == UICollectionViewScrollDirectionHorizontal) {
                    NSIndexPath *ip = [(UICollectionView *)sv indexPathForCell:(UICollectionViewCell *)cur];
                    if (ip && [(UICollectionView *)sv numberOfItemsInSection:ip.section] > 1) {
                        return ip.item;
                    }
                }
            }
        }
        cur = [cur nextResponder];
    }
    return 0;
}

static UIAlertController *bh_extractValidAlertFromView(UIView *startView) {
    NSInteger pageIdx = bh_detectCarouselPageIndex(startView);
    NSMutableSet *visited = [NSMutableSet set];

    // 1. 先检查当前视图及其浅层子视图（直接命中 Reels 的 ControlsOverlayView.media）
    UIAlertController *alert = bh_findValidAlertInSubviews(startView, pageIdx, 0, visited);
    if (alert) return alert;

    // 2. 沿响应链向上逐层查找，同时记录经过的 CollectionViewCell 供 Section 精确提取
    NSMutableArray<UICollectionViewCell *> *cells = [NSMutableArray array];
    NSMutableArray<UICollectionView *> *cvs = [NSMutableArray array];

    UIResponder *cur = [startView nextResponder];
    for (int step = 0; step < 22 && cur; step++) {
        alert = bh_findValidAlertInObject(cur, pageIdx, 0, visited);
        if (alert) return alert;

        if ([cur isKindOfClass:[UICollectionViewCell class]]) {
            UIView *sv = [(UIView *)cur superview];
            if ([sv isKindOfClass:[UICollectionView class]]) {
                [cells addObject:(UICollectionViewCell *)cur];
                [cvs addObject:(UICollectionView *)sv];
            }
        }
        cur = [cur nextResponder];
    }

    // 3. 通过外层列表的 IGListAdapter 与同组 UFI Cell 查找（覆盖主页单图与主页视频）
    for (NSUInteger i = 0; i < cells.count; i++) {
        alert = bh_findValidAlertFromCollectionSection(cells[i], cvs[i], pageIdx, visited);
        if (alert) return alert;
    }

    // 4. 沿 superview 链兜底扫描
    UIView *v = startView.superview;
    for (int step = 0; step < 14 && v; step++) {
        if ([v isKindOfClass:[UICollectionViewCell class]] && [v.superview isKindOfClass:[UICollectionView class]]) {
            alert = bh_findValidAlertFromCollectionSection((UICollectionViewCell *)v, (UICollectionView *)v.superview, pageIdx, visited);
            if (alert) return alert;
        }
        alert = bh_findValidAlertInObject(v, pageIdx, 0, visited);
        if (alert) return alert;
        v = v.superview;
    }
    return nil;
}

static void bh_triggerDownloadFromView(UIView *sourceView) {
    UIViewController *topVC = topMostController();
    UIAlertController *alert = bh_extractValidAlertFromView(sourceView);
    if (alert) {
        [topVC presentViewController:alert animated:YES completion:nil];
        return;
    }

    // 仅在纯图片视图（IGFeedPhotoView）下启用直取已渲染高清图兜底，避免视频误存静态缩略图
    BOOL isPhotoView = ([sourceView viewWithTag:9991] != nil);
    if (isPhotoView) {
        UIImage *fallbackImg = nil;
        CGFloat bestArea = 0.0;
        bh_findLargestImage(sourceView, &fallbackImg, &bestArea, 0);
        if (fallbackImg) {
            NSData *jpegData = UIImageJPEGRepresentation(fallbackImg, 0.98);
            if (jpegData.length > 0) {
                NSString *docPath = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
                NSURL *outURL = [[NSURL fileURLWithPath:docPath] URLByAppendingPathComponent:[NSString stringWithFormat:@"%@.jpg", NSUUID.UUID.UUIDString]];
                if ([jpegData writeToURL:outURL atomically:YES]) {
                    [BHIManager showSaveVC:outURL];
                    return;
                }
            }
        }
    }

    UIAlertController *errAlert = [UIAlertController alertControllerWithTitle:@"BHInstagram" message:@"未识别到当前媒体，请滑动一下后重试" preferredStyle:UIAlertControllerStyleAlert];
    [errAlert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleCancel handler:nil]];
    [topVC presentViewController:errAlert animated:YES completion:nil];
}

static UIButton *bh_ensureFloatingDownloadButton(UIView *container, NSInteger tag, CGFloat size) {
    UIButton *btn = (UIButton *)[container viewWithTag:tag];
    if (!btn) {
        btn = [UIButton buttonWithType:UIButtonTypeSystem];
        btn.tag = tag;
        btn.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.48];
        btn.tintColor = [UIColor whiteColor];
        btn.layer.cornerRadius = size * 0.5;
        btn.layer.borderWidth = 0.8;
        btn.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.35].CGColor;
        btn.layer.shadowColor = [UIColor blackColor].CGColor;
        btn.layer.shadowOpacity = 0.35;
        btn.layer.shadowOffset = CGSizeMake(0, 1);
        btn.layer.shadowRadius = 2;
        btn.clipsToBounds = NO;
        UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:size * 0.44 weight:UIImageSymbolWeightBold];
        [btn setImage:[UIImage systemImageNamed:@"arrow.down" withConfiguration:cfg] forState:UIControlStateNormal];

        __weak UIView *weakContainer = container;
        [btn addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull action) {
            UIView *strongC = weakContainer;
            if (strongC) bh_triggerDownloadFromView(strongC);
        }] forControlEvents:UIControlEventTouchUpInside];

        [container addSubview:btn];
    }
    btn.hidden = NO;
    [container bringSubviewToFront:btn];
    return btn;
}

static BOOL bh_hasAncestorWithDownloadTag(UIView *view, NSInteger tag) {
    UIView *v = view.superview;
    for (int i = 0; i < 8 && v; i++) {
        if ([v viewWithTag:tag]) return YES;
        v = v.superview;
    }
    return NO;
}

// 4.1 所有信息流 / 探索页 / 个人主页的图片右上角下载键
%hook IGFeedPhotoView
- (void)layoutSubviews {
    %orig;
    if (![BHIManager downloadVideos]) return;
    UIView *v = (UIView *)self;
    if (v.bounds.size.width < 180.0 || v.bounds.size.height < 140.0) {
        UIView *old = [v viewWithTag:9991];
        if (old) old.hidden = YES;
        return;
    }
    if (bh_hasAncestorWithDownloadTag(v, 9993) || bh_hasAncestorWithDownloadTag(v, 9994)) {
        UIView *old = [v viewWithTag:9991];
        if (old) old.hidden = YES;
        return;
    }
    CGFloat sz = 34.0;
    UIButton *btn = bh_ensureFloatingDownloadButton(v, 9991, sz);
    btn.frame = CGRectMake(v.bounds.size.width - sz - 12.0, 12.0, sz, sz);
}
%end

// 4.2 所有信息流 / 探索页 / 个人主页的视频右上角下载键
%hook IGFeedItemVideoView
- (void)layoutSubviews {
    %orig;
    if (![BHIManager downloadVideos]) return;
    UIView *v = (UIView *)self;
    if (v.bounds.size.width < 180.0 || v.bounds.size.height < 140.0) {
        UIView *old = [v viewWithTag:9992];
        if (old) old.hidden = YES;
        return;
    }
    if (bh_hasAncestorWithDownloadTag(v, 9993) || bh_hasAncestorWithDownloadTag(v, 9994)) {
        UIView *old = [v viewWithTag:9992];
        if (old) old.hidden = YES;
        return;
    }
    CGFloat sz = 34.0;
    UIButton *btn = bh_ensureFloatingDownloadButton(v, 9992, sz);
    btn.frame = CGRectMake(v.bounds.size.width - sz - 12.0, 12.0, sz, sz);
}
%end

// 4.3 Reels 全屏视频/图片/轮播专属置顶下载键
static void bh_layoutReelsDownloadButton(UIView *view) {
    if (![BHIManager downloadVideos]) return;
    if (view.bounds.size.width < 220.0 || view.bounds.size.height < 350.0) return;
    CGFloat sz = 38.0;
    CGFloat topInset = view.safeAreaInsets.top;
    if (topInset < 20.0) topInset = 44.0;
    UIButton *btn = bh_ensureFloatingDownloadButton(view, 9993, sz);
    btn.frame = CGRectMake(view.bounds.size.width - sz - 14.0, topInset + 72.0, sz, sz);
}

%hook IGSundialViewerControlsOverlayView
- (void)layoutSubviews {
    %orig;
    bh_layoutReelsDownloadButton((UIView *)self);
}
%end

%hook _TtC30IGSundialViewerControlsOverlay34IGSundialViewerControlsOverlayView
- (void)layoutSubviews {
    %orig;
    bh_layoutReelsDownloadButton((UIView *)self);
}
%end

%hook IGSundialViewerVideoCell
- (void)layoutSubviews {
    %orig;
    UIView *v = (UIView *)self;
    if (![v viewWithTag:9993]) {
        bh_layoutReelsDownloadButton(v);
    }
}
%end

%hook IGSundialViewerPhotoCell
- (void)layoutSubviews {
    %orig;
    UIView *v = (UIView *)self;
    if (![v viewWithTag:9993]) {
        bh_layoutReelsDownloadButton(v);
    }
}
%end

// 4.4 快拍（Story）全屏置顶下载键
%hook IGStoryFullscreenCell
- (void)layoutSubviews {
    %orig;
    if (![BHIManager downloadVideos]) return;
    UIView *v = (UIView *)self;
    if (v.bounds.size.width < 220.0 || v.bounds.size.height < 350.0) return;
    CGFloat sz = 36.0;
    CGFloat topInset = v.safeAreaInsets.top;
    if (topInset < 20.0) topInset = 44.0;
    UIButton *btn = bh_ensureFloatingDownloadButton(v, 9994, sz);
    btn.frame = CGRectMake(v.bounds.size.width - sz - 14.0, topInset + 84.0, sz, sz);
}
%end
