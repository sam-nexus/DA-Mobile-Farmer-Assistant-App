import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/env_config.dart';

class GeminiService {
  static const String _baseUrl = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';

  int _requestCount = 0;
  DateTime _lastRequestReset = DateTime.now();
  final int _maxRequestsPerMinute = 50;

  bool _checkRateLimit() {
    final now = DateTime.now();
    if (now.difference(_lastRequestReset).inMinutes >= 1) {
      _requestCount = 0;
      _lastRequestReset = now;
    }
    if (_requestCount >= _maxRequestsPerMinute) return false;
    _requestCount++;
    return true;
  }

  Future<String> getFarmingResponse(String userMessage) async {
    final apiKey = EnvConfig.geminiApiKey;
    if (apiKey.isEmpty) return _getLocalizedFallback('api_key_missing');
    if (!_checkRateLimit()) return _getLocalizedFallback('rate_limit_exceeded');

    final prompt = '''
You are an expert farming assistant for Ethiopian farmers. Provide concise, practical advice on crops (maize, wheat, teff, coffee, barley, sorghum), planting, pests, irrigation, fertilizers, weather, and market prices. Keep responses clear and actionable (2–5 sentences). If unsure, say so.

Farmer's question: "$userMessage"
''';

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl?key=$apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'contents': [{'parts': [{'text': prompt}]}],
          'generationConfig': {
            'temperature': 0.7,
            'maxOutputTokens': 4096,      // 👈 Increased for longer answers
            'topP': 0.9,
            'topK': 40
          },
          'safetySettings': [
            {'category': 'HARM_CATEGORY_HARASSMENT', 'threshold': 'BLOCK_MEDIUM_AND_ABOVE'},
            {'category': 'HARM_CATEGORY_HATE_SPEECH', 'threshold': 'BLOCK_MEDIUM_AND_ABOVE'},
            {'category': 'HARM_CATEGORY_SEXUALLY_EXPLICIT', 'threshold': 'BLOCK_MEDIUM_AND_ABOVE'},
            {'category': 'HARM_CATEGORY_DANGEROUS_CONTENT', 'threshold': 'BLOCK_MEDIUM_AND_ABOVE'},
          ]
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['candidates'] != null && data['candidates'].isNotEmpty) {
          final candidate = data['candidates'][0];
          if (candidate['finishReason'] == 'SAFETY') {
            return "I can't provide advice on that topic. Please ask about farming practices.";
          }
          final text = candidate['content']['parts'][0]['text'].trim();
          
          // Log for debugging
          print('✅ Gemini response length: ${text.length} chars');

          // Optional: warn if truncated
          if (candidate['finishReason'] == 'MAX_TOKENS') {
            return text + "\n\n_[Response shortened. Ask a more specific question.]_";
          }
          return text;
        } else {
          return _getLocalizedFallback('no_response');
        }
      } else if (response.statusCode == 429) {
        return _getLocalizedFallback('quota_exceeded');
      } else {
        print('Gemini API error: ${response.statusCode}');
        return _getLocalizedFallback('api_error');
      }
    } catch (e) {
      print('Exception: $e');
      return _getLocalizedFallback('network_error');
    }
  }

  String _getLocalizedFallback(String errorType) {
    switch (errorType) {
      case 'api_key_missing':
        return "⚠️ API key missing. Please add GEMINI_API_KEY to your .env file.";
      case 'rate_limit_exceeded':
        return "⏱️ Too many requests. Please wait a minute and try again.";
      case 'quota_exceeded':
        return "📊 Daily limit reached. Try again tomorrow or upgrade your plan.";
      case 'api_error':
        return "🔄 Service temporarily unavailable. Please try again later.";
      case 'network_error':
        return "📡 Network error. Check your internet connection.";
      case 'no_response':
        return "🤔 No response received. Please rephrase your question.";
      default:
        return "🌱 I'm here to help! Ask about planting, pests, or market prices.";
    }
  }
}