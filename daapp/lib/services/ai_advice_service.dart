import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/env_config.dart';
import '../models/weather.dart';

class AiAdviceService {
  static const String _adviceCachePrefix = 'ai_advice_';
  static const Duration cacheValidity = Duration(hours: 6);
  static const String _baseUrl = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';

  final List<String> _apiKeys = [];
  int _currentKeyIndex = 0;

  // Rate limiting per key (50 requests per minute)
  final Map<String, int> _requestCounts = {};
  final Map<String, DateTime> _lastResetTimes = {};
  final int _maxRequestsPerMinute = 50;

  AiAdviceService() {
    final String? keysRaw = EnvConfig.geminiApiKey;
    if (keysRaw != null && keysRaw.isNotEmpty) {
      if (keysRaw.contains(',')) {
        _apiKeys.addAll(keysRaw.split(',').map((k) => k.trim()).where((k) => k.isNotEmpty));
      } else {
        _apiKeys.add(keysRaw.trim());
      }
    }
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

  /// Generate farming advice using Gemini API in the specified language.
  /// [language] should be one of: 'en', 'am', 'om'.
  Future<String> generateAdvice(Weather current, List<Weather> forecast, String language) async {
    const locationKey = 'general';
    final cached = await getCachedAdvice(locationKey, language);
    if (cached != null) return cached;

    final prompt = _buildWeatherPrompt(current, forecast, language);
    final advice = await _callGeminiWithRotation(prompt, language, current: current);
    await cacheAdvice(locationKey, language, advice);
    return advice;
  }

  /// Generate a response to a user question in the specified language.
  Future<String> generateChatResponse(String userQuestion, String language) async {
    final prompt = _buildChatPrompt(userQuestion, language);
    return await _callGeminiWithRotation(prompt, language);
  }

  /// Common method to call Gemini API with key rotation.
  Future<String> _callGeminiWithRotation(String prompt, String language, {Weather? current}) async {
    if (_apiKeys.isEmpty) {
      return _getDetailedFallbackAdvice(language, current);
    }

    final int startIndex = _currentKeyIndex;
    for (int attempt = 0; attempt < _apiKeys.length; attempt++) {
      final int index = (startIndex + attempt) % _apiKeys.length;
      final String apiKey = _apiKeys[index];

      if (!_checkRateLimit(apiKey)) {
        print('⏱️ Rate limit hit for key index $index – skipping');
        continue;
      }

      try {
        final url = Uri.parse('$_baseUrl?key=$apiKey');
        final response = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'contents': [
              {
                'parts': [
                  {'text': prompt}
                ]
              }
            ],
            'generationConfig': {
              'temperature': 0.6,
              'topP': 0.8,
              'topK': 40,
            }
          }),
        );

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          try {
            String text = data['candidates'][0]['content']['parts'][0]['text'] as String;
            text = text.trim();
            if (text.isEmpty || text.length < 20) {
              continue;
            }
            _currentKeyIndex = index;
            return text;
          } catch (e) {
            print('Parsing error with key $index: $e');
            continue;
          }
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

    // All keys exhausted – return detailed fallback
    return _getDetailedFallbackAdvice(language, current);
  }

  String _buildWeatherPrompt(Weather current, List<Weather> forecast, String language) {
    final currentTemp = current.temperature;
    final condition = current.condition.toLowerCase();
    String conditionSummary;
    if (condition.contains('sun') || condition.contains('clear')) conditionSummary = 'sunny';
    else if (condition.contains('rain')) conditionSummary = 'rainy';
    else if (condition.contains('cloud')) conditionSummary = 'cloudy';
    else conditionSummary = 'fair';

    final nextTemp = forecast.isNotEmpty ? forecast[0].temperature : null;
    final tempInfo = nextTemp != null
        ? " Tomorrow's temperature will be around ${nextTemp}°C."
        : '';

    final weatherSummary = "Current temperature: ${currentTemp}°C, $conditionSummary.$tempInfo";
    final languageName = _getLanguageName(language);

    return '''
You are an expert farming advisor for Ethiopian farmers. Based on the weather information below (focusing on temperature), give **detailed, practical advice** in a **medium‑length paragraph** (about 60‑100 words). 
The advice should cover irrigation, crop protection, planting, or harvesting as relevant.

Weather summary:
$weatherSummary

IMPORTANT INSTRUCTIONS:
1. Respond ONLY in $languageName.
2. Do NOT use any other language.
3. If $languageName is Amharic, write in Amharic script. If Afan Oromo, write in Latin script.
4. Use simple words a farmer can easily understand.
5. Write one coherent paragraph, add bullet points if needed.

Your advice:
''';
  }

  String _buildChatPrompt(String userQuestion, String language) {
    final languageName = _getLanguageName(language);
    return '''
You are a friendly farming assistant. Answer the farmer's question below with practical advice. Keep it concise (2‑3 sentences) and easy to understand.

Question: $userQuestion

IMPORTANT INSTRUCTIONS:
1. Respond ONLY in $languageName.
2. Do NOT use any other language.
3. If $languageName is Amharic, write in Amharic script. If Afan Oromo, write in Latin script.
4. Be helpful, accurate, and concise.
5. add a list of 3 practical tips if relevant.

Answer:
''';
  }

  String _getLanguageName(String language) {
    switch (language) {
      case 'am':
        return 'Amharic (አማርኛ)';
      case 'om':
        return 'Afan Oromo';
      default:
        return 'English';
    }
  }

  /// Detailed fallback advice that automatically switches language based on the `language` parameter.
  String _getDetailedFallbackAdvice(String language, Weather? current) {
    if (current != null) {
      // Weather-specific fallback
      final temp = current.temperature;
      final condition = current.condition.toLowerCase();
      final bool isHot = temp > 35;
      final bool isCold = temp < 15;
      final bool isWarm = temp >= 15 && temp <= 35;
      final bool isRainy = condition.contains('rain');
      final bool isSunny = condition.contains('sun') || condition.contains('clear');
      final bool isCloudy = condition.contains('cloud');

      if (language == 'am') {
        if (isHot) {
          return 'ከፍተኛ ሙቀት ለሰብል ጭንቀት ይፈጥራል። ውሃ ማጠጣትን ጨምሩ (በጠዋት ወይም ማታ ማጠጣት ይሻላል)። ለስሱ ሰብሎች ጥላ ማድረግ ጠቃሚ ነው። አፈርን በብስባሽ መሸፈን እርጥበት እንዲቆይ ይረዳል።';
        } else if (isCold) {
          return 'ዝቅተኛ ሙቀት የእፅዋት እድገትን ሊቀንስ ይችላል። ወጣት ተክሎችን ከበረዶ ለመጠበቅ አፈርን በብስባሽ ይሸፍኑ። ውሃ ማጠጣትን በመጠኑ ይቀንሱ። ጠንካራ ዝርያዎችን መትከል ይመረጣል።';
        } else if (isWarm && isSunny) {
          return 'ሙቀቱ ለሰብል እድገት ተስማሚ ነው። የአፈር እርጥበት ይከታተሉ። በማለዳ ወይም ደግሞ ማታ ማጠጣት ውሃ እንዳይበከል ይከላከላል። አረም ማጥፋት እና ተገቢ ማዳበሪያ መጠቀም ምርትን ይጨምራል።';
        } else if (isRainy) {
          return 'ዝናብ ለሰብል ጥሩ ነው ነገር ግን በጣም ከበዛ ችግር ይፈጥራል። ውሃ እንዳይቆም ለማድረግ የፍሳሽ ማስወጫ ቦዮችን ያዘጋጁ። ለፈንገስ በሽታ መከላከያ ይርጩ። በዝናብ ወቅት ማዳበሪያን መጠቀም አይመከርም።';
        } else if (isCloudy) {
          return 'ደመናማ አየር ለሰብል ጭንቀት አያስከትልም። ነገር ግን እርጥበት ስለሚበዛ ለፈንገስ በሽታ ተጠንቀቁ። ቅጠሎችን ይመልከቱ። ዝናብ ካልጣለ መጠነኛ ውሃ ማጠጣት ያስፈልጋል።';
        }
      } else if (language == 'om') {
        if (isHot) {
          return 'Ho’iinsi guddaan biqiltoota dhiphisa. Bishaan gahumsaan obaasi (ganama ykn galgala irra obaasuu caalessa). Biqiltoota laafanif gaaddisa gochuun bu’aa qaba. Lafaa cinaacha fayyadamuu jiidhina eegudhaaf gargaara.';
        } else if (isCold) {
          return 'Qorraa’inni biqiltoota guddachuuf miidhaa geessisuu danda’a. Biqiltoota ijoofi cinaacha itti hammi. Bishaan obaasuu xiqqeessaa. Gosoota cimaa danda’an facaasuu qaba.';
        } else if (isWarm && isSunny) {
          return 'Ho’iinsi kun biqiltoota guddachuuf mijaa’a. Jiidhina lafa sakatta’aa. Ganama ykn galgala obaasuu bishaan bisaanii hambisuu. Aramaa haquu fi xiixii madaalamaa fayyadamun oomisha dabala.';
        } else if (isRainy) {
          return 'Roobni bu’aa qaba garuu baay’ate miidhaa geessisuu danda’a. Bishaan akka hin tuullameef bocoo bishaan gadi lakkisu qopheessaa. Dhukkuba Fanguusii hambisuuf faangasayidii biifaa. Yeroo roobaa xiixii taphuun hin barsiifamu.';
        } else if (isCloudy) {
          return 'Jila duumessaa biqiltootaaf gaarii. Garuu jiidhinnikeessatti dhukkuba fanguusii eeggadhu. Baalota ilaali. Roobni yoo hin qabne xiqqoo bishaan obaasi.';
        }
      } else {
        // English fallback
        if (isHot) {
          return 'High temperatures stress crops. Increase irrigation (early morning or late evening is best). Shade sensitive plants. Apply mulch to retain soil moisture and reduce evaporation.';
        } else if (isCold) {
          return 'Low temperatures slow growth. Use mulch to protect young plants from frost. Reduce watering frequency. Choose cold-tolerant varieties for planting.';
        } else if (isWarm && isSunny) {
          return 'Warm weather is ideal for growth. Monitor soil moisture. Irrigate early morning or late evening to avoid water loss. Regular weeding and balanced fertilization boost yield.';
        } else if (isRainy) {
          return 'Rain is beneficial but excess can cause flooding. Prepare drainage channels. Watch for fungal diseases and apply preventative fungicides. Avoid fertilizing during heavy rain.';
        } else if (isCloudy) {
          return 'Cloudy conditions reduce stress. However, humidity may increase disease risk. Inspect leaves regularly. Light irrigation if rain does not arrive.';
        }
      }
    }

    // Generic fallback for chat (no weather context) – 3 practical tips
    if (language == 'am') {
      return 'ይቅርታ፣ በአሁኑ ጊዜ ሙሉ መልስ ማግኘት አልቻልኩም። አጠቃላይ ምክሮች፡\n1. መሬትዎን በየጊዜው ይመረምሩ።\n2. የተሻሻሉ ዘሮችን ይጠቀሙ።\n3. ውሃ ማጠጣት እና ማዳበሪያ በተመጣጣኝ መጠን ይጠቀሙ። እባክዎ ቆይተው እንደገና ይሞክሩ።';
    } else if (language == 'om') {
      return 'Dhiifama, yeroo ammaa deebii guutuu argachuu hin dandeenye. Gorsa waliigalaa:\n1. Lafa keessan yeroo yeroon qoraa.\n2. Sanyii fooyya’aa fayyadamaa.\n3. Bishaan obaasuufi xiixii madaalamaan fayyadamaa. Maaloo booda irra deebi’aa.';
    } else {
      return 'Sorry, I couldn’t get a full response right now. General farming tips:\n1. Regularly scout your fields.\n2. Use improved seeds.\n3. Practice balanced irrigation and fertilization. Please try again in a moment.';
    }
  }

  /// Legacy fallback method (kept for compatibility)
  String getFallbackAdvice(Weather current) {
    return _getDetailedFallbackAdvice('en', current);
  }

  /// Cache advice with a key based on location and language.
  Future<void> cacheAdvice(String locationKey, String language, String advice) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = '$_adviceCachePrefix${locationKey}_$language';
    await prefs.setString(cacheKey, advice);
    await prefs.setInt('${cacheKey}_timestamp', DateTime.now().millisecondsSinceEpoch);
  }

  /// Retrieve cached advice if still valid.
  Future<String?> getCachedAdvice(String locationKey, String language) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = '$_adviceCachePrefix${locationKey}_$language';
    final timestamp = prefs.getInt('${cacheKey}_timestamp');
    if (timestamp == null) return null;
    final age = DateTime.now().millisecondsSinceEpoch - timestamp;
    if (age > cacheValidity.inMilliseconds) return null;
    return prefs.getString(cacheKey);
  }
}