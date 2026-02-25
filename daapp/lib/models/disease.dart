import 'package:flutter/material.dart';

class DiseaseInfo {
  final String id;
  final String name;
  final String description;
  final String treatment;
  final double confidence;
  final DateTime detectionDate;
  final List<String> symptoms;
  final List<String> preventionTips;

  DiseaseInfo({
    required this.id,
    required this.name,
    required this.description,
    required this.treatment,
    required this.confidence,
    required this.detectionDate,
    this.symptoms = const [],
    this.preventionTips = const [],
  });

  String get severity {
    if (confidence >= 90) return 'High Risk';
    if (confidence >= 70) return 'Medium Risk';
    return 'Low Risk';
  }

  Color get severityColor {
    if (confidence >= 90) return Colors.red;
    if (confidence >= 70) return Colors.orange;
    return Colors.yellow;
  }
}