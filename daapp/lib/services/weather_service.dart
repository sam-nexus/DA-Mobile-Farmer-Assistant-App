import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/env_config.dart';
import '../models/weather.dart';

class WeatherService {
  final String _baseUrl = 'https://api.openweathermap.org/data/2.5';
  static const String _cacheKey = 'cached_weather';
  static const String _forecastCacheKey = 'cached_forecast';

  // --- Public API methods (unchanged) ---
  Future<Weather> getCurrentWeather(double lat, double lon) async {
    try {
      final response = await http.get(
        Uri.parse(
          '$_baseUrl/weather?lat=$lat&lon=$lon&appid=${EnvConfig.weatherApiKey}&units=metric',
        ),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final weather = Weather.fromJson(data);
        await _cacheWeatherData(weather);
        return weather;
      } else {
        throw Exception('Failed to load weather: ${response.statusCode}');
      }
    } catch (e) {
      try {
        return await _getCachedWeather();
      } catch (cacheError) {
        throw Exception('No internet and no cached data');
      }
    }
  }

  Future<List<Weather>> getForecast(double lat, double lon) async {
    try {
      final response = await http.get(
        Uri.parse(
          '$_baseUrl/forecast?lat=$lat&lon=$lon&appid=${EnvConfig.weatherApiKey}&units=metric',
        ),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        List<Weather> forecast = (data['list'] as List)
            .map((item) => Weather.fromJson(item))
            .toList()
            .take(7)
            .toList();
        await _cacheForecastData(forecast);
        return forecast;
      } else {
        throw Exception('Failed to load forecast: ${response.statusCode}');
      }
    } catch (e) {
      try {
        return await _getCachedForecast();
      } catch (cacheError) {
        return [];
      }
    }
  }

  // --- Cache access methods (unchanged) ---
  Future<Weather?> getLastCachedWeather() async {
    try {
      return await _getCachedWeather();
    } catch (e) {
      return null;
    }
  }

  Future<List<Weather>?> getLastCachedForecast() async {
    try {
      return await _getCachedForecast();
    } catch (e) {
      return null;
    }
  }

  // --- NEW: Farmer‑friendly plain language explanation ---
  /// Returns a simple, actionable weather explanation for farmers.
  /// Example: "It's sunny and 28°C. Good for planting. No rain expected today."
  static String getFarmerFriendlyExplanation(Weather weather) {
    final temp = weather.temperature.round();
    final condition = weather.condition.toLowerCase();
    final humidity = weather.humidity;
    final wind = weather.windSpeed;
    final rain = weather.rainfall ?? 0.0;

    String advice = '';

    // Temperature advice
    if (temp < 15) {
      advice += 'Cold ($temp°C). Avoid planting sensitive crops. ';
    } else if (temp > 35) {
      advice += 'Very hot ($temp°C). Provide shade and water early morning. ';
    } else if (temp >= 20 && temp <= 30) {
      advice += 'Nice temperature ($temp°C). Ideal for most farming activities. ';
    } else {
      advice += 'Temperature is $temp°C. ';
    }

    // Condition and rain
    if (condition.contains('rain')) {
      advice += 'Rain expected. ';
      if (rain > 5) {
        advice += 'Heavy rain – postpone spraying. ';
      } else {
        advice += 'Light rain – good for planting. ';
      }
    } else if (condition.contains('cloud')) {
      advice += 'Cloudy sky – good for transplanting. ';
    } else if (condition.contains('sun') || condition.contains('clear')) {
      advice += 'Sunny – good for harvesting and drying crops. ';
    } else {
      advice += 'Skies are $condition. ';
    }

    // Humidity
    if (humidity > 80) {
      advice += 'High humidity – risk of fungal diseases. ';
    } else if (humidity < 40) {
      advice += 'Low humidity – irrigate crops. ';
    }

    // Wind
    if (wind > 15) {
      advice += 'Strong wind – avoid spraying. ';
    } else if (wind > 25) {
      advice += 'Very windy – secure structures. ';
    }

    // If no specific advice was added, give a neutral positive statement
    if (advice.isEmpty) {
      advice = 'Good weather for farming. Check crops regularly.';
    }

    return advice.trim();
  }

  // --- Private caching methods (unchanged) ---
  Future<void> _cacheWeatherData(Weather weather) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKey, json.encode(weather.toJson()));
  }

  Future<Weather> _getCachedWeather() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_cacheKey);
    if (cached != null) {
      return Weather.fromJson(json.decode(cached));
    }
    throw Exception('No cached data available');
  }

  Future<void> _cacheForecastData(List<Weather> forecast) async {
    final prefs = await SharedPreferences.getInstance();
    final forecastJson = json.encode(forecast.map((w) => w.toJson()).toList());
    await prefs.setString(_forecastCacheKey, forecastJson);
  }

  Future<List<Weather>> _getCachedForecast() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_forecastCacheKey);
    if (cached != null) {
      final List<dynamic> jsonList = json.decode(cached);
      return jsonList.map((json) => Weather.fromJson(json)).toList();
    }
    throw Exception('No cached forecast available');
  }
}