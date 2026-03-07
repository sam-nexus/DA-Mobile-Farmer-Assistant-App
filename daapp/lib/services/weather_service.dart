import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/env_config.dart';
import '../models/weather.dart';

class WeatherService {
  final String _baseUrl = 'https://api.openweathermap.org/data/2.5';
  static const String _cacheKey = 'cached_weather';
  static const String _forecastCacheKey = 'cached_forecast';

  Future<Weather> getCurrentWeather(double lat, double lon) async {
    try {
      final response = await http.get(
        Uri.parse(
          '$_baseUrl/weather?lat=$lat&lon=$lon&appid=${EnvConfig.weatherApiKey}&units=metric'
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
      // Try to return cached data on error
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
          '$_baseUrl/forecast?lat=$lat&lon=$lon&appid=${EnvConfig.weatherApiKey}&units=metric'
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

  // --- New public methods to retrieve cached data ---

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

  // --- Private caching methods ---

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