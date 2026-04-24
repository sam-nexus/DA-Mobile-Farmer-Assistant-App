import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/env_config.dart';
import '../models/weather.dart';

class AiAdviceService {
  static const String _adviceCachePrefix = 'ai_advice_';
  static const Duration cacheValidity = Duration(hours: 6);

  /// Generate farming advice using Gemini API in the specified language.
  /// [language] should be one of: 'en', 'am', 'om'.
  Future<String> generateAdvice(Weather current, List<Weather> forecast, String language) async {
    const locationKey = 'general';
    final cached = await getCachedAdvice(locationKey, language);
    if (cached != null) return cached;

    final prompt = _buildWeatherPrompt(current, forecast, language);
    final advice = await _callGemini(prompt, language);
    await cacheAdvice(locationKey, language, advice);
    return advice;
  }

  /// Generate a response to a user question in the specified language.
  Future<String> generateChatResponse(String userQuestion, String language) async {
    final prompt = _buildChatPrompt(userQuestion, language);
    return await _callGemini(prompt, language);
  }

  /// Common method to call Gemini API with improved error handling.
  Future<String> _callGemini(String prompt, String language) async {
    try {
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${EnvConfig.geminiApiKey}',
      );
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {
            'temperature': 0.6,      // slightly higher for more detailed output
            'topP': 0.8,
            'topK': 40,
          }
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        try {
          String text = data['candidates'][0]['content']['parts'][0]['text'] as String;
          text = text.trim();
          if (text.isEmpty || text.length < 20) {
            return _getLocalizedFallback(language);
          }
          return text;
        } catch (e) {
          return _getLocalizedFallback(language);
        }
      } else {
        print('Gemini API error: ${response.statusCode} - ${response.body}');
        return _getLocalizedFallback(language);
      }
    } catch (e) {
      print('Network error calling Gemini: $e');
      return _getLocalizedFallback(language);
    }
  }

  /// Builds a prompt that sends only the temperature (plus a minimal condition) and asks for a medium paragraph.
  String _buildWeatherPrompt(Weather current, List<Weather> forecast, String language) {
    // Extract only temperature and a one‑word condition for readability
    final currentTemp = current.temperature;
    final condition = current.condition.toLowerCase();
    String conditionSummary;
    if (condition.contains('sun') || condition.contains('clear')) conditionSummary = 'sunny';
    else if (condition.contains('rain')) conditionSummary = 'rainy';
    else if (condition.contains('cloud')) conditionSummary = 'cloudy';
    else conditionSummary = 'fair';

    // Optional: include a simple forecast temperature for the next day (still focused on temperature)
    final nextTemp = forecast.isNotEmpty ? forecast[0].temperature : null;
    final tempInfo = nextTemp != null
        ? " Tomorrow's temperature will be around ${nextTemp}°C."
        : '';

    final weatherSummary = "Current temperature: ${currentTemp}°C, $conditionSummary.$tempInfo";

    final languageName = _getLanguageName(language);

    return '''
You are an expert farming advisor for Ethiopian farmers. Based on the weather information below (focusing on temperature), give **detailed, practical advice** in a **medium‑length paragraph** (about 60‑100 words). 
The advice should cover irrigation, crop protection, planting, or harvesting as relevant.

Weather summary:
$weatherSummary

IMPORTANT INSTRUCTIONS:
1. Respond ONLY in $languageName.
2. Do NOT use any other language.
3. If $languageName is Amharic, write in Amharic script. If Afan Oromo, write in Latin script.
4. Use simple words a farmer can easily understand.
5. Write one coherent paragraph, not bullet points.

Your advice:
''';
  }

  String _buildChatPrompt(String userQuestion, String language) {
    final languageName = _getLanguageName(language);
    return '''
You are a friendly farming assistant. Answer the farmer's question below with practical advice. Keep it concise (2‑3 sentences) and easy to understand.

Question: $userQuestion

IMPORTANT INSTRUCTIONS:
1. Respond ONLY in $languageName.
2. Do NOT use any other language.
3. If $languageName is Amharic, write in Amharic script. If Afan Oromo, write in Latin script.
4. Be helpful, accurate, and concise.

Answer:
''';
  }

  String _getLanguageName(String language) {
    switch (language) {
      case 'am':
        return 'Amharic (አማርኛ)';
      case 'om':
        return 'Afan Oromo';
      default:
        return 'English';
    }
  }

  String _getLocalizedFallback(String language) {
    switch (language) {
      case 'am':
        return 'ይቅርታ፣ ለጥያቄዎ መልስ ለማግኘት አልቻልኩም። እባክዎ እንደገና ይሞክሩ።';
      case 'om':
        return 'Dhiifama, deebii gaafii keessanii argachuu hin dandeenye. Maaloo irra deebii yaali.';
      default:
        return 'Sorry, I couldn’t get an answer for your question. Please try again.';
    }
  }

  /// Fallback advice for weather (used when API fails and no cache exists).
  String getFallbackAdvice(Weather current) {
    final temp = current.temperature;
    if (temp > 35) {
      return 'High temperature alert! Ensure adequate irrigation and consider shading for sensitive crops.';
    } else if (temp < 15) {
      return 'Low temperatures may slow crop growth. Use mulching to protect young plants.';
    } else if (temp > 28 && temp <= 35) {
      return 'Warm weather is good for growth, but monitor soil moisture. Irrigate early morning or late evening.';
    } else {
      return 'Weather conditions are favourable for regular farming activities. Maintain regular monitoring.';
    }
  }

  /// Cache advice with a key based on location and language.
  Future<void> cacheAdvice(String locationKey, String language, String advice) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = '$_adviceCachePrefix${locationKey}_$language';
    await prefs.setString(cacheKey, advice);
    await prefs.setInt('${cacheKey}_timestamp', DateTime.now().millisecondsSinceEpoch);
  }

  /// Retrieve cached advice if still valid.
  Future<String?> getCachedAdvice(String locationKey, String language) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = '$_adviceCachePrefix${locationKey}_$language';
    final timestamp = prefs.getInt('${cacheKey}_timestamp');
    if (timestamp == null) return null;
    final age = DateTime.now().millisecondsSinceEpoch - timestamp;
    if (age > cacheValidity.inMilliseconds) return null;
    return prefs.getString(cacheKey);
  }
}