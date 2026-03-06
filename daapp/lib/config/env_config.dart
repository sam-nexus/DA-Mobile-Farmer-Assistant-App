import 'package:flutter_dotenv/flutter_dotenv.dart';

class EnvConfig {
  static String get weatherApiKey => 
      dotenv.env['OPENWEATHER_API_KEY'] ?? '';
  static String get geminiApiKey {
    final key = dotenv.env['GEMINI_API_KEY'];
    if (key == null || key.isEmpty) {
      print('⚠️ WARNING: GEMINI_API_KEY not found in .env file');
      return '';
    }
    return key;
  }
}