import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/market.dart';

class MarketService {
  final String _baseUrl = dotenv.env['API_BASE_URL'] ?? 'https://daapp-admin.onrender.com';
  final String _endpoint = '/api/market-prices'; // adjust if needed

  Future<List<MarketPrice>> fetchMarketPrices() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl$_endpoint'));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => _parseMarketPrice(json)).toList();
      } else {
        throw Exception('Failed to load market prices: ${response.statusCode}');
      }
    } catch (e) {
      // Fallback to empty list (or you could rethrow and let screen handle error)
      return [];
    }
  }

  MarketPrice _parseMarketPrice(Map<String, dynamic> json) {
    final cropName = json['cropName'] ?? 'Unknown';
    final pricePerQuintal = (json['pricePerQuintal'] as num?)?.toDouble() ?? 0.0;
    final previousPrice = (json['previousPrice'] as num?)?.toDouble() ?? pricePerQuintal;
    final change = pricePerQuintal - previousPrice;
    final changePercentage = previousPrice != 0 ? (change / previousPrice) * 100 : 0.0;

    // Convert from per quintal to per kg for UI consistency (assuming 1 quintal = 100 kg)
    final pricePerKg = pricePerQuintal / 100;

    // Build trend string
    String trend;
    if (changePercentage > 0) {
      trend = '↑ ${changePercentage.toStringAsFixed(1)}%';
    } else if (changePercentage < 0) {
      trend = '↓ ${changePercentage.abs().toStringAsFixed(1)}%';
    } else {
      trend = '→ 0%';
    }

    return MarketPrice(
      crop: cropName,
      market: json['market'] ?? 'Unknown Market',
      price: pricePerKg, // store as per kg
      unit: 'ETB/kg',     // fixed unit
      trend: trend,
      changePercentage: changePercentage,
      updateTime: _parseDate(json['updatedAt']),
    );
  }

  DateTime _parseDate(String? dateStr) {
    try {
      if (dateStr == null) return DateTime.now();
      return DateTime.parse(dateStr);
    } catch (e) {
      return DateTime.now();
    }
  }
}