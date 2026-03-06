import 'package:flutter/material.dart';
import '../services/weather_service.dart';
import '../models/weather.dart';
import 'package:geolocator/geolocator.dart';

class WeatherProvider extends ChangeNotifier {
  final WeatherService _weatherService = WeatherService();
  
  Weather? _currentWeather;
  List<Weather> _forecast = [];
  bool _isLoading = false;
  String? _error;
  
  // Getters
  Weather? get currentWeather => _currentWeather;
  List<Weather> get forecast => _forecast;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  // Initialize weather data
  Future<void> initializeWeather() async {
    await _getLocationAndFetchWeather();
  }
  
  // Refresh weather data
  Future<void> refreshWeather() async {
    await _getLocationAndFetchWeather();
  }
  
  // Get location and fetch weather
  Future<void> _getLocationAndFetchWeather() async {
    _setLoading(true);
    _clearError();
    
    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _setError('location_services_disabled');
        _setLoading(false);
        return;
      }

      // Check and request permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _setError('location_permission_denied');
          _setLoading(false);
          return;
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        _setError('location_permission_permanent');
        _setLoading(false);
        return;
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
      );

      await _fetchWeatherData(position.latitude, position.longitude);
    } catch (e) {
      _setError('location_error');
      _setLoading(false);
    }
  }
  
  // Fetch weather data from service
  Future<void> _fetchWeatherData(double lat, double lon) async {
    try {
      // Fetch current weather and forecast in parallel
      final results = await Future.wait([
        _weatherService.getCurrentWeather(lat, lon),
        _weatherService.getForecast(lat, lon),
      ]);

      _currentWeather = results[0] as Weather;
      _forecast = results[1] as List<Weather>;
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _setError('weather_fetch_error');
      _setLoading(false);
    }
  }
  
  // Manual refresh with coordinates (for when user selects a location)
  Future<void> fetchWeatherForLocation(double lat, double lon) async {
    _setLoading(true);
    _clearError();
    await _fetchWeatherData(lat, lon);
  }
  
  // Helper methods
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
  
  void _setError(String error) {
    _error = error;
    notifyListeners();
  }
  
  void _clearError() {
    _error = null;
    notifyListeners();
  }
}