import 'dart:ui' as ui show PlatformDispatcher;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; // for kDebugMode
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:farmer_assistant/providers/auth_provider.dart';
import 'package:farmer_assistant/providers/theme_provider.dart';
import 'package:farmer_assistant/providers/language_provider.dart';
import 'package:farmer_assistant/screens/welcome_screen.dart';
import 'package:farmer_assistant/screens/main_app_screen.dart';
import 'package:farmer_assistant/theme/app_theme.dart';
import 'package:farmer_assistant/providers/weather_provider.dart';
import 'package:farmer_assistant/services/notification_service.dart';
import 'package:farmer_assistant/screens/notifications_screen.dart';
import 'package:farmer_assistant/screens/login_screen.dart';

// Global navigator key to navigate from background messages
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  // Ensure Flutter binding is initialized before any async calls
  WidgetsFlutterBinding.ensureInitialized();

  // ------------------------------------------------------------
  // Global error handler – catches all uncaught Flutter errors
  // ------------------------------------------------------------
  FlutterError.onError = (FlutterErrorDetails details) {
    // Print to console with full stack trace
    FlutterError.dumpErrorToConsole(details);
    // Optionally show a dialog (only in debug mode)
    if (kDebugMode) {
      // You could add a dialog here, but console is sufficient
    }
  };

  // Catch asynchronous errors (e.g., from Future, Timer, etc.)
  ui.PlatformDispatcher.instance.onError = (error, stack) {
    print('═══════════════════════════════════════════════════════════');
    print('Uncaught asynchronous error:');
    print('Error: $error');
    print('Stack trace: $stack');
    print('═══════════════════════════════════════════════════════════');
    // Return true to prevent the error from being treated as unhandled
    return true;
  };
  // ------------------------------------------------------------

  // Initialize Firebase
  await Firebase.initializeApp();

  // Initialize local notifications plugin (for foreground messages)
  final FlutterLocalNotificationsPlugin localNotifications = FlutterLocalNotificationsPlugin();
  const AndroidInitializationSettings androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const DarwinInitializationSettings iosSettings = DarwinInitializationSettings();
  const InitializationSettings initSettings = InitializationSettings(
    android: androidSettings,
    iOS: iosSettings,
  );
  await localNotifications.initialize(initSettings);

  // Setup Firebase Messaging handlers
  await setupFirebaseMessaging(localNotifications);

  // Load environment variables
  await dotenv.load(fileName: ".env");

  final prefs = await SharedPreferences.getInstance();
  final isDarkMode = prefs.getBool('isDarkMode') ?? false;
  final languageCode = prefs.getString('language') ?? 'en';

  // Convert language code to Language enum
  Language initialLanguage;
  switch (languageCode) {
    case 'am':
      initialLanguage = Language.amharic;
      break;
    case 'om':
      initialLanguage = Language.afanOromo;
      break;
    default:
      initialLanguage = Language.english;
  }

  // Create providers
  final authProvider = AuthProvider();
  final themeProvider = ThemeProvider(isDarkMode);
  final languageProvider = LanguageProvider(initialLanguage);

  // Initialize auth provider (loads saved user)
  await authProvider.initialize();

  // If the user is already logged in, register the FCM token
  if (authProvider.isLoggedIn && authProvider.token != null) {
    try {
      final fcmToken = await FirebaseMessaging.instance.getToken();
      if (fcmToken != null) {
        final notificationService = NotificationService();
        await notificationService.registerToken(fcmToken, authProvider.token!);
      }
    } catch (e) {
      debugPrint('FCM token registration failed: $e');
    }
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider.value(value: languageProvider),
        ChangeNotifierProvider(create: (_) => WeatherProvider()..initializeWeather()),
      ],
      child: const FarmerAssistantApp(),
    ),
  );
}

/// Setup Firebase Messaging listeners for foreground, background, and terminated states
Future<void> setupFirebaseMessaging(FlutterLocalNotificationsPlugin localNotifications) async {
  // Request permissions
  NotificationSettings settings = await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );
  if (settings.authorizationStatus != AuthorizationStatus.authorized) {
    debugPrint('User denied notification permission');
    return;
  }

  // Listen for token refresh and re-register
  FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
    final authToken = await getStoredAuthToken();
    if (authToken != null) {
      await NotificationService().registerToken(newToken, authToken);
    }
  });

  // Handle foreground messages (app is open)
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    _showLocalNotification(localNotifications, message);
  });

  // Handle background/terminated message tap (app was closed or in background)
  FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageTap);
  
  // Handle initial message when app is opened from terminated state
  RemoteMessage? initialMessage = await FirebaseMessaging.instance.getInitialMessage();
  if (initialMessage != null) {
    _handleMessageTap(initialMessage);
  }
}

/// Show local notification when app is in foreground
void _showLocalNotification(FlutterLocalNotificationsPlugin localNotifications, RemoteMessage message) {
  const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
    'farmer_channel',
    'Farmer Assistant Notifications',
    importance: Importance.high,
    priority: Priority.high,
  );
  const DarwinNotificationDetails iosDetails = DarwinNotificationDetails();
  const NotificationDetails details = NotificationDetails(
    android: androidDetails,
    iOS: iosDetails,
  );
  localNotifications.show(
    message.hashCode,
    message.notification?.title ?? 'New Notification',
    message.notification?.body ?? '',
    details,
  );
}

/// Handle tap on notification – navigate to NotificationsScreen
void _handleMessageTap(RemoteMessage message) {
  navigatorKey.currentState?.pushNamed('/notifications');
}

/// Helper to retrieve stored auth token from SharedPreferences
Future<String?> getStoredAuthToken() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('auth_token');
}

class FarmerAssistantApp extends StatelessWidget {
  const FarmerAssistantApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<ThemeProvider, LanguageProvider>(
      builder: (context, themeProvider, languageProvider, child) {
        return MaterialApp(
          title: 'DA Mobile',
          debugShowCheckedModeBanner: false,
          navigatorKey: navigatorKey,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeProvider.themeMode,
          locale: languageProvider.getLocale(),
          supportedLocales: const [
            Locale('en', 'US'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          localeResolutionCallback: (deviceLocale, supportedLocales) {
            return const Locale('en', 'US');
          },
          routes: {
            '/notifications': (context) => const NotificationsScreen(),
          },
          home: Consumer<AuthProvider>(
            builder: (context, authProvider, child) {
              if (!authProvider.isInitialized) {
                return const AnimatedSplashScreen();
              }
              return authProvider.isLoggedIn
                  ? const MainAppScreen()
                  : const WelcomeScreen();
            },
          ),
        );
      },
    );
  }
}

/// Animated splash screen with professional fade and scale animations
class AnimatedSplashScreen extends StatefulWidget {
  const AnimatedSplashScreen({super.key});

  @override
  State<AnimatedSplashScreen> createState() => _AnimatedSplashScreenState();
}

class _AnimatedSplashScreenState extends State<AnimatedSplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final logoSize = size.width * 0.35;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? Colors.grey.shade900 : Colors.white,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ScaleTransition(
                scale: _scaleAnimation,
                child: Container(
                  width: logoSize,
                  height: logoSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        Colors.green.shade700,
                        Colors.green.shade300,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 15,
                        spreadRadius: 2,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.agriculture,
                      size: 60,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 40),
              FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  children: [
                    const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'DA Mobile',
                      style: TextStyle(
                        fontSize: size.width * 0.055,
                        fontWeight: FontWeight.bold,
                        color: isDarkMode ? Colors.white : Colors.green.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}