import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/env_config.dart';

class GeminiService {
  static const String _baseUrl = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent';

  final List<String> _apiKeys = [];
  int _currentKeyIndex = 0;

  // Rate limiting per key (50 requests per minute)
  final Map<String, int> _requestCounts = {};
  final Map<String, DateTime> _lastResetTimes = {};
  final int _maxRequestsPerMinute = 50;

  GeminiService() {
    // Read the single environment variable that may contain multiple comma‑separated keys
    final String? keysRaw = EnvConfig.geminiApiKey;
    if (keysRaw != null && keysRaw.isNotEmpty) {
      if (keysRaw.contains(',')) {
        _apiKeys.addAll(keysRaw.split(',').map((k) => k.trim()).where((k) => k.isNotEmpty));
      } else {
        _apiKeys.add(keysRaw.trim());
      }
    }
    // Initialize rate‑limit trackers for each key
    for (final key in _apiKeys) {
      _requestCounts[key] = 0;
      _lastResetTimes[key] = DateTime.now();
    }
  }

  bool _checkRateLimit(String key) {
    final now = DateTime.now();
    final lastReset = _lastResetTimes[key]!;
    if (now.difference(lastReset).inMinutes >= 1) {
      _requestCounts[key] = 0;
      _lastResetTimes[key] = now;
    }
    if (_requestCounts[key]! >= _maxRequestsPerMinute) return false;
    _requestCounts[key] = _requestCounts[key]! + 1;
    return true;
  }

  Future<String> getFarmingResponse(String userMessage) async {
    if (_apiKeys.isEmpty) {
      return '⚠️ No API keys configured. Please add GEMINI_API_KEY to your .env file.';
    }

    final int startIndex = _currentKeyIndex;
    for (int attempt = 0; attempt < _apiKeys.length; attempt++) {
      final int index = (startIndex + attempt) % _apiKeys.length;
      final String apiKey = _apiKeys[index];

      if (!_checkRateLimit(apiKey)) {
        print('⏱️ Rate limit hit for key index $index – skipping');
        continue;
      }

      final prompt = '''
You are an expert farming assistant for Ethiopian farmers. 

**IMPORTANT:** Reply in the exact same language that the farmer used in their question. If the question is in English, reply in English. If it is in Amharic, reply in Amharic. If it is in Afan Oromo, reply in Afan Oromo. Do NOT add any translation or extra explanation about language.

Provide concise, practical advice on crops (maize, wheat, teff, coffee, barley, sorghum), planting, pests, irrigation, fertilizers, weather, and market prices. Keep responses clear and actionable (2–5 sentences). If unsure, say so.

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
              'maxOutputTokens': 4096,
              'topP': 0.9,
              'topK': 40,
            },
            'safetySettings': [
              {'category': 'HARM_CATEGORY_HARASSMENT', 'threshold': 'BLOCK_MEDIUM_AND_ABOVE'},
              {'category': 'HARM_CATEGORY_HATE_SPEECH', 'threshold': 'BLOCK_MEDIUM_AND_ABOVE'},
              {'category': 'HARM_CATEGORY_SEXUALLY_EXPLICIT', 'threshold': 'BLOCK_MEDIUM_AND_ABOVE'},
              {'category': 'HARM_CATEGORY_DANGEROUS_CONTENT', 'threshold': 'BLOCK_MEDIUM_AND_ABOVE'},
            ],
          }),
        );

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          if (data['candidates'] != null && data['candidates'].isNotEmpty) {
            final candidate = data['candidates'][0];
            if (candidate['finishReason'] == 'SAFETY') {
              return "I can't provide advice on that topic. Please ask about farming practices.";
            }
            String text = candidate['content']['parts'][0]['text'].trim();
            print('✅ Gemini response (key $index) length: ${text.length} chars');

            if (candidate['finishReason'] == 'MAX_TOKENS') {
              text += '\n\n_[Response shortened. Ask a more specific question.]_';
            }
            // Remember the working key for next request
            _currentKeyIndex = index;
            return text;
          }
          // No valid candidate – try next key
          continue;
        } else if (response.statusCode == 429) {
          print('❌ Quota exceeded for key index $index (HTTP 429) – switching key');
          continue;
        } else {
          print('⚠️ Gemini API error ${response.statusCode} for key index $index');
          continue;
        }
      } catch (e) {
        print('🚨 Exception with key index $index: $e');
        continue;
      }
    }

    // All keys exhausted
    return '📊 All API keys have reached their daily limits. Please try again tomorrow.';
  }
}