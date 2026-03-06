import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart'; // Add this import
import 'package:farmer_assistant/providers/auth_provider.dart';
import 'package:farmer_assistant/providers/theme_provider.dart';
import 'package:farmer_assistant/providers/language_provider.dart';
import 'package:farmer_assistant/screens/welcome_screen.dart';
import 'package:farmer_assistant/screens/main_app_screen.dart';
import 'package:farmer_assistant/theme/app_theme.dart';
import 'package:farmer_assistant/providers/weather_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load environment variables - ADD THIS LINE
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
          // Only declare English as supported for Material components
          // but we'll handle custom languages in our app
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
              // Show loading screen while auth is initializing
              if (!authProvider.isInitialized) {
                return const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(),
                  ),
                );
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