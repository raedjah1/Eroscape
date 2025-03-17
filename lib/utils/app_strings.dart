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
  static const String dashboard = "Dashboard";
  static const String analytics = "Analytics";
  static const String library = "Library";
  static const String createVision = "Create Vision";
  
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
  static const String error = "Error";
  static const String success = "Success";
  static const String cancel = "Cancel";
  static const String confirm = "Confirm";
  static const String delete = "Delete";
  static const String save = "Save";
  static const String tryAgain = "Try Again";
  static const String somethingWentWrong = "Something went wrong";
  static const String noInternetConnection = "No internet connection";
  static const String accountBanned = "Account Banned";
  static const String ok = "OK";
  static const String reason = "Reason";
  static const String bannedUntil = "Banned until";
  static const String permanentBan = "This is a permanent ban";
  static const String noReasonProvided = "No reason provided";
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
  static const String recommendedVisions = "Recommended Visions";
  static const String recommendedEvents = "Recommended Events";
  static const String noRecommendedVisions = "No recommended visions found";
  static const String noRecommendedEvents = "No recommended events found";
  static const String failedToLoadVisions = "Failed to load visions";
  static const String failedToLoadEvents = "Failed to load events";
  static const String failedToLoadInterests = "Failed to load interests";
  static const String failedToLoadPopularInterests = "Failed to load popular interests";
  static const String noPopularCreators = "No popular creators found";
  static const String failedToLoadCreators = "Failed to load creators";
  static const String noTrendingVisions = "No trending visions found";
  
  // Misc
  static const String search = "Search";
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
} 