import 'package:flutter/material.dart';


class MarketPrice {
  final String crop;
  final String market;
  final double price;
  final String unit;
  final String trend;
  final double changePercentage;
  final DateTime updateTime;

  MarketPrice({
    required this.crop,
    required this.market,
    required this.price,
    required this.unit,
    required this.trend,
    required this.changePercentage,
    required this.updateTime,
  });

  Color get trendColor {
    if (trend.contains("↑")) return const Color(0xFF4CAF50);
    if (trend.contains("↓")) return const Color(0xFFF44336);
    return const Color(0xFF9E9E9E);
  }

  IconData get trendIcon {
    if (trend.contains("↑")) return Icons.arrow_upward;
    if (trend.contains("↓")) return Icons.arrow_downward;
    return Icons.horizontal_rule;
  }
}