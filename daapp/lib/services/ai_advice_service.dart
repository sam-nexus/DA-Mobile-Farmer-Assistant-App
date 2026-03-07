import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/env_config.dart';
import '../models/weather.dart';

class AiAdviceService {
  static const String _adviceCachePrefix = 'ai_advice_';
  static const Duration cacheValidity = Duration(hours: 6);

  /// Generate farming advice using Gemini API
  Future<String> generateAdvice(Weather current, List<Weather> forecast) async {
    final prompt = _buildPrompt(current, forecast);

    try {
      final response = await http.post(
        Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${EnvConfig.geminiApiKey}'),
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
      // Fallback to static advice if API fails
      return _fallbackAdvice(current);
    }
  }

  String _buildPrompt(Weather current, List<Weather> forecast) {
    // Summarise next 3 days for context
    String forecastSummary = forecast.take(3).map((w) {
      return '${w.condition}, ${w.temperature}°C, humidity ${w.humidity}%';
    }).join('; ');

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

Advice (2‑3 sentences):
''';
  }

  String _fallbackAdvice(Weather current) {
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

  /// Cache advice with a key based on location (city name) and date
  Future<void> cacheAdvice(String locationKey, String advice) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_adviceCachePrefix$locationKey', advice);
    await prefs.setInt('$_adviceCachePrefix${locationKey}_timestamp',
        DateTime.now().millisecondsSinceEpoch);
  }

  /// Retrieve cached advice if still valid
  Future<String?> getCachedAdvice(String locationKey) async {
    final prefs = await SharedPreferences.getInstance();
    final timestamp = prefs.getInt('$_adviceCachePrefix${locationKey}_timestamp');
    if (timestamp == null) return null;
    final age = DateTime.now().millisecondsSinceEpoch - timestamp;
    if (age > cacheValidity.inMilliseconds) return null; // expired
    return prefs.getString('$_adviceCachePrefix$locationKey');
  }
}