import 'package:flutter/material.dart';

class WeatherData {
  final String condition;
  final double temperature;
  final int humidity;
  final double precipitation;
  final double windSpeed;
  final String date;
  final String icon;
  final String description;

  WeatherData({
    required this.condition,
    required this.temperature,
    required this.humidity,
    required this.precipitation,
    required this.windSpeed,
    required this.date,
    required this.icon,
    required this.description,
  });

  Color get color {
    switch (condition.toLowerCase()) {
      case 'sunny':
        return const Color(0xFFFFC107);
      case 'partly cloudy':
        return const Color(0xFF607D8B);
      case 'cloudy':
        return const Color(0xFF757575);
      case 'rainy':
        return const Color(0xFF2196F3);
      case 'stormy':
        return const Color(0xFF9C27B0);
      default:
        return const Color(0xFF4CAF50);
    }
  }
}