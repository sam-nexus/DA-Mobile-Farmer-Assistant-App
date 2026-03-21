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
    final prompt = _buildWeatherPrompt(current, forecast, language);
    return _callGemini(prompt, language);
  }

  /// Generate a response to a user question in the specified language.
  Future<String> generateChatResponse(String userQuestion, String language) async {
    final prompt = _buildChatPrompt(userQuestion, language);
    return _callGemini(prompt, language);
  }

  /// Common method to call Gemini API.
  Future<String> _callGemini(String prompt, String language) async {
    try {
      final response = await http.post(
        Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/gemini-pro:generateContent?key=${EnvConfig.geminiApiKey}'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ]
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final text = data['candidates'][0]['content']['parts'][0]['text'];
        return text;
      } else {
        throw Exception('Failed to generate response: ${response.statusCode}');
      }
    } catch (e) {
      // Return a localized fallback message based on language
      return _getLocalizedFallback(language);
    }
  }

  String _buildWeatherPrompt(Weather current, List<Weather> forecast, String language) {
    String forecastSummary = forecast.take(3).map((w) {
      return '${w.condition}, ${w.temperature}°C, humidity ${w.humidity}%';
    }).join('; ');

    String languageName = _getLanguageName(language);

    return '''
You are a farming assistant. Based on the weather data below, give concise, actionable advice for farmers. Focus on irrigation, crop protection, planting, and harvesting if relevant.

Current weather:
- Temperature: ${current.temperature}°C
- Condition: ${current.condition}
- Humidity: ${current.humidity}%
- Wind speed: ${current.windSpeed} km/h
- Rainfall: ${current.rainfall ?? 0} mm
- Pressure: ${current.pressure} hPa

Next 3 days forecast: $forecastSummary

Important: Respond in $languageName. Use simple language suitable for farmers.

Advice (2‑3 sentences):
''';
  }

  String _buildChatPrompt(String userQuestion, String language) {
    String languageName = _getLanguageName(language);

    return '''
You are a farming assistant. Answer the following farmer's question in a friendly, helpful manner. Give practical advice related to agriculture, crops, weather, market, or pests. Keep the answer concise (2‑3 sentences) and easy to understand.

Question: $userQuestion

Important: you must Respond in $languageName. Use the given language plainily and suitable for farmers.

Answer:
''';
  }

  String _getLanguageName(String language) {
    switch (language) {
      case 'am':
        return 'Amharic';
      case 'om':
        return 'Afan Oromo';
      default:
        return 'English';
    }
  }

  /// Fallback message when Gemini API fails.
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

  /// Fallback advice for weather (used when API fails).
  String getFallbackAdvice(Weather current) {
    if (current.temperature > 35) {
      return 'High temperature alert! Ensure adequate irrigation and consider shading for sensitive crops.';
    } else if (current.condition.toLowerCase().contains('rain')) {
      return 'Rain expected. Good for crops, but watch for waterlogging. Delay pesticide spraying.';
    } else if (current.humidity > 80) {
      return 'High humidity may promote fungal diseases. Monitor crops and improve air circulation.';
    } else if (current.windSpeed > 20) {
      return 'Strong winds could damage plants. Secure stakes and consider windbreaks.';
    } else {
      return 'Weather conditions are favourable for regular farming activities.';
    }
  }

  /// Cache advice with a key based on location (city name) and language.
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
    if (age > cacheValidity.inMilliseconds) return null; // expired
    return prefs.getString(cacheKey);
  }
}