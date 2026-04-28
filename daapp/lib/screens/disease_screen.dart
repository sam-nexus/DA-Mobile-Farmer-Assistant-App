import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tflite_flutter/tflite_flutter.dart' as tfl;
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:farmer_assistant/theme/colors.dart';
import 'package:farmer_assistant/providers/language_provider.dart';
import 'package:farmer_assistant/screens/chatbot_screen.dart';
import 'package:farmer_assistant/providers/auth_provider.dart';
import 'package:farmer_assistant/providers/language_provider.dart';

class DiseaseDetectionScreen extends StatefulWidget {
  const DiseaseDetectionScreen({super.key});

  @override
  State<DiseaseDetectionScreen> createState() => _DiseaseDetectionScreenState();
}

class _DiseaseDetectionScreenState extends State<DiseaseDetectionScreen> {
  int _currentStep = 0;
  bool _isAnalyzing = false;
  Map<String, dynamic>? _detectionResult;
  XFile? _selectedImage;
  final ImagePicker _picker = ImagePicker();

  // TFLite Interpreter
  late tfl.Interpreter _interpreter;
  bool _modelLoaded = false;
  List<String> _labels = [];

  static const int _inputSize = 224;
  static const int _inputChannels = 3;

  // History cache key
  static const String _historyKey = 'disease_detection_history';
  static const int _maxHistory = 20;

  // Pending sync queue key
  static const String _pendingSyncKey = 'pending_sync_queue';

  // Confidence threshold
  static const double _confidenceThreshold = 85.0;

  // API base URL (same as used elsewhere)
  final String _baseUrl = 'https://daapp-admin.onrender.com';

  @override
  void initState() {
    super.initState();
    _loadModel();
    _retryPendingSyncs(); // retry any failed syncs from previous sessions
  }

  @override
  void dispose() {
    _interpreter.close();
    super.dispose();
  }

  // ----------------------------------------------------------------------
  // Sync logic (without connectivity_plus)
  // ----------------------------------------------------------------------
  Future<void> _addToPendingSync(Map<String, dynamic> detectionData) async {
    final prefs = await SharedPreferences.getInstance();
    final String? existingJson = prefs.getString(_pendingSyncKey);
    List<dynamic> pending = existingJson != null
        ? json.decode(existingJson)
        : [];
    pending.add(detectionData);
    await prefs.setString(_pendingSyncKey, json.encode(pending));
  }

  Future<void> _retryPendingSyncs() async {
    final prefs = await SharedPreferences.getInstance();
    final String? existingJson = prefs.getString(_pendingSyncKey);
    if (existingJson == null) return;
    final List<dynamic> pending = json.decode(existingJson);
    if (pending.isEmpty) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token == null) return;

    final List<dynamic> failed = [];
    for (var data in pending) {
      final success = await _sendDetectionToBackend(data, token);
      if (!success) failed.add(data);
    }
    if (failed.isEmpty) {
      await prefs.remove(_pendingSyncKey);
    } else {
      await prefs.setString(_pendingSyncKey, json.encode(failed));
    }
  }

  Future<bool> _sendDetectionToBackend(
    Map<String, dynamic> data,
    String token,
  ) async {
    try {
      final url = Uri.parse('$_baseUrl/api/diseases/sync');
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(data),
      );
      return response.statusCode == 201;
    } catch (e) {
      debugPrint('Sync error: $e');
      return false;
    }
  }

  // ----------------------------------------------------------------------
  // Location helper
  // ----------------------------------------------------------------------
  Future<Map<String, double>?> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission != LocationPermission.always &&
            permission != LocationPermission.whileInUse) {
          return null;
        }
      }
      if (permission == LocationPermission.deniedForever) return null;
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
      );
      return {'latitude': position.latitude, 'longitude': position.longitude};
    } catch (e) {
      debugPrint('Location error: $e');
      return null;
    }
  }

  // ----------------------------------------------------------------------
  // Model loading (unchanged)
  // ----------------------------------------------------------------------
  Future<void> _loadModel() async {
    try {
      _interpreter = await tfl.Interpreter.fromAsset(
        'assets/models/corn_detector.tflite',
      );
      try {
        final labelsRaw = await rootBundle.loadString(
          'assets/models/labels.txt',
        );
        if (labelsRaw.isNotEmpty) {
          _labels = labelsRaw.split('\n').where((l) => l.isNotEmpty).toList();
        } else {
          _labels = [
            'Blight',
            'Common_Rust',
            'Gray_Leaf_Spot',
            'Healthy',
            'Non_Corn',
          ];
        }
      } catch (e) {
        _labels = [
          'Blight',
          'Common_Rust',
          'Gray_Leaf_Spot',
          'Healthy',
          'Non_Corn',
        ];
      }
      setState(() => _modelLoaded = true);
      debugPrint('Model loaded successfully. Labels: $_labels');
    } catch (e) {
      debugPrint('Failed to load model: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Model load failed: $e')));
      }
    }
  }

  // ----------------------------------------------------------------------
  // Preprocessing & prediction (unchanged)
  // ----------------------------------------------------------------------
  Future<List<List<List<List<double>>>>> _preprocessImage(
    XFile imageFile,
  ) async {
    final bytes = await imageFile.readAsBytes();
    img.Image? original = img.decodeImage(bytes);
    if (original == null) throw Exception('Failed to decode image');
    final resized = img.copyResize(
      original,
      width: _inputSize,
      height: _inputSize,
    );
    final input = List.generate(
      1,
      (_) => List.generate(
        _inputSize,
        (_) => List.generate(
          _inputSize,
          (_) => List.generate(_inputChannels, (_) => 0.0),
        ),
      ),
    );
    for (int y = 0; y < _inputSize; y++) {
      for (int x = 0; x < _inputSize; x++) {
        final pixel = resized.getPixel(x, y);
        input[0][y][x][0] = pixel.r / 255.0;
        input[0][y][x][1] = pixel.g / 255.0;
        input[0][y][x][2] = pixel.b / 255.0;
      }
    }
    return input;
  }

  Future<Map<String, dynamic>> _predictDisease(XFile imageFile) async {
    if (!_modelLoaded) throw Exception('Model not loaded');
    final input = await _preprocessImage(imageFile);
    final output = List.generate(1, (_) => List.filled(_labels.length, 0.0));
    _interpreter.run(input, output);
    final predictions = output[0];
    int predictedIndex = 0;
    double maxConfidence = 0.0;
    for (int i = 0; i < predictions.length; i++) {
      if (predictions[i] > maxConfidence) {
        maxConfidence = predictions[i];
        predictedIndex = i;
      }
    }
    final confidence = maxConfidence * 100;
    final predictedClass = _labels[predictedIndex];
    return {
      'class': predictedClass,
      'confidence': confidence,
      'index': predictedIndex,
      'allScores': predictions,
    };
  }

  // ----------------------------------------------------------------------
  // Image picking (unchanged)
  // ----------------------------------------------------------------------
  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() => _selectedImage = image);
        await _startAnalysis();
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error picking image: $e')));
    }
  }

  Future<void> _takePhoto() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.camera);
      if (image != null) {
        setState(() => _selectedImage = image);
        await _startAnalysis();
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error taking photo: $e')));
    }
  }

  // ----------------------------------------------------------------------
  // Analysis & sync integration (modified to queue on failure)
  // ----------------------------------------------------------------------
  Future<void> _startAnalysis() async {
    if (_selectedImage == null) return;

    setState(() {
      _currentStep = 1;
      _isAnalyzing = true;
    });

    try {
      final prediction = await _predictDisease(_selectedImage!);
      debugPrint('=== Prediction ===');
      debugPrint('Class: ${prediction['class']}');
      debugPrint('Confidence: ${prediction['confidence'].toStringAsFixed(2)}%');

      double originalConfidence = prediction['confidence'];
      String originalClass = prediction['class'];
      bool isLowConfidence = originalConfidence < _confidenceThreshold;

      // Determine what to show and store
      String displayClass;
      double displayConfidence;
      bool isNonCornFlag;
      bool showFullInfo;

      if (isLowConfidence) {
        displayClass = 'Non_Corn';
        displayConfidence = _confidenceThreshold; // 85%
        isNonCornFlag = true;
        showFullInfo = false;
      } else {
        displayClass = originalClass;
        displayConfidence = originalConfidence;
        isNonCornFlag = displayClass.toLowerCase() == 'non_corn';
        showFullInfo = !isNonCornFlag;
      }

      setState(() {
        _isAnalyzing = false;
        _currentStep = 2;
        _detectionResult = {
          'name': displayClass,
          'confidence': displayConfidence,
          'isLowConfidence': isLowConfidence,
          'isNonCorn': isNonCornFlag,
          'showFullInfo': showFullInfo,
        };
      });

      // Save to local history (always)
      await _saveDetectionToHistory(
        displayClass,
        displayConfidence,
        _selectedImage!.path,
      );

      // --- Backend sync (try immediately, queue if fails) ---
      final syncDiseaseName = _normalizeDiseaseName(originalClass);
      final syncConfidence = originalConfidence;
      final location = await _getCurrentLocation();
      final syncData = {
        'diseaseName': syncDiseaseName,
        'confidence': syncConfidence,
      };
      if (location != null) {
        syncData['location'] = {
          'latitude': location['latitude'],
          'longitude': location['longitude'],
        };
      }

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token != null) {
        final success = await _sendDetectionToBackend(syncData, token);
        if (!success) {
          await _addToPendingSync(syncData);
        } else {
          // If this sent successfully, try to flush any pending queue
          await _retryPendingSyncs();
        }
      } else {
        await _addToPendingSync(syncData);
      }
    } catch (e) {
      debugPrint('Prediction error: $e');
      setState(() {
        _isAnalyzing = false;
        _currentStep = 0;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Prediction failed: $e')));
    }
  }

  String _normalizeDiseaseName(String raw) {
    switch (raw.toLowerCase()) {
      case 'blight':
        return 'blight';
      case 'common_rust':
        return 'common_rust';
      case 'gray_leaf_spot':
        return 'gray_leaf_spot';
      case 'healthy':
        return 'healthy';
      case 'non_corn':
        return 'non_corn';
      default:
        return raw.toLowerCase().replaceAll(' ', '_');
    }
  }

  // ----------------------------------------------------------------------
  // History storage (unchanged)
  // ----------------------------------------------------------------------
  Future<void> _saveDetectionToHistory(
    String diseaseName,
    double confidence,
    String imagePath,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? existingJson = prefs.getString(_historyKey);
      List<Map<String, dynamic>> history = [];
      if (existingJson != null) {
        final List<dynamic> decoded = json.decode(existingJson);
        history = decoded.cast<Map<String, dynamic>>();
      }
      history.insert(0, {
        'disease': diseaseName,
        'confidence': confidence,
        'imagePath': imagePath,
        'timestamp': DateTime.now().toIso8601String(),
      });
      if (history.length > _maxHistory)
        history = history.sublist(0, _maxHistory);
      await prefs.setString(_historyKey, json.encode(history));
    } catch (e) {
      debugPrint('Failed to save detection history: $e');
    }
  }

  Future<List<Map<String, dynamic>>> _loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? existingJson = prefs.getString(_historyKey);
      if (existingJson != null) {
        final List<dynamic> decoded = json.decode(existingJson);
        return decoded.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      debugPrint('Failed to load history: $e');
    }
    return [];
  }

  Future<void> _clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
    setState(() {});
  }

  // ----------------------------------------------------------------------
  // Reset & Chatbot (unchanged)
  // ----------------------------------------------------------------------
  void _resetDetection() {
    setState(() {
      _currentStep = 0;
      _detectionResult = null;
      _selectedImage = null;
      _isAnalyzing = false;
    });
  }

  void _askChatbotWithContext() {
    final result = _detectionResult!;
    final diseaseCode = result['name'];
    final bool isLowConfidence = result['isLowConfidence'];
    final bool isNonCorn = result['isNonCorn'];
    final languageProvider = Provider.of<LanguageProvider>(
      context,
      listen: false,
    );
    final lang = languageProvider.currentLanguage;
    String query;
    // If it's non-corn (or low confidence mapped to non-corn), do not open chatbot
    if (isNonCorn) {
      query = 'What are the best practices to keep corn healthy and prevent future diseases? ';
    }
    if (diseaseCode.toLowerCase() == 'healthy') {
      // For healthy corn, ask about prevention
      query =
          'My corn plant appears healthy. '
          'What are the best practices to keep it healthy and prevent future diseases? ';
    } else {
      // For specific diseases: ask for identification, treatment, and prevention
      final localizedName = _getLocalizedDiseaseName(diseaseCode, lang);
      query =
          'My corn plant has been diagnosed with $localizedName. '
          'Can you explain how to identify this disease, its treatment, '
          'and how to prevent it in the future? Focus on practical advice for farmers in Ethiopia.';
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatbotScreen(initialQuery: query),
      ),
    );
  }

  Language _getCurrentLanguage() {
    return Provider.of<LanguageProvider>(
      context,
      listen: false,
    ).currentLanguage;
  }

  // ----------------------------------------------------------------------
  // Multilingual disease name mapping (unchanged)
  // ----------------------------------------------------------------------
  String _getLocalizedDiseaseName(String diseaseCode, Language lang) {
    switch (diseaseCode.toLowerCase()) {
      case 'blight':
        if (lang == Language.amharic) return 'በቆሎ ቅጠል ሰልቀጥ';
        if (lang == Language.afanOromo) return 'Dhibee Baala Boqolloo (Blight)';
        return 'Northern Corn Leaf Blight';
      case 'common_rust':
        if (lang == Language.amharic) return 'የበቆሎ ቅጠል ዝገት';
        if (lang == Language.afanOromo)
          return 'Dhibee Waagii Boqolloo (Common Rust)';
        return 'Common Rust';
      case 'gray_leaf_spot':
        if (lang == Language.amharic) return 'ግራጫ የቅጠል ነጠብጣብ';
        if (lang == Language.afanOromo)
          return 'Dhibee Arrii Baala (Gray Leaf Spot)';
        return 'Gray Leaf Spot';
      case 'healthy':
        if (lang == Language.amharic) return 'ጤናማ';
        if (lang == Language.afanOromo) return 'Boqolloo Fayyaa';
        return 'Healthy';
      case 'non_corn':
        if (lang == Language.amharic) return 'በቆሎ ያልሆነ';
        if (lang == Language.afanOromo) return 'Boqolloo Hin Taane';
        return 'Non-Corn';
      default:
        return diseaseCode.replaceAll('_', ' ');
    }
  }

  // ----------------------------------------------------------------------
  // Special info for non-corn (unchanged)
  // ----------------------------------------------------------------------
  Map<String, dynamic> _getNonCornInfo() {
    final languageProvider = Provider.of<LanguageProvider>(
      context,
      listen: false,
    );
    final lang = languageProvider.currentLanguage;
    final isAmharic = lang == Language.amharic;
    final isOromo = lang == Language.afanOromo;

    String tr(Map<String, String> texts) {
      if (isAmharic) return texts['am']!;
      if (isOromo) return texts['om']!;
      return texts['en']!;
    }

    return {
      'description': tr({
        'en':
            'The image you uploaded does not appear to be a corn plant. For accurate disease detection, please capture a clear, close‑up photo of a corn leaf (preferably showing the entire leaf or a suspicious area).',
        'am':
            'የሰቀሉት ምስል የበቆሎ ተክል አይመስልም። ትክክለኛ በሽታን ለመለየት እባክዎ ግልጽ የበቆሎ ቅጠል ፎቶ ያንሱ (ሙሉ ቅጠል ወይም የተጠረጠረ ቦታ ቢመረጥ ጥሩ ነው)።',
        'om':
            'Suuraan Galchitan biqiltuu boqolloo miti. Qorannoo dhukkubaa sirrii ta’eef, maaloo fakkii ifaa, dhihoo baala boqolloo (baala guutuu ykn bakka shakkisiisaa ta’e agarsiisu) kaasi.',
      }),
      'severity': 'Not Applicable',
      'color': Colors.grey,
    };
  }

  // ----------------------------------------------------------------------
  // Detailed multilingual disease information (unchanged – full version)
  // ----------------------------------------------------------------------
  Map<String, dynamic> _getDetailedDiseaseInfo(String disease) {
    final languageProvider = Provider.of<LanguageProvider>(
      context,
      listen: false,
    );
    final lang = languageProvider.currentLanguage;
    final isAmharic = lang == Language.amharic;
    final isOromo = lang == Language.afanOromo;

    String tr(Map<String, String> texts) {
      if (isAmharic) return texts['am']!;
      if (isOromo) return texts['om']!;
      return texts['en']!;
    }

    // Northern Corn Leaf Blight
    if (disease.toLowerCase() == 'blight') {
      return {
        'description': tr({
          'en':
              'Northern Corn Leaf Blight is a fungal disease that creates long, narrow, tan-colored spots on corn leaves that look like cigars or envelopes. These spots usually start on the lower leaves and can grow up to 6 inches long. If the weather stays damp and cool, these spots will multiply and join together, making the leaves look like they have been scorched or "burnt" by fire. This prevents the plant from making the energy it needs to grow big, healthy ears of corn. In Ethiopia, this is common in the mid-to-high altitude areas where it is cooler and rainier.',
          'am':
              'የሰሜን በቆሎ ቅጠል በሽታ ረጅም፣ ጠባብ እና የሲጋራ ቅርጽ ያላቸው ከ6 ኢንች በላይ ሊረዝሙ የሚችሉ የዛላ ነጠብጣቦችን ይፈጥራል። በሽታው መጀመሪያ የሚታየው በታችኛው ቅጠሎች ላይ ሲሆን፣ የአየሩ ሁኔታ እርጥብ እና ቀዝቃዛ ከሆነ ምልክቶቹ በፍጥነት ተባዝተው ቅጠሉ በእሳት የተቃጠለ ያስመስሉታል። ይህም ተክሉ ለጥሩ ምርት የሚሆን ጉልበት እንዳያገኝ ያደርገዋል። በኢትዮጵያ ይህ በሽታ ቀዝቃዛና ዝናባማ በሆኑ መካከለኛ እስከ ከፍተኛ አካባቢዎች ይታያል።',
          'om':
              'Dhukkuba baalaa boqolloo kaabaatiif baalota irratti madaa dheeraa, baqaqaa, bifa daaraa-magariisa ykn daaraa ta’e uuma. Haala jiidhaa keessatti ariitiif babal’ata, yoo ilaalama baate oomisha baay’ee hir’isa. Addabasa yeroo dafuu to’annaa bu’aa qabeessaaf murteessaadha. Itiyoophiyaa keessatti kun naannoo giddu-galeessa fi ol ta’an keessatti mul’ata.',
        }),
        'prevention': tr({
          'en':
              '• Plant resistant corn varieties (e.g., BH-661, BH-540).\n• Rotate crops with non-host plants (soybean, wheat) for at least one year.\n• Remove and bury crop residues after harvest (deep plowing).\n• Remove and burn heavily infected plants early in the season.\n• Practice good field sanitation.',
          'am':
              '• በሽታን የሚቋቋሙ የተሻሻሉ ዝርያዎችን (እንደ BH-661 ወይም BH-540) ይጠቀሙ።\n• ፈንገሱን ለማግበጥ ቢያንስ ለአንድ ዓመት እንደ ባቄላ፣ አኩሪ አተር ያሉ ሰብሎችን ያሽከርክሩ።\n• ከመከር በኋላ የቀረውን የበቆሎ አገዳ (ኩሽካ) በጥልቀት በማረስ ይቅበሩ።\n• በሽታው በመጀመሪያ ደረጃ የታየባቸውን ተክሎች አንስተው ያቃጥሉ።\n• ማሳን ንጹህ ያድርጉት።',
          'om':
              '• Gosoota boqolloo sanyii filatamaa (fakkeenyaaf BH-661, BH-540) fayyadami.\n• Waggaa tokkoof biqiltoota ala (soybean, qamadi) wajjin dabbaree furaa fayyadami.\n• Hafee boqolloo hafe gadi fageessanii awwaali.\n• Mukeen jalqaba irratti dhukkubni mul’ate kaasanii gubi.\n• Qulqullina maasii eegi.',
        }),
        'treatment': tr({
          'en':
              '1. Apply fungicides containing azoxystrobin, pyraclostrobin, or propiconazole (e.g., Amistar Top, Nativo).\n2. For a 15-liter sprayer, use 20-25 ml of Amistar Top or 10-15 g of Nativo.\n3. Spray at tasseling stage (when the top flowers appear).\n4. Use a fine mist nozzle and target the ear leaf and those above it.\n5. Spray early morning or late afternoon.',
          'am':
              '1. አዞክስስትሮቢን፣ ፒራክሎስትሮቢን ወይም ፕሮፒኮናዞል የያዙ ፈንገስ ኬሚካሎችን (እንደ Amistar Top፣ Nativo) ይጠቀሙ።\n2. ለ15 ሊትር ውሃ 20-25 ሚ.ሊ Amistar Top ወይም 10-15 ግራም Nativo ይጨምሩ።\n3. በቆሎው ጨንገር (አበባ) በሚያወጣበት ወቅት ይርጩ።\n4. ኬሚካሉ እሸቱ ቅጠልና በላዩ ላይ መድረሱን ያረጋግጡ።\n5. ጠዋት ሲነጋ ወይም ከሰዓት በኋላ ይርጩ።',
          'om':
              '1. Faangasayidii azoxystrobin, pyraclostrobin, ykn propiconazole qabu (fakkeenyaaf Amistar Top, Nativo) fayyadami.\n2. Makiinaa liitira 15f miilii liitira 20-25 Amistar Top ykn giraama 10-15 Nativo makuu.\n3. Yeroo boqolloon baallii baasuutti biifuu.\n4. Baala gurshooyyuu fi baala gubbaa jiran irratti xiyyeeffadhaa.\n5. Ganama obaadhaan ykn waaree booda biifuu.',
        }),
        'severity': 'High Risk',
        'color': Colors.red,
      };
    }
    // Gray Leaf Spot
    if (disease.toLowerCase() == 'gray_leaf_spot') {
      return {
        'description': tr({
          'en':
              'Gray Leaf Spot is a very common disease that starts as small tan spots with a yellow circle around them. As they grow, they turn into distinct long, straight-edged rectangles that look like gray or tan blocks. These spots are "trapped" between the veins of the leaf, which gives them their straight, boxy shape. It thrives in warm, very humid weather and can quickly cover the whole plant, causing it to die early. In Ethiopia, this disease is a major threat in the warm, moist western regions like Jimma, Illubabor, and Wollega.',
          'am':
              'ግራጫ የቅጠል ነጠብጣብ በጣም የተለመደ በሽታ ሲሆን ምልክቱ በቅጠሉ ደም ስሮች መካከል የታጠረ ረጅም አራት ማዕዘን ቅርጽ ያለው ግራጫ ወይም ጠቆር ያለ ነጠብጣብ ነው። በሽታው በሞቃታማና እርጥበት ባለው አየር ይባባሳል። በኢትዮጵያ በተለይ በጅማ፣ ኢሉባቦር እና ወለጋ አካባቢዎች ከፍተኛ ምርት ይቀንሳል።',
          'om':
              'Dhibee arrii baala kun mallattoo arrii boca rog-arfee dheeraa baala irratti uumudha. Naannoo ho\'aa fi jiidha qabu, keessattuu Jimma, Illuu Abbaa Booraa fi Wallagga keessatti baay\'ee mul\'ata.',
        }),
        'prevention': tr({
          'en':
              '• Plant with adequate spacing (75 cm between rows, 25 cm between plants).\n• Plant early at the start of the rainy season.\n• Remove old corn debris before planting.\n• Use balanced NPS and Urea fertilizer; avoid over-fertilizing with nitrogen.\n• Keep fields free of weeds and practice crop rotation with non-cereal crops like soybean or noug.',
          'am':
              '• ተክሎችን አራርቆ መዝራት (በመስመር መካከል 75 ሳ.ሜ፣ በተክል መካከል 25 ሳ.ሜ)።\n• የዝናብ ወራት እንደጀመረ ቀድሞ መዝራት።\n• ከመዝራትዎ በፊት የቀደመውን ዓመት ትርፍራፊ ማስወገድ።\n• ተገቢውን የNPS እና ዩሪያ መጠን መጠቀም፤ ከመጠን በላይ ዩሪያ መጠቀም ቅጠሉ ለበሽታ ተጋላጭ ያደርገዋል።\n• ማሳን ከአረም ነጻ ማድረግ እና ከስንዴ ያልሆኑ ሰብሎች (እንደ ኑግ ወይም አኩሪ አተር) ጋር ማሽከርከር።',
          'om':
              '• Fageenya sirrii tursiisuu (sarara gidduu 75cm, mukeen gidduu 25cm).\n• Roobni eegaleen dafee facaasuu.\n• Hafee boqolloo waggaa darbee qulqulleessuu.\n• Xiixii madaalamaa (NPS fi Yuuriyaa) fayyadamuu; baay\'isuu irraa fagaachuu.\n• Maasii margaa irraa qulqulleessuu, fi dabbaree furaa Nuugii ykn ataraa fayyadamuu.',
        }),
        'treatment': tr({
          'en':
              '1. Use systemic fungicides such as Opera, Abacus, or Bellis.\n2. For a 15-liter sprayer, mix 40-50 ml of Opera or Abacus.\n3. Spray between tasseling (VT) and silking (R1).\n4. Aim the nozzle at the middle and upper leaves where the corn ear is forming.\n5. Wear protective clothing (long sleeves, mask, gloves) and wash thoroughly after spraying.',
          'am':
              '1. እንደ Opera፣ Abacus፣ ወይም Bellis ያሉ ስርዓታዊ ፈንገስ ኬሚካሎችን ይጠቀሙ።\n2. ለ15 ሊትር ውሃ 40-50 ሚ.ሊ Opera ወይም Abacus ይቅሉ።\n3. በቆሎው ጨንገር ከማውጣት እስከ ሐር እስከማውጣት ድረስ ይርጩ።\n4. እሸቱ በሚፈጠርበት መካከለኛና የላይኛው ቅጠል ላይ ትኩረት አድርገው ይርጩ።\n5. መከላከያ ልብስ (ረጅም እጅ ያለው፣ ማስክ፣ ጓንት) ይጠቀሙ እና ከረጩ በኋላ በሳሙና ይታጠቡ።',
          'om':
              '1. Faangasayidii sirnaa kan akka Opera, Abacus, ykn Bellis fayyadami.\n2. Makiinaa liitira 15f miilii liitira 40-50 Opera ykn Abacus makuu.\n3. Yeroo boqolloon baallii baasee fi biifni (silk) mul\'atu gidduutti biifuu.\n4. Baala giddu galeessa fi gubbaa irratti xiyyeeffadhaa.\n5. Uffata ittisa (harka dheeraa, maaskii, harka-fuunaa) fayyadamuu, erga biiftanii booda saamuunaan dhiqachuu.',
        }),
        'severity': 'Moderate to High Risk',
        'color': Colors.orange,
      };
    }
    // Common Rust
    if (disease.toLowerCase() == 'common_rust') {
      return {
        'description': tr({
          'en':
              'Common Rust is a disease that looks exactly like rust on a piece of metal. It shows up as small, raised, reddish-brown bumps (pustules) on both the top and the bottom of the corn leaves. If you rub these bumps, an orange-brown powder will come off on your fingers — these are the spores of the fungus. It is usually carried to your field by the wind during the rainy season.',
          'am':
              'የበቆሎ ቅጠል ዝገት በቅጠሉ ላይ እንደ ብረት ዝገት ያሉ ቀይ-ቡናማ ጥቆች ወይም አረፋ መሰል ምልክቶች ይታያሉ። በእጅ ሲነኩት እንደ ቡናማ ዱቄት (ስፖር) ይለቃል። በንፋስ አማካኝነት ከቦታ ቦታ ይሰራጫል።',
          'om':
              'Waagiin boqolloo mallattoo diimaa baala gubbaa fi jala irratti uumama. Yoo harkaan tuqan akka daakuu harkaratti ta\'a. Bubbeedhaan babal\'ata.',
        }),
        'prevention': tr({
          'en':
              '• Plant improved hybrids like BH-661 (local landraces have low resistance).\n• Plant early at the beginning of the rains so corn matures before rust spores arrive.\n• Keep fields clean of weeds that may host spores.\n• Monitor fields more often when weather is cool and cloudy.\n• Choose varieties with natural resistance.',
          'am':
              '• እንደ BH-661 ያሉ የተሻሻሉ ዝርያዎችን ይጠቀሙ (የአካባቢ ዝርያዎች ተከላካይነታቸው ዝቅተኛ ነው)።\n• ዝናብ ሲጀምር ቀድመው ይዝሩ።\n• ማሳን ከሳርና አረም ያጽዱ።\n• አየሩ ደመናማና ቀዝቃዛ ሲሆን ማሳዎን በቅርበት ይከታተሉ።\n• ተፈጥሯዊ ተከላካይነት ያላቸውን ዝርያዎች ይምረጡ።',
          'om':
              '• Sanyii fooyya\'aa kan akka BH-661 fayyadami (sanyii naannoo dandachuu hin qaban).\n• Roobni eegaleen dafii facaasuu.\n• Maasii margaa irraa qulqulleessuu.\n• Yeroo qilleensi duumessaa fi qabbanaawaa ta’u maasii sakatta\'aa.\n• Sanyii dandamatu filadhu.',
        }),
        'treatment': tr({
          'en':
              '1. For prevention, use the yellow powder Dithane M-45 (40-50 g per 15 liters). For active infection, use Tilt or Bayfidan (15-20 ml per 15 liters).\n2. Spray as soon as you see the first orange bumps.\n3. Cover both top and bottom leaf surfaces.\n4. If heavy rain occurs, spray again after 10-14 days.',
          'am':
              '1. ለመከላከል ቢጫውን ዱቄት Dithane M-45 (40-50 ግራም ለ15 ሊትር) ይጠቀሙ፤ በሽታው ከታየ Tilt ወይም Bayfidan (15-20 ሚ.ሊ ለ15 ሊትር) ይጠቀሙ።\n2. የመጀመሪያው ቀይ እብጠት እንደታየ ይርጩ።\n3. ኬሚካሉ በቅጠሉ ሁለቱም ወለሎች ላይ እንዲደርስ ያድርጉ።\n4. ከባድ ዝናብ ከሆነ ከ10-14 ቀናት በኋላ ደግመው ይርጩ።',
          'om':
              '1. Ittisaaf daakuu keelloo Dithane M-45 (giraama 40-50 liitira 15f) fayyadami. Yoo dhukkubni dhufe Tilt ykn Bayfidan (miilii liitira 15-20) fayyadami.\n2. Akkuma mallattoon diimaan mul\'ateen biifuu.\n3. Baala gubbaa fi jala irratti makiinaan akka ga\'u godhaa biifaa.\n4. Roobni baay\'ee yoo ta\'e, guyyaa 10-14 booda irra deebi\'uu.',
        }),
        'severity': 'Moderate Risk',
        'color': Colors.orange,
      };
    }

    // Healthy
    if (disease.toLowerCase() == 'healthy') {
      return {
        'description': tr({
          'en':
              'Your corn plant appears healthy! No visible signs of disease were detected. Continue good agricultural practices to maintain plant health and prevent future infections.',
          'am':
              'የእርስዎ በቆሎ ተክል ጤናማ ይመስላል! ምንም የሚታዩ የበሽታ ምልክቶች አልተገኙም። የእፅዋትን ጤንነት ለመጠበቅ እና ወደፊት የሚከሰቱ በሽታዎችን ለመከላከል ጥሩ የግብርና ልምዶችን ይቀጥሉ።',
          'om':
              'Biqiltuun boqolloo keessan fayyaa qaba! Mallattoon dhukkubaa mul’atu hin argamne. Fayyaa biqilchaa tursiisuuf dhukkuboota fuulduraa ittisuf hojiwwan qonnaa gaarii itti fufaa.',
        }),
        'prevention': tr({
          'en':
              '• Continue regular scouting for early detection.\n• Maintain proper plant spacing.\n• Use balanced fertilizers.\n• Practice crop rotation.\n• Keep field clean of weeds.\n• Ensure good drainage during rainy seasons.',
          'am':
              '• ቀደም ብሎ ለመለየት መደበኛ ምርመራ ይቀጥሉ።\n• ተገቢ የእፅዋት ክፍተት ይጠብቁ።\n• ሚዛናዊ ማዳበሪያዎችን ይጠቀሙ።\n• አዝርትን ያሽከርክሩ።\n• እርሻን ከአረም ነጻ ያድርጉ።\n• በዝናብ ወቅት ጥሩ የውሃ ፍሳሽ ያረጋግጡ።',
          'om':
              '• Addabasa yeroo dafuuf qorannoo yeroo yeroo itti fufaa.\n• Fageenya biqilchaa sirrii tursiisi.\n• Xiixii madaalamaa fayyadami.\n• Qonna jijjiiri.\n• Lafti aramaa irraa qulqulluu taasisu.\n• Yeroo roobaa keessatti bishaan baafannaa gaarii taasisu.',
        }),
        'treatment': tr({
          'en':
              'No treatment needed. Maintain regular monitoring, proper irrigation, balanced fertilization, and weed control.',
          'am':
              'ምንም ህክምና አያስፈልግም። መደበኛ ክትትል፣ ተገቢ መስኖ፣ ሚዛናዊ ማዳበሪያ እና አረም ቁጥጥር ያድርጉ።',
          'om':
              'Qorichi hin barbaachisu. Ilaalcha yeroo yeroo, obaasaa sirrii, xiixii madaalamaa, fi to’annaa aramaa itti fufaa.',
        }),
        'severity': 'No Risk',
        'color': Colors.green,
      };
    }

    // Fallback for any other
    return {
      'description': tr({
        'en':
            'Unknown disease. Please consult a local agricultural expert for proper diagnosis and treatment recommendations.',
        'am':
            'ያልታወቀ በሽታ። እባክዎ ትክክለኛ ምርመራ እና ህክምና ምክሮችን ለማግኘት የአካባቢዎ ግብርና ባለሙያ ያማክሩ።',
        'om':
            'Dhukkubi hin beekamne. Maaloo qorannoo sirrii fi gorsa qorichaa argachuuf ogessa qonna naannoo keessanii mariistaa.',
      }),
      'prevention': tr({
        'en':
            'Practice good field sanitation, crop rotation, and use certified disease-free seeds. Monitor fields regularly.',
        'am': 'ጥሩ የእርሻ ንጽህና፣ አዝርት መተካት እና ከበሽታ ነጻ የሆኑ ዘሮችን ይጠቀሙ።',
        'om':
            'Qulqullina lafaa, qonna jijjiiruu, fi sanyii dhukkubaa hin qabne fayyadami.',
      }),
      'treatment': tr({
        'en':
            'No specific recommendation available. Consider showing the sample to an expert or using a laboratory test.',
        'am': 'ምንም የተወሰነ ምክር የለም። ናሙናውን ለባለሙያ ማሳየት ወይም የላብራቶሪ ምርመራ መጠቀም ያስቡበት።',
        'om':
            'Gorsa addaa hin jiru. Fakkeenya ogessaatti agarsiisuu ykn qorannoo labooratorii fayyadamuu yaadi.',
      }),
      'severity': 'Unknown',
      'color': Colors.blueGrey,
    };
  }

  // ===================== UI BUILD METHODS (unchanged) =====================
  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final userLanguage = languageProvider.currentLanguage;
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    double getFontSize(double base) => base * (screenWidth < 400 ? 0.85 : 1.0);
    double getSpacing(double base) => base * (screenHeight < 700 ? 0.8 : 1.0);
    final titleFontSize = getFontSize(18);
    final bodyFontSize = getFontSize(14);
    final mediumSpacing = getSpacing(16);
    final largeSpacing = getSpacing(24);

    return Scaffold(
      backgroundColor: isDarkMode ? Colors.grey.shade900 : Colors.grey.shade50,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top card
              Container(
                margin: EdgeInsets.all(screenWidth * 0.04),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  color: AppColors.primaryGreen,
                ),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: screenWidth * 0.05,
                    vertical: screenHeight * 0.03,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getLocalizedString(
                          'disease_detection',
                          languageProvider,
                        ),
                        style: TextStyle(
                          fontSize: titleFontSize + 6,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _getLocalizedString(
                          'ai_powered_diagnosis',
                          languageProvider,
                        ),
                        style: TextStyle(
                          fontSize: bodyFontSize,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Step indicator with labels below
              if (_currentStep == 0 || _currentStep == 1)
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: mediumSpacing,
                    vertical: mediumSpacing,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            _stepCircle(1, _currentStep >= 0, languageProvider),
                            const SizedBox(height: 4),
                            Text(
                              languageProvider.getLocalizedString(
                                'step_take_picture',
                              ),
                              style: TextStyle(
                                fontSize: 11,
                                color: isDarkMode
                                    ? Colors.white70
                                    : Colors.grey.shade600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 2,
                          color: _currentStep >= 1
                              ? AppColors.primaryGreen
                              : Colors.grey.shade300,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            _stepCircle(2, _currentStep >= 1, languageProvider),
                            const SizedBox(height: 4),
                            Text(
                              languageProvider.getLocalizedString(
                                'step_analyze',
                              ),
                              style: TextStyle(
                                fontSize: 11,
                                color: isDarkMode
                                    ? Colors.white70
                                    : Colors.grey.shade600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 2,
                          color: _currentStep >= 2
                              ? AppColors.primaryGreen
                              : Colors.grey.shade300,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            _stepCircle(3, _currentStep >= 2, languageProvider),
                            const SizedBox(height: 4),
                            Text(
                              languageProvider.getLocalizedString(
                                'step_result',
                              ),
                              style: TextStyle(
                                fontSize: 11,
                                color: isDarkMode
                                    ? Colors.white70
                                    : Colors.grey.shade600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              // Content
              if (_currentStep == 0)
                _buildCaptureStep(
                  context,
                  isDarkMode,
                  screenWidth,
                  screenHeight,
                  languageProvider,
                ),
              if (_currentStep == 1)
                _buildAnalyzingStep(
                  context,
                  screenWidth,
                  screenHeight,
                  languageProvider,
                ),
              if (_currentStep == 2 && _detectionResult != null)
                _buildResultStep(
                  context,
                  isDarkMode,
                  screenWidth,
                  screenHeight,
                  languageProvider,
                  userLanguage,
                ),
              // Recent Detection History section
              if (_currentStep == 0 || _currentStep == 1 || _currentStep == 2)
                _buildRecentHistory(
                  context,
                  isDarkMode,
                  screenWidth,
                  languageProvider,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepCircle(int step, bool active, LanguageProvider lp) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? AppColors.primaryGreen : Colors.grey.shade300,
        border: active ? null : Border.all(color: Colors.grey.shade400),
      ),
      child: Center(
        child: Text(
          step.toString(),
          style: TextStyle(
            color: active ? Colors.white : Colors.grey.shade600,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildCaptureStep(
    BuildContext context,
    bool isDarkMode,
    double width,
    double height,
    LanguageProvider lp,
  ) {
    return Padding(
      padding: EdgeInsets.all(16.0),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDarkMode ? Colors.grey.shade800 : Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Column(
              children: [
                Icon(
                  Icons.photo_camera_outlined,
                  size: 48,
                  color: AppColors.primaryGreen,
                ),
                const SizedBox(height: 16),
                Text(
                  _getLocalizedString('how_to_capture', lp),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildBulletPoint(
                      _getLocalizedString('tip_1', lp),
                      isDarkMode,
                      lp,
                    ),
                    _buildBulletPoint(
                      _getLocalizedString('tip_2', lp),
                      isDarkMode,
                      lp,
                    ),
                    _buildBulletPoint(
                      _getLocalizedString('tip_3', lp),
                      isDarkMode,
                      lp,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          GestureDetector(
            onTap: _takePhoto,
            child: Container(
              height: height * 0.25,
              decoration: BoxDecoration(
                color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: _selectedImage == null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo,
                            size: 40,
                            color: Colors.grey.shade500,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _getLocalizedString('tap_to_capture', lp),
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.file(
                        File(_selectedImage!.path),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 30),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickImageFromGallery,
                  icon: Icon(Icons.photo_library),
                  label: Text(_getLocalizedString('gallery', lp)),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _takePhoto,
                  icon: Icon(Icons.camera_alt),
                  label: Text(_getLocalizedString('camera', lp)),
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBulletPoint(String text, bool isDarkMode, LanguageProvider lp) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '• ',
            style: TextStyle(fontSize: 14, color: AppColors.primaryGreen),
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                color: isDarkMode ? Colors.white70 : Colors.grey.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyzingStep(
    BuildContext context,
    double width,
    double height,
    LanguageProvider lp,
  ) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 60,
            height: 60,
            child: CircularProgressIndicator(
              strokeWidth: 5,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryGreen),
            ),
          ),
          const SizedBox(height: 30),
          Text(
            _getLocalizedString('analyzing_image', lp),
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 10),
          Text(
            _getLocalizedString('examining_leaf', lp),
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildResultStep(
    BuildContext context,
    bool isDarkMode,
    double width,
    double height,
    LanguageProvider lp,
    Language userLang,
  ) {
    final result = _detectionResult!;
    final diseaseCode = result['name'];
    final confidence = result['confidence'];
    final bool isLowConfidence = result['isLowConfidence'];
    final bool isNonCorn = result['isNonCorn'];
    final bool showFullInfo = result['showFullInfo'] ?? false;
    final imageFile = _selectedImage;

    Map<String, dynamic> info;
    if (isLowConfidence || isNonCorn) {
      info = _getNonCornInfo();
    } else {
      info = _getDetailedDiseaseInfo(diseaseCode);
    }

    final severityColor = info.containsKey('color')
        ? info['color'] as Color
        : Colors.grey;
    final localizedDiseaseName = _getLocalizedDiseaseName(
      diseaseCode,
      userLang,
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              color: isDarkMode ? Colors.grey.shade800 : Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8),
              ],
            ),
            padding: EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: imageFile != null
                      ? Image.file(
                          File(imageFile.path),
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          width: 80,
                          height: 80,
                          color: Colors.grey.shade200,
                        ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        localizedDiseaseName,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (!isLowConfidence && !isNonCorn)
                        Chip(
                          label: Text(
                            '${confidence.toStringAsFixed(1)}% ${lp.getLocalizedString('confidence')}',
                            style: TextStyle(color: Colors.white, fontSize: 12),
                          ),
                          backgroundColor: severityColor,
                          padding: EdgeInsets.zero,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _infoCard(
            Icons.description_outlined,
            _getLocalizedString('description', lp),
            info['description'],
            isDarkMode,
          ),
          // Only show prevention and treatment if full info is allowed
          if (showFullInfo &&
              !isLowConfidence &&
              !isNonCorn &&
              info.containsKey('prevention') &&
              info.containsKey('treatment')) ...[
            const SizedBox(height: 16),
            _infoCard(
              Icons.health_and_safety_outlined,
              _getLocalizedString('prevention_tips', lp),
              info['prevention'],
              isDarkMode,
            ),
            const SizedBox(height: 16),
            _infoCard(
              Icons.medical_services_outlined,
              _getLocalizedString('recommended_treatment', lp),
              info['treatment'],
              isDarkMode,
            ),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _resetDetection,
                  icon: Icon(Icons.camera_alt),
                  label: Text(_getLocalizedString('another_detection', lp)),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _askChatbotWithContext,
                  icon: Icon(Icons.chat_bubble_outline),
                  label: Text(_getLocalizedString('ask_chatbot', lp)),
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoCard(
    IconData icon,
    String title,
    String content,
    bool isDarkMode,
  ) {
    final List<String> paragraphs = content.split('\n');
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey.shade800 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDarkMode ? Colors.grey.shade700 : Colors.grey.shade200,
        ),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 22, color: AppColors.primaryGreen),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...paragraphs.map(
            (para) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                para.trim(),
                style: TextStyle(
                  height: 1.5,
                  color: isDarkMode ? Colors.white70 : Colors.grey.shade800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentHistory(
    BuildContext context,
    bool isDarkMode,
    double width,
    LanguageProvider lp,
  ) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _loadHistory(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }
        final history = snapshot.data!;
        return Container(
          margin: EdgeInsets.all(width * 0.04),
          decoration: BoxDecoration(
            color: isDarkMode ? Colors.grey.shade900 : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
              width: 1.5,
            ),
          ),
          child: Padding(
            padding: EdgeInsets.all(width * 0.04),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _getLocalizedString('recent_detections', lp),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDarkMode ? Colors.white : Colors.black,
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await _clearHistory();
                        setState(() {});
                      },
                      child: Text(
                        _getLocalizedString('clear_all', lp),
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: history.length > 10 ? 10 : history.length,
                  separatorBuilder: (_, __) => const Divider(height: 2),
                  itemBuilder: (context, index) {
                    final item = history[index];
                    final confidence = item['confidence'];
                    final diseaseCode = item['disease'];
                    final timestamp = DateTime.tryParse(
                      item['timestamp'] ?? '',
                    );
                    final dateStr = timestamp != null
                        ? '${timestamp.day}/${timestamp.month}/${timestamp.year} ${timestamp.hour}:${timestamp.minute}'
                        : 'Unknown date';
                    final localizedDisease = _getLocalizedDiseaseName(
                      diseaseCode,
                      _getCurrentLanguage(),
                    );
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.primaryGreen.withOpacity(
                          0.1,
                        ),
                        child: Icon(
                          Icons.camera,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      title: Text(
                        localizedDisease,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isDarkMode ? Colors.white : Colors.black,
                        ),
                      ),
                      subtitle: Text(
                        '${confidence.toStringAsFixed(1)}% • $dateStr',
                      ),
                      trailing: confidence >= _confidenceThreshold
                          ? Icon(Icons.check_circle, color: Colors.green)
                          : Icon(Icons.warning, color: Colors.orange),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _getLocalizedString(String key, LanguageProvider lp) =>
      lp.getLocalizedString(key);
}
