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
    final prompt = _buildPrompt(current, forecast, language);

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
        throw Exception('Failed to generate advice: ${response.statusCode}');
      }
    } catch (e) {
      // Fallback to static English advice if API fails
      return getFallbackAdvice(current); // still English, but you can later extend
    }
  }

  String _buildPrompt(Weather current, List<Weather> forecast, String language) {
    String forecastSummary = forecast.take(3).map((w) {
      return '${w.condition}, ${w.temperature}°C, humidity ${w.humidity}%';
    }).join('; ');

    // Map language code to full name for the prompt
    String languageName;
    switch (language) {
      case 'am':
        languageName = 'Amharic';
        break;
      case 'om':
        languageName = 'Afan Oromo';
        break;
      default:
        languageName = 'English';
    }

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

  /// Fallback advice in English (used when API fails).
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