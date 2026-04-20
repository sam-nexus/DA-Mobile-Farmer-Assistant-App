import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tflite_flutter/tflite_flutter.dart' as tfl;
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:farmer_assistant/utils/mock_data.dart';
import 'package:farmer_assistant/theme/colors.dart';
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

  @override
  void initState() {
    super.initState();
    _loadModel();
  }

  @override
  void dispose() {
    _interpreter.close();
    super.dispose();
  }

  Future<void> _loadModel() async {
    try {
      final modelBytes = await rootBundle.load('assets/models/corn_detector.tflite');
      final tempDir = await getTemporaryDirectory();
      final modelFile = File('${tempDir.path}/corn_detector.tflite');
      await modelFile.writeAsBytes(modelBytes.buffer.asUint8List());

      _interpreter = tfl.Interpreter.fromFile(modelFile);

      try {
        final labelsRaw = await rootBundle.loadString('assets/models/labels.txt');
        if (labelsRaw.isNotEmpty) {
          _labels = labelsRaw.split('\n').where((l) => l.isNotEmpty).toList();
        } else {
          _labels = ['Blight', 'Common_Rust', 'Gray_Leaf_Spot', 'Healthy', 'Non_Corn'];
        }
      } catch (e) {
        _labels = ['Blight', 'Common_Rust', 'Gray_Leaf_Spot', 'Healthy', 'Non_Corn'];
      }

      setState(() => _modelLoaded = true);
      debugPrint('Model loaded successfully. Labels: $_labels');
    } catch (e) {
      debugPrint('Failed to load model: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Model load failed: $e')),
        );
      }
    }
  }

  Future<List<List<List<List<double>>>>> _preprocessImage(XFile imageFile) async {
    final bytes = await imageFile.readAsBytes();
    img.Image? original = img.decodeImage(bytes);
    if (original == null) throw Exception('Failed to decode image');

    final resized = img.copyResize(original, width: _inputSize, height: _inputSize);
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

  // --- Image picking methods ---
  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() => _selectedImage = image);
        await _startAnalysis();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking image: $e')),
      );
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error taking photo: $e')),
      );
    }
  }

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

      setState(() {
        _isAnalyzing = false;
        _currentStep = 2;
        _detectionResult = {
          'name': prediction['class'],
          'confidence': prediction['confidence'],
          'info': _getDiseaseInfo(prediction['class']),
        };
      });
    } catch (e) {
      debugPrint('Prediction error: $e');
      setState(() {
        _isAnalyzing = false;
        _currentStep = 0;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Prediction failed: $e')),
      );
    }
  }

  void _resetDetection() {
    setState(() {
      _currentStep = 0;
      _detectionResult = null;
      _selectedImage = null;
      _isAnalyzing = false;
    });
  }

  void _askChatbot() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Chatbot feature coming soon!'),
        backgroundColor: AppColors.primaryGreen,
      ),
    );
  }

  // Multilingual disease info (unchanged, returns detailed strings with line breaks)
  Map<String, dynamic> _getDiseaseInfo(String disease) {
    final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
    final lang = languageProvider.currentLanguage;
    final isAmharic = lang == Language.amharic;
    final isOromo = lang == Language.afanOromo;

    String tr(Map<String, String> texts) {
      if (isAmharic) return texts['am']!;
      if (isOromo) return texts['om']!;
      return texts['en']!;
    }

    if (disease.toLowerCase() == 'blight') {
      return {
        'description': tr({
          'en': 'Northern corn leaf blight causes long, elliptical, grayish-green or tan lesions on leaves. It spreads rapidly in humid conditions and can significantly reduce yield if left untreated. Early detection is crucial for effective management.',
          'am': 'የሰሜን በቆሎ ቅጠል በሽታ ረጅም፣ ሞላላ፣ ግራጫ-አረንጓዴ ወይም ቡናማ ቀለም ያላቸው ቁስሎች በቅጠሎች ላይ ያስከትላል። እርጥብ በሆነ አካባቢ በፍጥነት ይሰራጫል እና ህክምና ካልተደረገለት ምርትን በእጅጉ ይቀንሳል። ቀደም ብሎ መለየት ውጤታማ አያያዝ ለማድረግ ወሳኝ ነው።',
          'om': 'Dhukkuba baalaa boqolloo kaabaatiif baalota irratti madaa dheeraa, baqaqaa, bifa daaraa-magariisa ykn daaraa ta’e uuma. Haala jiidhaa keessatti ariitiif babal’ata, yoo ilaalama baate oomisha baay’ee hir’isa. Addabasa yeroo dafuu to’annaa bu’aa qabeessaaf murteessaadha.',
        }),
        'treatment': tr({
          'en': '1. Apply fungicides containing azoxystrobin, pyraclostrobin, or propiconazole.\n2. Remove and destroy infected plant debris.\n3. Use resistant hybrid varieties.\n4. Practice crop rotation (avoid corn for 2 years).\n5. Ensure good air circulation by proper spacing.\n6. Apply preventive sprays when conditions favor disease development.',
          'am': '1. አዞክስስትሮቢን፣ ፒራክሎስትሮቢን ወይም ፕሮፒኮናዞል የያዙ ፈንገስ ኬሚካሎችን ይጠቀሙ።\n2. የተበከሉ ተክል ቅሪቶችን አስወግደው ያጥፉ።\n3. ተከላካይ ድብልቅ ዝርያዎችን ይጠቀሙ።\n4. አዝርትን ያሽከርክሩ (ለ2 ዓመት በቆሎ አይትክሉ)።\n5. ተገቢ ርቀት በመጠበቅ ጥሩ የአየር ዝውውር ያረጋግጡ።\n6. በሽታውን በሚደግፉ ሁኔታዎች መከላከያ መርጫዎችን ይጠቀሙ።',
          'om': '1. Faangasayidii azoxystrobin, pyraclostrobin, ykn propiconazole qabu fayyadami.\n2. Caccabaa qonna dhukkubaan jiran kaasiifi barbadeessi.\n3. Gosoota hibridii of irratti of qabu fayyadami.\n4. Qonna jijjiiri (boqolloo waggaa 2 hin dhiigin).\n5. Fageenya sirrii tursiisuun naannoo qilleensaa gaarii taasisu.\n6. Yeroo haalli dhukkubaaf mijaawu faangasayidii ittisa fayyadami.',
        }),
        'prevention': tr({
          'en': '• Plant resistant corn varieties.\n• Rotate crops with non-host plants (soybean, wheat).\n• Remove crop residues after harvest.\n• Avoid overhead irrigation in humid conditions.\n• Apply preventive fungicides during early disease stages.\n• Monitor fields regularly, especially during wet weather.',
          'am': '• ተከላካይ የበቆሎ ዝርያዎችን ይትከሉ።\n• ከማያስተናግዱ እፅዋት (አኩሪ አተር፣ ስንዴ) ጋር አዝርትን ያሽከርክሩ።\n• ከመከር በኋላ የሰብል ቅሪቶችን ያስወግዱ።\n• እርጥብ በሆነ አካባቢ ከላይ ውሃ ማጠጣትን ያስወግዱ።\n• በመጀመሪያ የበሽታ ደረጃዎች መከላከያ ፈንገስ ኬሚካሎችን ይጠቀሙ።\n• በተለይም እርጥብ በሆነ የአየር ሁኔታ እርሻዎችን በየጊዜው ይቆጣጠሩ።',
          'om': '• Gosoota boqolloo of irratti of qabu dhiigaa.\n• Qonna waliin biqiltoota ala (soybean, qamadi) jijjiiri.\n• Booda oomishaa caccabaa qonnaa kaasi.\n• Haala jiidhaa keessatti obaasaa irraa fagaadhu.\n• Faangasayidii ittisa yeroo jalqaba dhukkubaa fayyadami.\n• Keessattuu yeroo qilleensi jiidhaa ta’u lafa yeroo yeroo qoradhu.',
        }),
        'severity': 'High Risk',
        'color': Colors.red,
      };
    }

    if (disease.toLowerCase() == 'healthy') {
      return {
        'description': tr({
          'en': 'Your corn plant appears healthy! No visible signs of disease were detected. Continue good agricultural practices to maintain plant health and prevent future infections.',
          'am': 'የእርስዎ በቆሎ ተክል ጤናማ ይመስላል! ምንም የሚታዩ የበሽታ ምልክቶች አልተገኙም። የእፅዋትን ጤንነት ለመጠበቅ እና ወደፊት የሚከሰቱ በሽታዎችን ለመከላከል ጥሩ የግብርና ልምዶችን ይቀጥሉ።',
          'om': 'Biqiltuun boqolloo keessan fayyaa qaba! Mallattoon dhukkubaa mul’atu hin argamne. Fayyaa biqilchaa tursiisuuf dhukkuboota fuulduraa ittisuf hojiwwan qonnaa gaarii itti fufaa.',
        }),
        'treatment': tr({
          'en': 'No treatment needed. Maintain regular monitoring, proper irrigation, balanced fertilization, and weed control to keep your crops healthy.',
          'am': 'ምንም ህክምና አያስፈልግም። ሰብሎችዎን ጤናማ ለማድረግ መደበኛ ክትትል፣ ተገቢ መስኖ፣ ሚዛናዊ ማዳበሪያ እና አረም መቆጣጠርን ይቀጥሉ።',
          'om': 'Qorichi hin barbaachisu. Midhaan keessan fayyaa taasisuuf ilaalcha yeroo yeroo, obaasaa sirrii, xiixii madaalamaa, fi to’annaa aramaa itti fufaa.',
        }),
        'prevention': tr({
          'en': '• Continue regular scouting for early detection.\n• Maintain proper plant spacing.\n• Use balanced fertilizers.\n• Practice crop rotation.\n• Keep field clean of weeds.\n• Ensure good drainage during rainy seasons.',
          'am': '• ቀደም ብሎ ለመለየት መደበኛ ምርመራ ይቀጥሉ።\n• ተገቢ የእፅዋት ክፍተት ይጠብቁ።\n• ሚዛናዊ ማዳበሪያዎችን ይጠቀሙ።\n• አዝርትን ያሽከርክሩ።\n• እርሻን ከአረም ነጻ ያድርጉ።\n• በዝናብ ወቅት ጥሩ የውሃ ፍሳሽ ያረጋግጡ።',
          'om': '• Addabasa yeroo dafuuf qorannoo yeroo yeroo itti fufaa.\n• Fageenya biqilchaa sirrii tursiisi.\n• Xiixii madaalamaa fayyadami.\n• Qonna jijjiiri.\n• Lafti aramaa irraa qulqulluu taasisu.\n• Yeroo roobaa keessatti bishaan baafannaa gaarii taasisu.',
        }),
        'severity': 'No Risk',
        'color': Colors.green,
      };
    }

    if (disease.toLowerCase() == 'non_corn') {
      return {
        'description': tr({
          'en': 'The image you uploaded does not appear to be a corn plant. For accurate disease detection, please capture a clear, close-up photo of a corn leaf (preferably showing the entire leaf or a suspicious area).',
          'am': 'የሰቀሉት ምስል የበቆሎ ተክል አይመስልም። ትክክለኛ በሽታን ለመለየት እባክዎ ግልጽ የበቆሎ ቅጠል ፎቶ ያንሱ (ሙሉ ቅጠል ወይም የተጠረጠረ ቦታ ቢመረጥ ጥሩ ነው)።',
          'om': 'Sawwan baafame biqiltuu boqolloo fakkaata. Qorannoo dhukkubaa sirrii ta’eef, maaloo fakkii ifaa, dhihoo baala boqolloo (baala guutuu ykn bakka shakkisiisaa ta’e agarsiisu) kaasi.',
        }),
        'treatment': tr({
          'en': 'No treatment applicable. Please retake the photo focusing on a corn leaf. Ensure good lighting and a steady hand for best results.',
          'am': 'ምንም ህክምና አይተገበርም። እባክዎ በበቆሎ ቅጠል ላይ በማተኮር ፎቶ እንደገና ያንሱ። ለተሻለ ውጤት ጥሩ ብርሃን እና የተረጋጋ እጅ ይኑርዎት።',
          'om': 'Qorichi hin fayyadu. Maaloo irra deebi’ee boqolloo irratti xiyyeeffachuun fakkii kaasi. Bu’aa gaariif ifa gaarii fi harka tasgabbaa’aa qabaadhu.',
        }),
        'prevention': tr({
          'en': 'Ensure you are photographing a corn plant. For best results, take photos in natural light, at a close distance (10–20 cm), and focus on the leaf surface. Avoid shadows and blurry images.',
          'am': 'የበቆሎ ተክልን ፎቶግራፍ ማንሳትዎን ያረጋግጡ። ለተሻለ ውጤት ፎቶዎችን በተፈጥሮ ብርሃን፣ በቅርብ ርቀት (10–20 ሴ.ሜ) እና በቅጠሉ ላይ በማተኮር ያንሱ። ጥላ እና ደብዛዛ ምስሎችን ያስወግዱ።',
          'om': 'Mirkaneessi akka biqiltuu boqolloo suduffachaa jirtu. Bu’aa gaariif, fakkii ifa uumamaa keessatti, fageenya dhihoo (10–20 cm) irraa, baala irratti xiyyeeffachuun kaasi. Gaaddisa fi fakkii ifa hin qabne irraa fagaadhu.',
        }),
        'severity': 'Not Applicable',
        'color': Colors.grey,
      };
    }

    // Fallback
    return {
      'description': tr({
        'en': 'Unknown disease. Please consult a local agricultural expert for proper diagnosis and treatment recommendations.',
        'am': 'ያልታወቀ በሽታ። እባክዎ ትክክለኛ ምርመራ እና ህክምና ምክሮችን ለማግኘት የአካባቢዎ ግብርና ባለሙያ ያማክሩ።',
        'om': 'Dhukkubi hin beekamne. Maaloo qorannoo sirrii fi gorsa qorichaa argachuuf ogessa qonna naannoo keessanii mariistaa.',
      }),
      'treatment': tr({
        'en': 'No specific recommendation available. Consider showing the sample to an expert or using a laboratory test.',
        'am': 'ምንም የተወሰነ ምክር የለም። ናሙናውን ለባለሙያ ማሳየት ወይም የላብራቶሪ ምርመራ መጠቀም ያስቡበት።',
        'om': 'Gorsa addaa hin jiru. Fakkeenya ogessaatti agarsiisuu ykn qorannoo labooratorii fayyadamuu yaadi.',
      }),
      'prevention': tr({
        'en': 'Practice good field sanitation, crop rotation, and use certified disease-free seeds. Monitor fields regularly for early signs.',
        'am': 'ጥሩ የእርሻ ንጽህና፣ አዝርት መተካት እና ከበሽታ ነጻ የሆኑ ዘሮችን ይጠቀሙ። ቀደምት ምልክቶችን ለማየት እርሻዎችን በየጊዜው ይቆጣጠሩ።',
        'om': 'Qulqullina lafaa, qonna jijjiiruu, fi sanyii dhukkubaa hin qabne fayyadami. Mallattoo jalqabaa argachuuf lafa yeroo yeroo qoradhu.',
      }),
      'severity': 'Unknown',
      'color': Colors.blueGrey,
    };
  }

  // ===================== UI BUILD METHODS =====================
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
    final smallFontSize = getFontSize(12);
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
              // Top card with background image (detect.jpg) similar to weather card
              Container(
                margin: EdgeInsets.all(screenWidth * 0.04),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 12, offset: const Offset(0, 4)),
                  ],
                  image: DecorationImage(
                    image: AssetImage('assets/images/detect.jpg'),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.4), BlendMode.darken),
                  ),
                ),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.05, vertical: screenHeight * 0.03),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getLocalizedString('disease_detection', languageProvider),
                        style: TextStyle(
                          fontSize: titleFontSize + 6,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _getLocalizedString('ai_powered_diagnosis', languageProvider),
                        style: TextStyle(
                          fontSize: bodyFontSize,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Step indicator (improved)
              if (_currentStep == 0 || _currentStep == 1)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: mediumSpacing, vertical: mediumSpacing),
                  child: Row(
                    children: [
                      _stepCircle(1, _currentStep >= 0, languageProvider),
                      Expanded(child: Container(height: 2, color: _currentStep >= 1 ? AppColors.primaryGreen : Colors.grey.shade300)),
                      _stepCircle(2, _currentStep >= 1, languageProvider),
                      Expanded(child: Container(height: 2, color: _currentStep >= 2 ? AppColors.primaryGreen : Colors.grey.shade300)),
                      _stepCircle(3, _currentStep >= 2, languageProvider),
                    ],
                  ),
                ),
              // Content
              if (_currentStep == 0) _buildCaptureStep(context, isDarkMode, screenWidth, screenHeight, languageProvider),
              if (_currentStep == 1) _buildAnalyzingStep(context, screenWidth, screenHeight, languageProvider),
              if (_currentStep == 2 && _detectionResult != null) _buildResultStep(context, isDarkMode, screenWidth, screenHeight, languageProvider, userLanguage),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepCircle(int step, bool active, LanguageProvider lp) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? AppColors.primaryGreen : Colors.grey.shade300,
        border: active ? null : Border.all(color: Colors.grey.shade400),
      ),
      child: Center(
        child: Text(
          step.toString(),
          style: TextStyle(color: active ? Colors.white : Colors.grey.shade600, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildCaptureStep(BuildContext context, bool isDarkMode, double width, double height, LanguageProvider lp) {
    return Padding(
      padding: EdgeInsets.all(16.0),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDarkMode ? Colors.grey.shade800 : Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
            ),
            child: Column(
              children: [
                Icon(Icons.photo_camera_outlined, size: 48, color: AppColors.primaryGreen),
                const SizedBox(height: 16),
                Text(_getLocalizedString('how_to_capture', lp), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Text(_getLocalizedString('clear_close_up', lp), style: TextStyle(color: Colors.grey.shade600), textAlign: TextAlign.center),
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
                          Icon(Icons.add_a_photo, size: 40, color: Colors.grey.shade500),
                          const SizedBox(height: 8),
                          Text(_getLocalizedString('tap_to_capture', lp), style: TextStyle(color: Colors.grey.shade600)),
                        ],
                      ),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.file(File(_selectedImage!.path), fit: BoxFit.cover, width: double.infinity, height: double.infinity),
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
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _takePhoto,
                  icon: Icon(Icons.camera_alt),
                  label: Text(_getLocalizedString('camera', lp)),
                  style: ElevatedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyzingStep(BuildContext context, double width, double height, LanguageProvider lp) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(height: height * 0.1),
          const CircularProgressIndicator(strokeWidth: 5),
          const SizedBox(height: 30),
          Text(_getLocalizedString('analyzing_image', lp), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
          const SizedBox(height: 10),
          Text(_getLocalizedString('examining_leaf', lp), style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
    );
  }

  Widget _buildResultStep(BuildContext context, bool isDarkMode, double width, double height, LanguageProvider lp, Language userLang) {
    final diseaseName = _detectionResult!['name'];
    final confidence = _detectionResult!['confidence'];
    final info = _detectionResult!['info'] as Map<String, dynamic>;
    final severityColor = info['color'] as Color;
    final imageFile = _selectedImage;

    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image and disease name row (improved)
          Container(
            decoration: BoxDecoration(
              color: isDarkMode ? Colors.grey.shade800 : Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
            ),
            padding: EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: imageFile != null
                      ? Image.file(File(imageFile.path), width: 80, height: 80, fit: BoxFit.cover)
                      : Container(width: 80, height: 80, color: Colors.grey.shade200),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getLocalizedDiseaseName(diseaseName, userLang, lp),
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Chip(
                        label: Text('${confidence.toStringAsFixed(1)}% confidence', style: TextStyle(color: Colors.white, fontSize: 12)),
                        backgroundColor: severityColor,
                        padding: EdgeInsets.zero,
                      ),
                      const SizedBox(height: 4),
                      Text(info['severity'], style: TextStyle(color: severityColor, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Detailed Description card
          _infoCard(Icons.description_outlined, _getLocalizedString('description', lp), info['description'], isDarkMode),
          const SizedBox(height: 16),
          // Detailed Treatment card
          _infoCard(Icons.medical_services_outlined, _getLocalizedString('recommended_treatment', lp), info['treatment'], isDarkMode),
          const SizedBox(height: 16),
          // Prevention Tips card
          _infoCard(Icons.health_and_safety_outlined, _getLocalizedString('prevention_tips', lp), info['prevention'], isDarkMode),
          const SizedBox(height: 24),
          // Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _resetDetection,
                  icon: Icon(Icons.camera_alt),
                  label: Text(_getLocalizedString('another_detection', lp)),
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _askChatbot,
                  icon: Icon(Icons.chat_bubble_outline),
                  label: Text(_getLocalizedString('ask_chatbot', lp)),
                  style: ElevatedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoCard(IconData icon, String title, String content, bool isDarkMode) {
    // Split content by line breaks to handle bullet lists
    final List<String> paragraphs = content.split('\n');
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey.shade800 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDarkMode ? Colors.grey.shade700 : Colors.grey.shade200),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 22, color: AppColors.primaryGreen),
              const SizedBox(width: 8),
              Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
          const SizedBox(height: 12),
          ...paragraphs.map((para) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              para.trim(),
              style: TextStyle(height: 1.5, color: isDarkMode ? Colors.white70 : Colors.grey.shade800),
            ),
          )),
        ],
      ),
    );
  }

  // Localization helpers
  String _getLocalizedString(String key, LanguageProvider lp) => lp.getLocalizedString(key);
  String _getLocalizedDiseaseName(String name, Language lang, LanguageProvider lp) {
    // For simplicity, return the English name. You can add mapping if needed.
    return name;
  }
}