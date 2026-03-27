import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:farmer_assistant/providers/auth_provider.dart';
import 'package:farmer_assistant/providers/theme_provider.dart';
import 'package:farmer_assistant/providers/language_provider.dart';
import 'package:farmer_assistant/screens/welcome_screen.dart';
import 'package:farmer_assistant/screens/main_app_screen.dart';
import 'package:farmer_assistant/theme/app_theme.dart';
import 'package:farmer_assistant/providers/weather_provider.dart';
import 'package:farmer_assistant/services/notification_service.dart'; // add this import

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp();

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
      // Request permission and get FCM token
      final fcmToken = await FirebaseMessaging.instance.getToken();
      if (fcmToken != null) {
        final notificationService = NotificationService();
        await notificationService.registerToken(fcmToken, authProvider.token!);
      }
    } catch (e) {
      // Silently ignore FCM registration errors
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

class FarmerAssistantApp extends StatelessWidget {
  const FarmerAssistantApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<ThemeProvider, LanguageProvider>(
      builder: (context, themeProvider, languageProvider, child) {
        return MaterialApp(
          title: 'AI Farmer Assistant',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeProvider.themeMode,
          locale: languageProvider.getLocale(),
          supportedLocales: const [
            Locale('en', 'US'), // Only English is supported by Material
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          localeResolutionCallback: (deviceLocale, supportedLocales) {
            // Always return English for Material components to avoid errors
            // Our custom LanguageProvider will handle app content translations
            return const Locale('en', 'US');
          },
          home: Consumer<AuthProvider>(
            builder: (context, authProvider, child) {
              // Show branded splash screen while auth is initializing
              if (!authProvider.isInitialized) {
                return const SplashScreen();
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

/// A beautiful splash screen with app logo and loading indicator.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final logoSize = size.width * 0.4;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? Colors.grey.shade900 : Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // App Logo
            ClipOval(
              child: Image.asset(
                'images/appicon.png', // make sure this path exists in your assets
                width: logoSize,
                height: logoSize,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  // Fallback if image not found
                  return Container(
                    width: logoSize,
                    height: logoSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.green.withOpacity(0.2),
                    ),
                    child: Icon(
                      Icons.agriculture,
                      size: logoSize * 0.5,
                      color: Colors.green,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 30),
            // Loading spinner
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
            ),
            const SizedBox(height: 20),
            // Optional app name
            Text(
              'Farmer Assistant',
              style: TextStyle(
                fontSize: size.width * 0.06,
                fontWeight: FontWeight.bold,
                color: isDarkMode ? Colors.white : Colors.green.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}