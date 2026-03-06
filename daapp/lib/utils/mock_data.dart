import '../models/market.dart';
import '../models/disease.dart';
import '../models/chat.dart';
import 'package:flutter/material.dart';

class MockData {
  // Weather Data
  // static List<WeatherData> getWeatherForecast() {
  //   final now = DateTime.now();
  //   return [
  //     WeatherData(
  //       condition: 'Sunny',
  //       temperature: 28.5,
  //       humidity: 65,
  //       precipitation: 0,
  //       windSpeed: 10,
  //       date: 'Today',
  //       icon: '☀️',
  //       description: 'Perfect day for farming activities',
  //     ),
  //     WeatherData(
  //       condition: 'Partly Cloudy',
  //       temperature: 27.0,
  //       humidity: 70,
  //       precipitation: 10,
  //       windSpeed: 15,
  //       date: 'Tomorrow',
  //       icon: '⛅',
  //       description: 'Light clouds, good for planting',
  //     ),
  //     WeatherData(
  //       condition: 'Rainy',
  //       temperature: 24.5,
  //       humidity: 85,
  //       precipitation: 80,
  //       windSpeed: 20,
  //       date: DateFormat('EEEE').format(now.add(const Duration(days: 2))),
  //       icon: '🌧️',
  //       description: 'Heavy rainfall expected',
  //     ),
  //   ];
  // }

  // Market Data
  static List<MarketPrice> getMarketPrices() {
    final now = DateTime.now();
    return [
      MarketPrice(
        crop: 'Maize',
        market: 'Addis Mercato',
        price: 25.5,
        unit: 'ETB/kg',
        trend: '↑ 2.5%',
        changePercentage: 2.5,
        updateTime: now.subtract(const Duration(hours: 2)),
      ),
      MarketPrice(
        crop: 'Wheat',
        market: 'Sholla Market',
        price: 32.0,
        unit: 'ETB/kg',
        trend: '↓ 1.2%',
        changePercentage: -1.2,
        updateTime: now.subtract(const Duration(hours: 1)),
      ),
      MarketPrice(
        crop: 'Teff',
        market: 'Legehar Market',
        price: 85.0,
        unit: 'ETB/kg',
        trend: '↑ 5.3%',
        changePercentage: 5.3,
        updateTime: now.subtract(const Duration(minutes: 30)),
      ),
      MarketPrice(
        crop: 'Barley',
        market: 'Arat Kilo Market',
        price: 18.5,
        unit: 'ETB/kg',
        trend: '→ 0.0%',
        changePercentage: 0.0,
        updateTime: now.subtract(const Duration(hours: 3)),
      ),
    ];
  }

  // Disease Data
  static List<DiseaseInfo> getDiseaseHistory() {
    final now = DateTime.now();
    return [
      DiseaseInfo(
        id: '1',
        name: 'Maize Leaf Blight',
        description: 'Brown elongated lesions with yellow halos on leaves',
        treatment: 'Apply Copper-based fungicide and remove infected leaves',
        confidence: 92.5,
        detectionDate: now.subtract(const Duration(days: 1)),
        symptoms: ['Brown lesions', 'Yellow halos', 'Leaf drying'],
        preventionTips: ['Rotate crops', 'Use resistant varieties', 'Proper spacing'],
      ),
      DiseaseInfo(
        id: '2',
        name: 'Common Rust',
        description: 'Small, circular, reddish-brown pustules on leaves',
        treatment: 'Apply fungicide early and ensure proper plant spacing',
        confidence: 88.3,
        detectionDate: now.subtract(const Duration(days: 3)),
        symptoms: ['Red pustules', 'Leaf spotting', 'Early leaf drop'],
        preventionTips: ['Plant early', 'Remove debris', 'Monitor regularly'],
      ),
    ];
  }

  // Chat Questions
  static List<ChatQuestion> getQuickQuestions() {
    return [
      ChatQuestion(
        id: '1',
        text: 'Best time to plant maize?',
        icon: Icons.calendar_today,
      ),
      ChatQuestion(
        id: '2',
        text: 'How to control pests?',
        icon: Icons.bug_report,
      ),
      ChatQuestion(
        id: '3',
        text: 'Watering schedule?',
        icon: Icons.water_drop,
      ),
      ChatQuestion(
        id: '4',
        text: 'Soil treatment?',
        icon: Icons.terrain,
      ),
    ];
  }

  // Chat Messages
  static List<ChatMessage> getChatHistory() {
    final now = DateTime.now();
    return [
      ChatMessage(
        id: '1',
        text: "Hello! I'm your AI Farming Assistant. How can I help you today?",
        isUser: false,
        timestamp: now.subtract(const Duration(minutes: 30)),
      ),
      ChatMessage(
        id: '2',
        text: "What's the best time to plant maize?",
        isUser: true,
        timestamp: now.subtract(const Duration(minutes: 28)),
      ),
      ChatMessage(
        id: '3',
        text: "In Ethiopia, maize is best planted at the beginning of the rainy season (June-July). Ensure soil temperature is above 15°C for optimal germination.",
        isUser: false,
        timestamp: now.subtract(const Duration(minutes: 27)),
      ),
    ];
  }

  // Notifications
  static List<Map<String, dynamic>> getNotifications() {
    final now = DateTime.now();
    return [
      {
        'id': '1',
        'title': 'Weather Alert',
        'message': 'Heavy rainfall expected tomorrow afternoon',
        'time': now.subtract(const Duration(hours: 2)),
        'read': false,
        'type': 'weather',
        'icon': Icons.warning,
      },
      {
        'id': '2',
        'title': 'Price Update',
        'message': 'Maize prices increased by 2.5% at Addis Mercato',
        'time': now.subtract(const Duration(days: 1)),
        'read': true,
        'type': 'market',
        'icon': Icons.trending_up,
      },
      {
        'id': '3',
        'title': 'Disease Alert',
        'message': 'Maize leaf blight detected in your region',
        'time': now.subtract(const Duration(days: 2)),
        'read': true,
        'type': 'disease',
        'icon': Icons.warning,
      },
    ];
  }
}