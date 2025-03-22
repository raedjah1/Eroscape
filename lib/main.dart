import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pov/providers/CommentProvider.dart';
import 'package:pov/providers/EventProvider.dart';
import 'package:pov/providers/LanguageProvider.dart';
import 'package:pov/providers/PaymentsProvider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/providers/SubscriptionProvider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/providers/EchoChambersProvider.dart';
import 'package:pov/screens/creator/main_screen.dart';
import 'package:pov/screens/profile_screens/upload_profile_picture_screen.dart';
import 'package:pov/screens/spectator_screens/home_screen.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:pov/services/api/comment_service.dart';
import 'package:pov/services/api/event_service.dart';
import 'package:pov/services/api/payments_service.dart';
import 'package:pov/services/api/profile_service.dart';
import 'package:pov/services/api/subscriptions_service.dart';
import 'package:pov/services/api/vision_service.dart';
import 'package:pov/services/vision_upload_queue_service.dart';
import 'package:pov/utils/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:upgrader/upgrader.dart';
import 'onboarding/welcome_page.dart';
import 'screens/authentication_screens/login_screen.dart';
import 'themes/dark_theme.dart';
import 'themes/light_theme.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:pov/services/fcm_service.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:pov/models/draft_vision.dart';
import 'package:pov/models/story_node.dart';
import 'package:pov/models/story_option.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'dart:io' show Platform;
import 'package:purchases_flutter/purchases_flutter.dart';
import 'screens/profile_screens/first_time_profile_screen.dart';
import 'package:pov/services/echo_chambers_service.dart';

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print("Handling a background message: ${message.messageId}");
}

Future<void> initPlatformState() async {
  await Purchases.setDebugLogsEnabled(true);
  
  PurchasesConfiguration? configuration;
  if (Platform.isAndroid) {
    configuration = PurchasesConfiguration("goog_tDyTyanzEQHPGppyjFHbqvwTmCC");
  } else if (Platform.isIOS) {
    configuration = PurchasesConfiguration("appl_MdmfGLIlLFcCpADTYoUdseZMhao");
  }
  
  if (configuration != null) {
    await Purchases.configure(configuration);
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SentryFlutter.init(
    (options) {
      options.dsn =
          'https://247a40f733a7933d9b1fe87ff58ed9a9@o4508664095899648.ingest.us.sentry.io/4508664098914304';
      options.tracesSampleRate = 1.0;
      options.profilesSampleRate = 1.0;
    },
    appRunner: () async {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(
          _firebaseMessagingBackgroundHandler);
      
      // Initialize RevenueCat
      await initPlatformState();
      
      await Hive.initFlutter();
      Hive.registerAdapter(DraftVisionAdapter());
      Hive.registerAdapter(StoryNodeAdapter());
      Hive.registerAdapter(StoryOptionAdapter());
      await Hive.openBox<DraftVision>('draft_visions');

      // Initialize Stripe
      Stripe.publishableKey =
          'pk_test_51PXxegE6W84H0thTc1TExROVrY2OSpkHBi7rZ0jVRx2Wf4CZ6Zns0uT8z3U5kYupW3FY7VYKElIWlTNQePCTQVQ400lP3nxLeH';
      await Stripe.instance.applySettings();

      final fcmService = FCMService();
      await fcmService.init();

      // Initialize services
      final apiService = APIIntegrationService();

      // Retrieve token from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final storedToken = prefs.getString('auth_token');

      // If a token exists, set it in the API service
      if (storedToken != null && storedToken.isNotEmpty) {
        apiService.token = storedToken;
      }

      // Initialize other services with the API service
      final commentService = CommentService(apiService);
      final eventService = EventService(apiService);
      final paymentsService = PaymentService(apiService);
      final profileService = ProfileService(apiService);
      final subscriptionService = SubscriptionsService(apiService);
      final visionService = VisionService(apiService);

      // Clear the AppLocalizations cache to ensure translations are freshly loaded
      AppLocalizations.clearCache();
      print('App initialized: Cleared translation cache to ensure fresh translations');

      runApp(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => apiService),
            Provider<SubscriptionsService>.value(value: subscriptionService),
            ChangeNotifierProvider(
                create: (_) => VisionUploadQueueService(visionService)),
            ChangeNotifierProvider(
                create: (_) => CommentProvider(commentService)),
            ChangeNotifierProvider(create: (_) => EventProvider(eventService)),
            ChangeNotifierProvider(
                create: (_) => PaymentsProvider(paymentsService)),
            ChangeNotifierProvider(
                create: (_) => ProfileProvider(profileService)),
            ChangeNotifierProvider(
                create: (_) => SubscriptionProvider(subscriptionService)),
            ChangeNotifierProvider(
                create: (_) => VisionProvider(visionService)),
            ChangeNotifierProvider(create: (_) => LanguageProvider()),
            Provider<EchoChambersService>.value(value: EchoChambersService(apiService)),
            ChangeNotifierProvider(
              create: (context) => EchoChambersProvider(
                Provider.of<EchoChambersService>(context, listen: false),
              ),
            ),
          ],
          child: const MyApp(),
        ),
      );
    },
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    
    // Print the loaded languages for debugging
    print('Supported locales: ${AppLocalizations.supportedLocales.map((l) => l.languageCode).join(', ')}');
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, _) {
        print('Building app with language: ${languageProvider.currentLanguageCode}');
        
        return ScreenUtilInit(
          designSize: const Size(375, 812), // iPhone X design size
          minTextAdapt: true,
          splitScreenMode: true,
          builder: (context, child) {
            return MaterialApp(
              title: 'POV App',
              theme: lightTheme,
              darkTheme: darkTheme,
              themeMode: ThemeMode.system,
              locale: languageProvider.currentLocale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
                // Add fallback delegate for unsupported locales
                FallbackLocalizationDelegate(),
                FallbackCupertinoLocalizationsDelegate(),
              ],
              // Add localization resolution callback
              localeResolutionCallback: (locale, supportedLocales) {
                if (locale == null) {
                  return supportedLocales.first;
                }
                
                // Check if the current locale is supported
                for (var supportedLocale in supportedLocales) {
                  if (supportedLocale.languageCode == locale.languageCode) {
                    return supportedLocale;
                  }
                }
                
                // If the locale is not supported, use English as fallback
                return const Locale('en', '');
              },
              home: Stack(
                children: [
                  UpgradeAlert(
                    child: InitialScreen(),
                  ),
                  if (languageProvider.isLoading)
                    Container(
                      color: Colors.black54,
                      child: const Center(
                        child: CircularProgressIndicator(),
                      ),
                    ),
                ],
              ),
            );
          }
        );
      }
    );
  }
}

class InitialScreen extends StatefulWidget {
  const InitialScreen({super.key});

  @override
  _InitialScreenState createState() => _InitialScreenState();
}

class _InitialScreenState extends State<InitialScreen> {
  bool _isFirstTime = true;

  @override
  void initState() {
    super.initState();
    _checkFirstTime();
  }

  Future<void> _checkFirstTime() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    bool isFirstTime = prefs.getBool('isFirstTime') ?? true;
    if (isFirstTime) {
      await prefs.setBool('isFirstTime', false);
    }

    setState(() {
      _isFirstTime = isFirstTime;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isFirstTime) {
      return WelcomePage();
    } else {
      return FutureBuilder<SharedPreferences>(
        future: SharedPreferences.getInstance(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            final prefs = snapshot.data!;
            final authToken = prefs.getString('auth_token');

            if (authToken != null && authToken.isNotEmpty) {
              final username = prefs.getString('username');

              if (username != null &&
                  username.isNotEmpty &&
                  !username.contains('@')) {
                return FutureBuilder<SharedPreferences>(
                    future: SharedPreferences.getInstance(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.done) {
                        final prefs = snapshot.data!;
                        final userMode = prefs.getString('user_mode');
                        return userMode == 'creator'
                            ? CreatorMainScreen()
                            : HomeScreen();
                      }
                      return const CircularProgressIndicator();
                    });
              } else {
                // Instead of going to UploadProfilePictureScreen, 
                // use FirstTimeProfileScreen that allows skipping
                final userMode = prefs.getString('user_mode');
                return FirstTimeProfileScreen(
                  isCreatorMode: userMode == 'creator',
                );
              }
            } else {
              return LoginScreen();
            }
          }

          return const CircularProgressIndicator();
        },
      );
    }
  }
}

// Add FallbackLocalizationDelegate
class FallbackLocalizationDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) async {
    // Use English as fallback for unsupported locales
    return const DefaultMaterialLocalizations();
  }

  @override
  bool shouldReload(FallbackLocalizationDelegate old) => false;
}

// Add FallbackCupertinoLocalizationsDelegate for Cupertino widgets
class FallbackCupertinoLocalizationsDelegate extends LocalizationsDelegate<CupertinoLocalizations> {
  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<CupertinoLocalizations> load(Locale locale) async {
    // Use English as fallback for unsupported locales
    return DefaultCupertinoLocalizations();
  }

  @override
  bool shouldReload(FallbackCupertinoLocalizationsDelegate old) => false;
}
