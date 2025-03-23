/// AppStrings class to store all static text used in the app
/// This makes it easier to translate the app in the future
class AppStrings {
  // Navigation
  static const String home = "Home";
  static const String discover = "Discover";
  static const String highlights = "Highlights";
  static const String calendar = "Calendar";
  static const String subscriptions = "Subscriptions";
  static const String events = "Events";
  
  // Creator Mode
  static const String creatorMode = "Creator Mode";
  static const String spectatorMode = "Spectator Mode";
  static const String switchToCreatorMode = "Switch to Creator Mode";
  static const String switchToSpectatorMode = "Switch to Spectator Mode";
  static const String backToSpectator = "Back to Spectator Mode";
  static const String dashboard = "Dashboard";
  static const String analytics = "Analytics";
  static const String library = "Library";
  static const String createVision = "Create Vision";
  
  // VR Support
  static const String vrSupportedPOV = "VR SUPPORTED POV";
  static const String playInVR = "Do you want to play this POV in VR?";
  static const String getMoreCredits = "Get More Credits";
  
  // Profile
  static const String profile = "Profile";
  static const String followers = "Followers";
  static const String following = "Following";
  static const String subscribers = "Subscribers";
  static const String editProfile = "Edit Profile";
  static const String settings = "Settings";
  static const String logout = "Logout";
  static const String language = "Language";
  static const String securityAndPrivacy = "Security & Privacy";
  
  // Authentication
  static const String login = "Login";
  static const String signup = "Sign Up";
  static const String email = "Email";
  static const String password = "Password";
  static const String forgotPassword = "Forgot Password?";
  static const String continueWithGoogle = "Continue with Google";
  static const String continueWithFacebook = "Continue with Facebook";
  static const String continueWithApple = "Continue with Apple";
  static const String firstName = "First Name";
  static const String lastName = "Last Name";
  static const String confirmPassword = "Confirm Password";
  static const String createAccount = "Create Account";
  static const String signupDescription = "Fill in your details to get started";
  static const String alreadyHaveAccount = "Already have an account?";
  static const String dontHaveAccount = "Don't have an account?";
  static const String loginDescription = "Let's Get Started with Login";
  static const String enterEmail = "Enter your Email here";
  static const String enterPassword = "Enter your Password here";
  static const String enterFirstName = "First Name";
  static const String enterLastName = "Last Name";
  static const String confirmYourPassword = "Confirm your Password";
  static const String orSeparator = "OR";
  
  // Content
  static const String trending = "Trending";
  static const String forYou = "For You";
  static const String live = "LIVE";
  static const String vr = "VR";
  static const String comments = "Comments";
  static const String likes = "Likes";
  static const String views = "Views";
  static const String share = "Share";
  static const String download = "Download";
  static const String addComment = "Add a comment...";
  static const String replyTo = "Reply to";
  static const String noCommentsYet = "No comments yet";
  static const String loading = "Loading...";
  static const String popularHashtags = "Popular Hashtags";
  static const String popularCreators = "Popular Creators";
  static const String editComment = "Edit Comment";
  static const String deleteComment = "Delete Comment";
  static const String editCommentHint = "Edit your comment...";
  static const String deleteCommentConfirmation = "Are you sure you want to delete this comment?";
  static const String failedToEditComment = "Failed to edit comment. Please try again.";
  static const String failedToLoadComments = "Failed to load comments";
  static const String deletePOV = "Delete POV";
  static const String deletePOVConfirmation = "Are you sure you want to delete this POV? This action cannot be undone.";
  static const String failedToDeletePOV = "Failed to delete POV. Please try again.";
  static const String povDeletedSuccessfully = "POV deleted successfully.";
  static const String deleting = "Deleting...";
  
  // Vision Creation
  static const String title = "Title";
  static const String description = "Description";
  static const String thumbnail = "Thumbnail";
  static const String category = "Category";
  static const String tags = "Tags";
  static const String publish = "Publish";
  static const String draft = "Draft";
  static const String uploadVideo = "Upload Video";
  static const String recordVideo = "Record Video";
  static const String goLive = "Go Live";
  
  // Payments
  static const String subscribe = "Subscribe";
  static const String tip = "Tip";
  static const String paymentMethods = "Payment Methods";
  static const String addPaymentMethod = "Add Payment Method";
  static const String purchaseHistory = "Purchase History";
  static const String subscriptionPlans = "Subscription Plans";
  
  // Errors and Alerts
  static const String error = "error";
  static const String success = "success";
  static const String cancel = "cancel";
  static const String confirm = "confirm";
  static const String delete = "delete";
  static const String save = "save";
  static const String tryAgain = "tryAgain";
  static const String somethingWentWrong = "Something went wrong";
  static const String noInternetConnection = "No internet connection";
  static const String accountBanned = "accountBanned";
  static const String ok = "ok";
  static const String reason = "reason";
  static const String bannedUntil = "bannedUntil";
  static const String permanentBan = "permanentBan";
  static const String noReasonProvided = "noReasonProvided";
  static const String failedToInitializeNotifications = "Failed to initialize notifications";
  static const String checkInternetConnection = "Something Went Wrong. Please check your internet connection and try again.";
  static const String profileDetailsUpdated = "Profile details updated successfully!";
  static const String imageTooLarge = "The image file is too large. Please choose a smaller image or try again with a lower resolution.";
  static const String errorUpdatingProfile = "Error updating profile details";
  static const String errorCheckingUsername = "Error checking username availability";
  static const String skipProfileSetup = "Skip Profile Setup?";
  static const String skipProfileSetupMessage = "You can complete your profile later, but having a username and profile picture helps others recognize you.";
  
  // Error templates with variables
  static const String errorWithMessage = "Error: {error}";
  static const String errorUpdatingProfileWithMessage = "Error updating profile details: {error}";
  static const String errorCheckingUsernameWithMessage = "Error checking username availability: {error}";
  static const String failedToUpdateNotificationToken = "Failed to update notification token: {message}";
  static const String reasonWithValue = "Reason: {reason}";
  static const String bannedUntilWithDate = "Banned until: {date}";
  
  // Time
  static const String now = "now";
  static const String today = "Today";
  static const String yesterday = "Yesterday";
  static const String daysAgo = "days ago";
  static const String hoursAgo = "hours ago";
  static const String minutesAgo = "minutes ago";
  static const String secondsAgo = "seconds ago";
  
  // Recommendations
  static const String recommendedVisions = "recommendedVisions";
  static const String recommendedEvents = "recommendedEvents";
  static const String noRecommendedVisions = "noRecommendedVisions";
  static const String noRecommendedEvents = "noRecommendedEvents";
  static const String failedToLoadVisions = "failedToLoadVisions";
  static const String failedToLoadEvents = "failedToLoadEvents";
  static const String failedToLoadInterests = "failedToLoadInterests";
  static const String failedToLoadInterestsMessage = "failedToLoadInterestsMessage";
  static const String failedToLoadPopularInterests = "failedToLoadPopularInterests";
  static const String noPopularCreators = "noPopularCreators";
  static const String noPopularEvents = "noPopularEvents";
  static const String popularEvents = "popularEvents";
  static const String failedToLoadCreators = "failedToLoadCreators";
  static const String noTrendingVisions = "noTrendingVisions";
  
  // Subscription Screen
  static const String subscribedCreators = "subscribedCreators";
  static const String trendingCreators = "trendingCreators";
  static const String discoverCreators = "discoverCreators";
  static const String notSubscribedYet = "notSubscribedYet";
  static const String checkOutTrending = "checkOutTrending";
  static const String noVisionsAvailable = "noVisionsAvailable";
  static const String creatorHasntPosted = "creatorHasntPosted";
  
  // Discover Screen
  static const String popularInterests = "popularInterests";
  
  // Navigation
  static const String searchTip = "searchTip";
  static const String createTip = "createTip";
  static const String profileTip = "profileTip";
  static const String notificationsTip = "notificationsTip";
  
  // Misc
  static const String search = "search";
  static const String notifications = "Notifications";
  static const String support = "Support";
  static const String privacyPolicy = "Privacy Policy";
  static const String termsOfService = "Terms of Service";
  static const String about = "About";
  static const String version = "Version";
  static const String letsGo = "Let's Go!";
  static const String skipForNow = "Skip for now";
  static const String welcome = "Welcome";
  static const String chooseProfilePic = "Choose Your Profile Pic";
  static const String pickUsername = "Pick a Username";
  static const String selectDateOfBirth = "Select Date of Birth";
  static const String selectGender = "Select gender";
  static const String male = "Male";
  static const String female = "Female";
  static const String other = "Other";
  static const String saving = "Saving...";
  static const String setUpProfile = "Set Up Your Profile";

  // Profile Screen Options
  static const String connectVR = "Connect VR";
  static const String manageSubscriptions = "Manage Subscriptions";
  static const String withdrawEarnings = "Withdraw Earnings";
  static const String purchasesAndSubscriptions = "Purchases and subscriptions";
  static const String ppvCollection = "PPV Collection";
  static const String watchHistory = "Watch history";
  static const String chooseInterests = "Choose Interests";
  static const String exploreInterests = "Explore Interests";
  static const String myInterests = "My Interests";
  static const String echoChambers = "Echo Chambers";
  static const String exploreEchoChambers = "Explore Echo Chambers";
  static const String discussionTopics = "Discussion Topics";
  static const String joinTheConversation = "Join the Conversation";

  // Profile Image Management
  static const String updateBannerImage = "Update Banner Image";
  static const String chooseFromGallery = "Choose from Gallery";
  static const String takeAPhoto = "Take a Photo";
  static const String removeCurrentBanner = "Remove Current Banner";
  static const String bannerUpdatedSuccess = "Banner updated successfully";
  static const String bannerUpdateFailed = "Failed to update banner. The image may be too large.";
  static const String loadingProfileData = "Loading profile data...";
  static const String selectingImage = "Selecting image...";
  
  // Profile and Edit Profile Screen
  static const String logOut = "Log Out";
  static const String bio = "Bio";
  static const String username = "Username";
  static const String profilePicture = "Profile Picture";
  static const String profileBanner = "Profile Banner";
  static const String changeYourBio = "Change your bio";
  static const String pickAUsername = "Pick a Username";
  static const String saveChanges = "Save Changes";
  static const String deleteAccount = "Delete Account";
  static const String getMore = "Get More";
  static const String comingSoonViewSubscribers = "Coming soon: View subscribers";
  
  // Form validation messages
  static const String usernameTaken = "Username is taken";
  static const String usernameInvalid = "Username can only consist of letters, numbers and underscore";
  static const String usernameLengthInvalid = "Username should be between 4 - 25 characters";
  static const String pleaseEnterValidUsername = "Please enter a valid username";
  static const String pleaseSelectProfilePicture = "Please select a profile picture";
  
  // Event and Vision Cards
  static const String hostedBy = "Hosted By:";
  
  // FirstTimeProfileScreen
  static const String setupYourProfile = "Setup Your Profile";
  static const String saveAndContinue = "Save & Continue";
  static const String enterYourBio = "Enter your bio (optional)";
  static const String profileUpdated = "Profile updated successfully!";
  static const String youCanUpdateProfileLater = "You can always update your profile later from the profile settings.";
  static const String profileSetupRequired = "Profile setup is required to use the app. Please complete all fields to continue.";
  static const String pleaseSelectDateOfBirth = "Please select your date of birth";
  static const String pleaseSelectGender = "Please select your gender";
  static const String dateOfBirth = "Date of Birth";
  static const String gender = "Gender";
} 