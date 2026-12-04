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
// 3. 真正隐藏底部栏 Reels 与私信（Direct）按钮并自动均分居中排版
// ------------------------------------------------------------
static const void *kBHOrigTabXKey = &kBHOrigTabXKey;

static void bh_collectTabButtons(UIView *root, NSMutableArray<UIView *> *outButtons) {
    Class tabBtnCls = objc_getClass("IGTabBarButton");
    for (UIView *sub in root.subviews) {
        NSString *clsName = NSStringFromClass([sub class]) ?: @"";
        if ((tabBtnCls && [sub isKindOfClass:tabBtnCls]) || [clsName containsString:@"IGTabBarButton"]) {
            [outButtons addObject:sub];
        } else if (sub.subviews.count > 0) {
            bh_collectTabButtons(sub, outButtons);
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
    for (UIView *sub in btn.subviews) {
        if (sub.accessibilityIdentifier.length) [sig appendFormat:@" %@ ", sub.accessibilityIdentifier];
        if (sub.accessibilityLabel.length) [sig appendFormat:@" %@ ", sub.accessibilityLabel];
    }
    return sig.lowercaseString;
}

static void bh_applyTabBarHiding(UIView *tabBar) {
    BOOL hideReels = [BHIManager hideReelsTab];
    BOOL hideDM = [BHIManager hideDMTab];

    NSMutableArray<UIView *> *buttons = [NSMutableArray array];
    bh_collectTabButtons(tabBar, buttons);
    if (buttons.count < 2) return;

    // 首次记录原始 x 坐标作为稳定排序键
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

    NSMutableArray<UIView *> *visibleButtons = [NSMutableArray array];
    for (UIView *btn in buttons) {
        NSString *sig = bh_tabButtonSignature(btn);
        BOOL isProtected = [sig containsString:@"mainfeed-tab"] ||
                           [sig containsString:@"explore-tab"] ||
                           [sig containsString:@"profile-tab"];
        BOOL isReels = !isProtected && (
            [sig containsString:@"reels-tab"] ||
            [sig containsString:@"reels"] ||
            [sig containsString:@"sundial"] ||
            [sig containsString:@"短视频"] ||
            [sig containsString:@"リール"]
        );
        BOOL isDM = !isProtected && (
            [sig containsString:@"direct-inbox-tab"] ||
            [sig containsString:@"direct"] ||
            [sig containsString:@"inbox"] ||
            [sig containsString:@"私信"] ||
            [sig containsString:@"消息"] ||
            [sig containsString:@"メッセージ"]
        );

        BOOL shouldHide = (hideReels && isReels) || (hideDM && isDM);
        if (shouldHide) {
            btn.hidden = YES;
            btn.alpha = 0.0;
            btn.userInteractionEnabled = NO;
        } else {
            btn.hidden = NO;
            btn.alpha = 1.0;
            btn.userInteractionEnabled = YES;
            [visibleButtons addObject:btn];
        }
    }

    if ((hideReels || hideDM) && visibleButtons.count > 0 && visibleButtons.count < buttons.count) {
        UIView *parent = visibleButtons.firstObject.superview;
        if (parent && ![parent isKindOfClass:[UIStackView class]]) {
            CGFloat totalW = parent.bounds.size.width;
            if (totalW > 100.0) {
                CGFloat slotW = totalW / (CGFloat)visibleButtons.count;
                for (NSUInteger i = 0; i < visibleButtons.count; i++) {
                    UIView *btn = visibleButtons[i];
                    CGRect f = btn.frame;
                    if (f.size.width < 10.0) f.size.width = slotW;
                    f.size.width = MIN(f.size.width, slotW);
                    f.origin.x = round(slotW * i + (slotW - f.size.width) * 0.5);
                    btn.frame = f;
                }
            }
        }
    }
}

%hook IGTabBar
- (void)layoutSubviews {
    %orig;
    bh_applyTabBarHiding((UIView *)self);
}
%end

// ------------------------------------------------------------
// 4. 全场景通用下载管理器 + 智能媒体提取 + 全画面下载键
// ------------------------------------------------------------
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
    dispatch_async(dispatch_get_main_queue(), ^{
        NSString *docPath = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
        NSString *ext = (fileExtension.length > 0) ? fileExtension : (filePath.pathExtension.length > 0 ? filePath.pathExtension : @"mp4");
        NSURL *newFilePath = [[NSURL fileURLWithPath:docPath] URLByAppendingPathComponent:[NSString stringWithFormat:@"%@.%@", NSUUID.UUID.UUIDString, ext]];
        [[NSFileManager defaultManager] moveItemAtURL:filePath toURL:newFilePath error:nil];
        [hud dismiss];
        [BHIManager showSaveVC:newFilePath];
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
        @try {
            return [obj valueForKey:key];
        } @catch (NSException *e) {
            return nil;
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

static BOOL bh_isMediaCandidate(id obj) {
    if (!obj) return NO;
    Class mediaCls = objc_getClass("IGMedia");
    if (mediaCls && [obj isKindOfClass:mediaCls]) return YES;
    if ([obj respondsToSelector:@selector(video)] || [obj respondsToSelector:@selector(photo)]) {
        if ([obj respondsToSelector:@selector(pk)] || [obj respondsToSelector:@selector(mediaType)] || [obj respondsToSelector:@selector(carouselMedias)]) {
            return YES;
        }
    }
    return NO;
}

static id bh_findMediaInObject(id obj, int depth, NSMutableSet *visited) {
    if (!obj || depth > 3) return nil;
    NSValue *ptr = [NSValue valueWithNonretainedObject:obj];
    if ([visited containsObject:ptr]) return nil;
    [visited addObject:ptr];

    if (bh_isMediaCandidate(obj)) return obj;

    NSArray<NSString *> *directKeys = @[
        @"media", @"_media", @"feedItem", @"_feedItem",
        @"currentMedia", @"currentStoryItem", @"storyItem", @"_storyItem",
        @"item", @"_item"
    ];
    for (NSString *k in directKeys) {
        id val = bh_safeReadKey(obj, k);
        if (bh_isMediaCandidate(val)) return val;
    }

    if (depth < 3) {
        NSArray<NSString *> *nestedKeys = @[
            @"viewModel", @"_viewModel", @"delegate", @"_delegate",
            @"sectionController", @"_sectionController",
            @"video", @"model", @"_model", @"dataSource", @"overlayView", @"controlsOverlay"
        ];
        for (NSString *k in nestedKeys) {
            id val = bh_safeReadKey(obj, k);
            if (val && ![val isKindOfClass:[NSString class]] && ![val isKindOfClass:[NSNumber class]]) {
                id found = bh_findMediaInObject(val, depth + 1, visited);
                if (found) return found;
            }
        }
    }
    return nil;
}

static id bh_extractMediaAndIndex(UIView *startView, NSInteger *outIndex) {
    if (outIndex) *outIndex = 0;
    NSMutableSet *visited = [NSMutableSet set];
    id foundMedia = nil;
    BOOL gotIndex = NO;

    UIResponder *cur = startView;
    for (int step = 0; step < 18 && cur; step++) {
        // 优先尝试获取多图轮播当前页码
        if (!gotIndex) {
            for (NSString *idxKey in @[@"pageControlCurrentPage", @"currentPage", @"currentCarouselIndex", @"currentIndex"]) {
                id idxObj = bh_safeReadKey(cur, idxKey);
                if ([idxObj isKindOfClass:[NSNumber class]]) {
                    if (outIndex) *outIndex = [idxObj integerValue];
                    gotIndex = YES;
                    break;
                }
            }
            if (!gotIndex && [cur isKindOfClass:[UICollectionViewCell class]]) {
                UIView *sv = [(UIView *)cur superview];
                if ([sv isKindOfClass:[UICollectionView class]]) {
                    NSIndexPath *ip = [(UICollectionView *)sv indexPathForCell:(UICollectionViewCell *)cur];
                    if (ip && [(UICollectionView *)sv numberOfItemsInSection:ip.section] > 1) {
                        // 检查是否为横向轮播集合视图
                        UICollectionViewLayout *layout = [(UICollectionView *)sv collectionViewLayout];
                        if ([layout isKindOfClass:[UICollectionViewFlowLayout class]] &&
                            [(UICollectionViewFlowLayout *)layout scrollDirection] == UICollectionViewScrollDirectionHorizontal) {
                            if (outIndex) *outIndex = ip.item;
                            gotIndex = YES;
                        }
                    }
                }
            }
        }

        if (!foundMedia) {
            foundMedia = bh_findMediaInObject(cur, 0, visited);
        }
        if (foundMedia && gotIndex) break;
        cur = [cur nextResponder];
    }

    // 兜底：若还没找到，尝试沿 superview 链再扫一次
    if (!foundMedia) {
        UIView *v = startView;
        for (int step = 0; step < 15 && v; step++) {
            foundMedia = bh_findMediaInObject(v, 0, visited);
            if (foundMedia) break;
            v = v.superview;
        }
    }
    return foundMedia;
}

static void bh_triggerDownloadFromView(UIView *sourceView) {
    NSInteger pageIdx = 0;
    id media = bh_extractMediaAndIndex(sourceView, &pageIdx);
    UIViewController *topVC = topMostController();
    if (!media) {
        UIAlertController *errAlert = [UIAlertController alertControllerWithTitle:@"BHInstagram" message:@"未识别到当前媒体，请滑动一下后重试" preferredStyle:UIAlertControllerStyleAlert];
        [errAlert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleCancel handler:nil]];
        [topVC presentViewController:errAlert animated:YES completion:nil];
        return;
    }
    UIAlertController *alert = showDownloadMediaAlert((IGMedia *)media, [BHUniversalDownloadHandler shared], pageIdx);
    if (alert) {
        [topVC presentViewController:alert animated:YES completion:nil];
    }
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

// 4.3 Reels 全屏视频/图片/轮播专属置顶下载键（位于右上角 "+" 按钮下方）
static void bh_layoutReelsDownloadButton(UIView *view) {
    if (![BHIManager downloadVideos]) return;
    if (view.bounds.size.width < 220.0 || view.bounds.size.height < 350.0) return;
    CGFloat sz = 38.0;
    CGFloat topInset = view.safeAreaInsets.top;
    if (topInset < 20.0) topInset = 44.0;
    UIButton *btn = bh_ensureFloatingDownloadButton(view, 9993, sz);
    btn.frame = CGRectMake(view.bounds.size.width - sz - 14.0, topInset + 58.0, sz, sz);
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

// 4.4 快拍（Story）全屏置顶下载键（位于右上角关闭按钮下方，不被遮挡）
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
