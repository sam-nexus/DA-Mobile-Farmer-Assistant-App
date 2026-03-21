import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/market.dart';

class MarketService {
  final String _baseUrl = dotenv.env['API_BASE_URL'] ?? 'https://daapp-admin.onrender.com';
  final String _endpoint = '/api/market-prices';
  static const String _cacheKey = 'cached_market_prices';
  static const String _cacheTimestampKey = 'cached_market_prices_timestamp';
  static const Duration cacheValidity = Duration(hours: 24);

  /// Fetch market prices from API, cache them, and return the list.
  Future<List<MarketPrice>> fetchMarketPrices() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl$_endpoint'));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final List<MarketPrice> prices = data.map((json) => _parseMarketPrice(json)).toList();
        await _cacheRawData(data);
        return prices;
      } else {
        throw Exception('Failed to load market prices: ${response.statusCode}');
      }
    } catch (e) {
      // On network error, try to return cached data
      final cached = await getCachedMarketPrices();
      if (cached != null) return cached;
      rethrow; // or return empty list if you prefer
    }
  }

  /// Get cached market prices if available and not expired.
  Future<List<MarketPrice>?> getCachedMarketPrices() async {
    final prefs = await SharedPreferences.getInstance();
    final timestamp = prefs.getInt(_cacheTimestampKey);
    if (timestamp == null) return null;

    final age = DateTime.now().millisecondsSinceEpoch - timestamp;
    if (age > cacheValidity.inMilliseconds) return null; // cache expired

    final cachedJson = prefs.getString(_cacheKey);
    if (cachedJson == null) return null;

    final List<dynamic> decoded = json.decode(cachedJson);
    return decoded.map((json) => _parseMarketPrice(json)).toList();
  }

  /// Save raw API response to cache with current timestamp.
  Future<void> _cacheRawData(List<dynamic> rawData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKey, json.encode(rawData));
    await prefs.setInt(_cacheTimestampKey, DateTime.now().millisecondsSinceEpoch);
  }

  /// Parse a single market price entry from API.
  MarketPrice _parseMarketPrice(Map<String, dynamic> json) {
    final cropName = json['cropName'] ?? 'Unknown';
    final pricePerQuintal = (json['pricePerQuintal'] as num?)?.toDouble() ?? 0.0;
    final previousPrice = (json['previousPrice'] as num?)?.toDouble() ?? pricePerQuintal;
    final change = pricePerQuintal - previousPrice;
    final changePercentage = previousPrice != 0 ? (change / previousPrice) * 100 : 0.0;

    // Convert from per quintal to per kg (1 quintal = 100 kg)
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
      price: pricePerKg,
      unit: 'ETB/kg',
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