import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pov/firebase_options.dart';
import 'package:pov/providers/AuthProvider.dart';
import 'package:pov/providers/CommentProvider.dart';
import 'package:pov/providers/EventProvider.dart';
import 'package:pov/providers/PaymentsProvider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/providers/SubscriptionProvider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/screens/spectator_screens/home_screen.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:pov/services/api/auth_service.dart';
import 'package:pov/services/api/comment_service.dart';
import 'package:pov/services/api/event_service.dart';
import 'package:pov/services/api/payments_service.dart';
import 'package:pov/services/api/profile_service.dart';
import 'package:pov/services/api/subscription_service.dart';
import 'package:pov/services/api/vision_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'onboarding/welcome_page.dart';
import 'screens/authentication_screens/login_screen.dart';
import 'screens/authentication_screens/HashTagScreen.dart';
import 'themes/dark_theme.dart';
import 'themes/light_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Create a GlobalKey for ScaffoldMessengerState
  final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  // Initialize services
  final apiService = APIIntegrationService();

  // Retrieve token from SharedPreferences
  final prefs = await SharedPreferences.getInstance();
  final storedToken = prefs.getString('authToken');

  // If a token exists, set it in the API service
  if (storedToken != null && storedToken.isNotEmpty) {
    apiService.token = storedToken;
  }

  // Initialize other services with the API service
  final authService = AuthService(apiService);
  final commentService = CommentService(apiService);
  final eventService = EventService(apiService);
  final paymentsService = PaymentService(apiService);
  final profileService = ProfileService(apiService);
  final subscriptionService = SubscriptionsService(apiService);
  final visionService = VisionService(apiService);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
            create: (_) => apiService), // Add APIIntegrationService here
        ChangeNotifierProvider(
            create: (_) => AuthProvider(authService, scaffoldMessengerKey)),
        ChangeNotifierProvider(create: (_) => CommentProvider(commentService)),
        ChangeNotifierProvider(create: (_) => EventProvider(eventService)),
        ChangeNotifierProvider(
            create: (_) => PaymentsProvider(paymentsService)),
        ChangeNotifierProvider(create: (_) => ProfileProvider(profileService)),
        ChangeNotifierProvider(
            create: (_) => SubscriptionProvider(subscriptionService)),
        ChangeNotifierProvider(create: (_) => VisionProvider(visionService)),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'POV App',
      theme: lightTheme, // Apply light theme
      darkTheme: darkTheme, // Apply dark theme
      themeMode: ThemeMode.system, // Use system theme mode
      home: const InitialScreen(),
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
      return const WelcomePage();
    } else {
      return FutureBuilder<SharedPreferences>(
        future: SharedPreferences.getInstance(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            final prefs = snapshot.data!;
            final authToken = prefs.getString('authToken');
            if (authToken != null && authToken.isNotEmpty) {
              return HomeScreen();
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
