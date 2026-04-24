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
        final dynamic decoded = json.decode(response.body);
        List<dynamic> data;

        // Handle both array and object responses
        if (decoded is List) {
          data = decoded;
        } else if (decoded is Map<String, dynamic> && decoded.containsKey('data')) {
          data = decoded['data'] as List<dynamic>;
        } else if (decoded is Map<String, dynamic> && decoded.containsKey('prices')) {
          data = decoded['prices'] as List<dynamic>;
        } else {
          throw Exception('Unexpected API response format');
        }

        final List<MarketPrice> prices = data.map((json) => _parseMarketPrice(json)).toList();
        await _cacheRawData(data);
        return prices;
      } else {
        throw Exception('Failed to load market prices: ${response.statusCode}');
      }
    } catch (e) {
      final cached = await getCachedMarketPrices();
      if (cached != null) return cached;
      rethrow;
    }
  }

  /// Get cached market prices if available and not expired.
  Future<List<MarketPrice>?> getCachedMarketPrices() async {
    final prefs = await SharedPreferences.getInstance();
    final timestamp = prefs.getInt(_cacheTimestampKey);
    if (timestamp == null) return null;

    final age = DateTime.now().millisecondsSinceEpoch - timestamp;
    if (age > cacheValidity.inMilliseconds) return null;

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
    final cropName = json['cropName'] ?? json['crop'] ?? 'Unknown';
    final pricePerQuintal = (json['pricePerQuintal'] ?? json['price'] ?? 0).toDouble();
    final previousPrice = (json['previousPrice'] ?? pricePerQuintal).toDouble();
    final change = pricePerQuintal - previousPrice;
    final changePercentage = previousPrice != 0 ? (change / previousPrice) * 100 : 0.0;

    final pricePerKg = pricePerQuintal / 100;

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