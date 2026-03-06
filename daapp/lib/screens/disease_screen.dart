import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart'; // Added
import 'dart:io'; // Added for File
import 'package:farmer_assistant/utils/mock_data.dart';
import 'package:farmer_assistant/theme/colors.dart';
import 'package:farmer_assistant/providers/language_provider.dart';
import 'package:farmer_assistant/providers/auth_provider.dart';

class DiseaseDetectionScreen extends StatefulWidget {
  const DiseaseDetectionScreen({super.key});

  @override
  State<DiseaseDetectionScreen> createState() => _DiseaseDetectionScreenState();
}

class _DiseaseDetectionScreenState extends State<DiseaseDetectionScreen> {
  int _currentStep = 0;
  bool _isAnalyzing = false;
  Map<String, dynamic>? _detectionResult;
  XFile? _selectedImage; // Added to store selected/captured image
  final ImagePicker _picker = ImagePicker(); // Added image picker instance

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final userLanguage = languageProvider.currentLanguage;
    
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    
    // Calculate responsive font sizes based on screen dimensions
    double getFontSize(double baseSize) {
      final smallestDimension = screenWidth < screenHeight ? screenWidth : screenHeight;
      if (smallestDimension < 350) return baseSize * 0.8;
      if (smallestDimension < 400) return baseSize * 0.9;
      if (smallestDimension < 500) return baseSize;
      return baseSize * 1.1;
    }
    
    final titleFontSize = getFontSize(16);
    final bodyFontSize = getFontSize(12);
    final smallFontSize = getFontSize(12);
    final largeFontSize = getFontSize(18);
    
    // Calculate responsive spacing
    double getSpacing(double baseSpacing) {
      if (screenHeight < 600) return baseSpacing * 0.7;
      if (screenHeight < 700) return baseSpacing * 0.85;
      if (screenHeight < 800) return baseSpacing;
      return baseSpacing * 1.2;
    }
    
    final smallSpacing = getSpacing(8);
    final mediumSpacing = getSpacing(16);
    final largeSpacing = getSpacing(24);
    
    final diseaseHistory = MockData.getDiseaseHistory();

    return Scaffold(
      backgroundColor: isDarkMode ? Colors.grey.shade900 : Colors.grey.shade50,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Modern App Bar - Fixed Height
              Container(
                height: screenHeight * 0.15,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.primaryGreen,
                      AppColors.secondaryGreen,
                    ],
                  ),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryGreen.withOpacity(0.3),
                      blurRadius: 15,
                      spreadRadius: 2,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: screenWidth * 0.04,
                    vertical: smallSpacing,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _getLocalizedString('disease_detection', languageProvider),
                                  style: TextStyle(
                                    fontSize: largeFontSize,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: -0.3,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                SizedBox(height: smallSpacing / 2),
                                Text(
                                  _getLocalizedString('ai_powered_diagnosis', languageProvider),
                                  style: TextStyle(
                                    fontSize: bodyFontSize * 0.9,
                                    color: Colors.white.withOpacity(0.95),
                                    fontWeight: FontWeight.w400,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: screenWidth * 0.12,
                            height: screenWidth * 0.12,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.3),
                                width: 1.5,
                              ),
                            ),
                            child: Icon(
                              Icons.camera_alt_outlined,
                              color: Colors.white,
                              size: screenWidth * 0.055,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Step Indicator
              Container(
                margin: EdgeInsets.symmetric(
                  horizontal: screenWidth * 0.04,
                  vertical: mediumSpacing,
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: screenWidth * 0.03,
                  vertical: mediumSpacing,
                ),
                decoration: BoxDecoration(
                  color: isDarkMode ? Colors.grey.shade900 : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildStep(
                          step: 1,
                          label: _getLocalizedString('capture', languageProvider),
                          icon: Icons.camera_alt_outlined,
                          isActive: _currentStep >= 0,
                          screenWidth: screenWidth,
                        ),
                        Expanded(
                          child: Container(
                            height: 3,
                            color: _currentStep >= 1 ? AppColors.primaryGreen : Colors.grey.shade300,
                          ),
                        ),
                        _buildStep(
                          step: 2,
                          label: _getLocalizedString('analyze', languageProvider),
                          icon: Icons.analytics_outlined,
                          isActive: _currentStep >= 1,
                          screenWidth: screenWidth,
                        ),
                        Expanded(
                          child: Container(
                            height: 3,
                            color: _currentStep >= 2 ? AppColors.primaryGreen : Colors.grey.shade300,
                          ),
                        ),
                        _buildStep(
                          step: 3,
                          label: _getLocalizedString('result', languageProvider),
                          icon: Icons.medical_services_outlined,
                          isActive: _currentStep >= 2,
                          screenWidth: screenWidth,
                        ),
                      ],
                    ),
                    SizedBox(height: smallSpacing),
                  ],
                ),
              ),

              // Main Content based on current step
              if (_currentStep == 0)
                _buildCaptureStep(
                  context,
                  isDarkMode,
                  screenWidth,
                  screenHeight,
                  languageProvider,
                  smallSpacing,
                  mediumSpacing,
                  largeSpacing,
                  bodyFontSize,
                  titleFontSize,
                ),
              if (_currentStep == 1)
                _buildAnalyzingStep(
                  context,
                  screenWidth,
                  screenHeight,
                  languageProvider,
                  smallSpacing,
                  mediumSpacing,
                  largeSpacing,
                  bodyFontSize,
                  titleFontSize,
                ),
              if (_currentStep == 2 && _detectionResult != null)
                _buildResultStep(
                  context,
                  isDarkMode,
                  screenWidth,
                  screenHeight,
                  languageProvider,
                  userLanguage,
                  smallSpacing,
                  mediumSpacing,
                  largeSpacing,
                  bodyFontSize,
                  titleFontSize,
                  smallFontSize,
                ),

              // History Section
              Container(
                margin: EdgeInsets.symmetric(
                  horizontal: screenWidth * 0.04,
                  vertical: mediumSpacing,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // History Header
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: screenWidth * 0.03,
                        vertical: mediumSpacing,
                      ),
                      decoration: BoxDecoration(
                        color: isDarkMode ? Colors.grey.shade900 : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(screenWidth * 0.02),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryGreen.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.history_outlined,
                                  color: AppColors.primaryGreen,
                                  size: screenWidth * 0.045,
                                ),
                              ),
                              SizedBox(width: screenWidth * 0.025),
                              Text(
                                _getLocalizedString('detection_history', languageProvider),
                                style: TextStyle(
                                  fontSize: titleFontSize,
                                  fontWeight: FontWeight.w700,
                                  color: isDarkMode ? Colors.white : Colors.black,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                          TextButton(
                            onPressed: () {},
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                horizontal: screenWidth * 0.03,
                                vertical: smallSpacing,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              backgroundColor: AppColors.primaryGreen.withOpacity(0.1),
                            ),
                            child: Text(
                              _getLocalizedString('view_all', languageProvider),
                              style: TextStyle(
                                fontSize: bodyFontSize * 0.9,
                                color: AppColors.primaryGreen,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: smallSpacing),
                    
                    // History List
                    Column(
                      children: diseaseHistory.map((disease) {
                        final localizedDiseaseName = _getLocalizedDiseaseName(
                          disease.name, 
                          userLanguage,
                          languageProvider,
                        );
                        
                        return Container(
                          margin: EdgeInsets.only(bottom: smallSpacing),
                          child: _buildHistoryCard(
                            disease: disease,
                            localizedName: localizedDiseaseName,
                            isDarkMode: isDarkMode,
                            screenWidth: screenWidth,
                            languageProvider: languageProvider,
                            smallSpacing: smallSpacing,
                            mediumSpacing: mediumSpacing,
                            bodyFontSize: bodyFontSize,
                            smallFontSize: smallFontSize,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              // Bottom padding
              SizedBox(height: largeSpacing * 2),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep({
    required int step,
    required String label,
    required IconData icon,
    required bool isActive,
    required double screenWidth,
  }) {
    return Container(
      constraints: BoxConstraints(
        maxWidth: screenWidth * 0.22,
      ),
      child: Column(
        children: [
          Container(
            width: screenWidth * 0.14,
            height: screenWidth * 0.14,
            decoration: BoxDecoration(
              gradient: isActive 
                ? const LinearGradient(
                    colors: [
                      AppColors.primaryGreen,
                      AppColors.secondaryGreen,
                    ],
                  )
                : null,
              color: isActive ? null : Colors.grey.shade300,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isActive ? Colors.white : Colors.grey.shade600,
              size: screenWidth * 0.045,
            ),
          ),
          SizedBox(height: screenWidth * 0.01),
          Text(
            label,
            style: TextStyle(
              fontSize: screenWidth * 0.032,
              fontWeight: FontWeight.w600,
              color: isActive ? AppColors.primaryGreen : Colors.grey.shade600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildCaptureStep(
    BuildContext context,
    bool isDarkMode,
    double screenWidth,
    double screenHeight,
    LanguageProvider languageProvider,
    double smallSpacing,
    double mediumSpacing,
    double largeSpacing,
    double bodyFontSize,
    double titleFontSize,
  ) {
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: screenWidth * 0.04,
        vertical: mediumSpacing,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Instruction Card
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: screenWidth * 0.04,
              vertical: mediumSpacing,
            ),
            decoration: BoxDecoration(
              color: isDarkMode ? Colors.grey.shade900 : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: screenWidth * 0.12,
                  height: screenWidth * 0.12,
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.info_outline,
                    color: AppColors.primaryGreen,
                    size: screenWidth * 0.05,
                  ),
                ),
                SizedBox(width: screenWidth * 0.04),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getLocalizedString('how_to_capture', languageProvider),
                        style: TextStyle(
                          fontSize: titleFontSize,
                          fontWeight: FontWeight.w700,
                          color: isDarkMode ? Colors.white : Colors.black,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: smallSpacing / 2),
                      Text(
                        _getLocalizedString('clear_close_up', languageProvider),
                        style: TextStyle(
                          fontSize: bodyFontSize * 0.9,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: mediumSpacing),

          // Camera Preview (shows selected image if any)
          GestureDetector(
            onTap: _takePhoto, // Tap to take photo (optional)
            child: Container(
              height: screenHeight * 0.22,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDarkMode
                      ? [
                          Colors.grey.shade900,
                          Colors.grey.shade800,
                        ]
                      : [
                          Colors.white,
                          Colors.grey.shade50,
                        ],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDarkMode ? Colors.grey.shade700 : Colors.grey.shade200,
                  width: 2,
                ),
              ),
              child: _selectedImage == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: screenWidth * 0.2,
                          height: screenWidth * 0.2,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                AppColors.primaryGreen,
                                AppColors.secondaryGreen,
                              ],
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.photo_camera_outlined,
                            color: Colors.white,
                            size: screenWidth * 0.08,
                          ),
                        ),
                        SizedBox(height: mediumSpacing),
                        Text(
                          _getLocalizedString('tap_to_capture', languageProvider),
                          style: TextStyle(
                            fontSize: bodyFontSize,
                            color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.file(
                        File(_selectedImage!.path),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                      ),
                    ),
            ),
          ),
          SizedBox(height: largeSpacing),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickImageFromGallery, // Updated
                  icon: Icon(
                    Icons.photo_library_outlined,
                    size: screenWidth * 0.045,
                    color: AppColors.primaryGreen,
                  ),
                  label: Text(
                    _getLocalizedString('gallery', languageProvider),
                    style: TextStyle(
                      fontSize: bodyFontSize,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.symmetric(
                      vertical: mediumSpacing,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    side: BorderSide(
                      color: AppColors.primaryGreen,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              SizedBox(width: screenWidth * 0.04),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _takePhoto, // Updated
                  icon: Icon(
                    Icons.camera_alt_outlined,
                    size: screenWidth * 0.045,
                  ),
                  label: Text(
                    _getLocalizedString('camera', languageProvider),
                    style: TextStyle(
                      fontSize: bodyFontSize,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      vertical: mediumSpacing,
                    ),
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

  // New methods for image picking
  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          _selectedImage = image;
        });
        _startAnalysis();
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
        setState(() {
          _selectedImage = image;
        });
        _startAnalysis();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error taking photo: $e')),
      );
    }
  }

  void _startAnalysis() {
    setState(() {
      _currentStep = 1;
      _isAnalyzing = true;
    });

    // Simulate analysis (same as before)
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
          _currentStep = 2;
          _detectionResult = {
            'name': 'Maize Leaf Blight',
            'localizedName': _getLocalizedDiseaseName(
              'Maize Leaf Blight',
              Provider.of<LanguageProvider>(context, listen: false).currentLanguage,
              Provider.of<LanguageProvider>(context, listen: false),
            ),
            'confidence': 92.5,
            'description': _getLocalizedString('blight_description', Provider.of<LanguageProvider>(context, listen: false)),
            'treatment': _getLocalizedString('blight_treatment', Provider.of<LanguageProvider>(context, listen: false)),
            'severity': _getLocalizedString('high_risk', Provider.of<LanguageProvider>(context, listen: false)),
            'severityColor': Colors.red,
          };
        });
      }
    });
  }

  // All remaining methods unchanged
  Widget _buildAnalyzingStep(
    BuildContext context,
    double screenWidth,
    double screenHeight,
    LanguageProvider languageProvider,
    double smallSpacing,
    double mediumSpacing,
    double largeSpacing,
    double bodyFontSize,
    double titleFontSize,
  ) {
    return Container(
      height: screenHeight * 0.5,
      padding: EdgeInsets.symmetric(
        horizontal: screenWidth * 0.04,
        vertical: largeSpacing,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: screenWidth * 0.32,
            height: screenWidth * 0.32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  AppColors.primaryGreen.withOpacity(0.1),
                  AppColors.primaryGreen.withOpacity(0.3),
                ],
              ),
            ),
            child: Stack(
              children: [
                if (_isAnalyzing)
                  Positioned.fill(
                    child: CircularProgressIndicator(
                      strokeWidth: 6,
                      valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryGreen),
                    ),
                  ),
                Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 500),
                    child: _isAnalyzing
                        ? Icon(
                            Icons.search,
                            key: const ValueKey('search'),
                            size: screenWidth * 0.12,
                            color: AppColors.primaryGreen,
                          )
                        : Icon(
                            Icons.check_circle,
                            key: const ValueKey('check'),
                            size: screenWidth * 0.12,
                            color: Colors.green.shade500,
                          ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: largeSpacing),
          
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _isAnalyzing
                ? Column(
                    key: const ValueKey('analyzing'),
                    children: [
                      Text(
                        _getLocalizedString('analyzing_image', languageProvider),
                        style: TextStyle(
                          fontSize: titleFontSize,
                          fontWeight: FontWeight.w800,
                          color: Colors.black87,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: mediumSpacing),
                      Text(
                        _getLocalizedString('examining_leaf', languageProvider),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: bodyFontSize,
                          color: Colors.grey.shade600,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  )
                : Column(
                    key: const ValueKey('complete'),
                    children: [
                      Text(
                        _getLocalizedString('analysis_complete', languageProvider),
                        style: TextStyle(
                          fontSize: titleFontSize,
                          fontWeight: FontWeight.w800,
                          color: Colors.green.shade700,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: mediumSpacing),
                      Text(
                        _getLocalizedString('disease_detected', languageProvider),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: bodyFontSize,
                          color: Colors.grey.shade600,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
          ),
          SizedBox(height: largeSpacing),
          
          if (!_isAnalyzing)
            SizedBox(
              width: screenWidth * 0.6,
              child: ElevatedButton(
                onPressed: () {
                  setState(() {
                    _currentStep = 2;
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(
                    horizontal: screenWidth * 0.06,
                    vertical: mediumSpacing,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _getLocalizedString('view_results', languageProvider),
                      style: TextStyle(
                        fontSize: bodyFontSize,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(width: screenWidth * 0.02),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: screenWidth * 0.04,
                    ),
                  ],
                ),
              ),
            ),
          if (_isAnalyzing)
            Text(
              _getLocalizedString('please_wait', languageProvider),
              style: TextStyle(
                fontSize: bodyFontSize * 0.9,
                color: Colors.grey.shade500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }

  Widget _buildResultStep(
    BuildContext context,
    bool isDarkMode,
    double screenWidth,
    double screenHeight,
    LanguageProvider languageProvider,
    Language userLanguage,
    double smallSpacing,
    double mediumSpacing,
    double largeSpacing,
    double bodyFontSize,
    double titleFontSize,
    double smallFontSize,
  ) {
    final localizedDiseaseName = _getLocalizedDiseaseName(
      _detectionResult!['name'], 
      userLanguage,
      languageProvider,
    );

    return Container(
      margin: EdgeInsets.only(
        top: mediumSpacing,
        left: screenWidth * 0.04,
        right: screenWidth * 0.04,
        bottom: mediumSpacing,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Main Result Card
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _detectionResult!['severityColor'].withOpacity(0.15),
                  _detectionResult!['severityColor'].withOpacity(0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _detectionResult!['severityColor'].withOpacity(0.3),
                width: 2,
              ),
            ),
            child: Padding(
              padding: EdgeInsets.all(mediumSpacing * 1.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              localizedDiseaseName,
                              style: TextStyle(
                                fontSize: titleFontSize * 1.2,
                                fontWeight: FontWeight.w800,
                                color: isDarkMode ? Colors.white : Colors.black87,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: smallSpacing),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: mediumSpacing,
                                vertical: smallSpacing / 2,
                              ),
                              decoration: BoxDecoration(
                                color: _detectionResult!['severityColor'].withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _detectionResult!['severity'],
                                style: TextStyle(
                                  color: _detectionResult!['severityColor'],
                                  fontSize: bodyFontSize,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: mediumSpacing),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: mediumSpacing,
                          vertical: smallSpacing,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: _detectionResult!['confidence'] >= 90
                                ? [Colors.green.shade500, Colors.green.shade700]
                                : _detectionResult!['confidence'] >= 70
                                    ? [Colors.orange.shade500, Colors.orange.shade700]
                                    : [Colors.red.shade500, Colors.red.shade700],
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${_detectionResult!['confidence'].toStringAsFixed(1)}%',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: titleFontSize,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              _getLocalizedString('confidence', languageProvider),
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                fontSize: smallFontSize,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: largeSpacing),
                  
                  // Description
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(mediumSpacing),
                    decoration: BoxDecoration(
                      color: isDarkMode ? Colors.grey.shade900 : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _getLocalizedString('description', languageProvider),
                          style: TextStyle(
                            fontSize: titleFontSize,
                            fontWeight: FontWeight.w700,
                            color: isDarkMode ? Colors.white : Colors.black87,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: smallSpacing),
                        Text(
                          _detectionResult!['description'],
                          style: TextStyle(
                            fontSize: bodyFontSize,
                            color: isDarkMode ? Colors.grey.shade300 : Colors.grey.shade700,
                          ),
                          maxLines: 5,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: largeSpacing),
                  
                  // Treatment
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(mediumSpacing),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.primaryGreen.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _getLocalizedString('recommended_treatment', languageProvider),
                          style: TextStyle(
                            fontSize: titleFontSize,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryGreen,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: smallSpacing),
                        Text(
                          _detectionResult!['treatment'],
                          style: TextStyle(
                            fontSize: bodyFontSize,
                            color: isDarkMode ? Colors.grey.shade300 : Colors.grey.shade700,
                          ),
                          maxLines: 5,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: largeSpacing),
                  
                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {},
                          icon: Icon(
                            Icons.save_outlined,
                            size: screenWidth * 0.045,
                            color: AppColors.primaryGreen,
                          ),
                          label: Text(
                            _getLocalizedString('save_report', languageProvider),
                            style: TextStyle(
                              fontSize: bodyFontSize,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.symmetric(
                              vertical: mediumSpacing,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            side: BorderSide(
                              color: AppColors.primaryGreen,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: screenWidth * 0.03),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {},
                          icon: Icon(
                            Icons.support_agent_outlined,
                            size: screenWidth * 0.045,
                          ),
                          label: Text(
                            _getLocalizedString('expert_help', languageProvider),
                            style: TextStyle(
                              fontSize: bodyFontSize,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryGreen,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(
                              vertical: mediumSpacing,
                            ),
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
            ),
          ),
          SizedBox(height: largeSpacing),
          
          // Prevention Tips
          Container(
            decoration: BoxDecoration(
              color: isDarkMode ? Colors.grey.shade900 : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
                width: 1.5,
              ),
            ),
            child: Padding(
              padding: EdgeInsets.all(mediumSpacing * 1.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _getLocalizedString('prevention_tips', languageProvider),
                    style: TextStyle(
                      fontSize: titleFontSize,
                      fontWeight: FontWeight.w700,
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: mediumSpacing),
                  
                  Column(
                    children: [
                      _getLocalizedString('plant_resistant_varieties', languageProvider),
                      _getLocalizedString('maintain_proper_spacing', languageProvider),
                      _getLocalizedString('rotate_crops_regularly', languageProvider),
                    ].map((tip) => Container(
                      padding: EdgeInsets.symmetric(vertical: smallSpacing),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.check,
                            color: AppColors.primaryGreen,
                            size: screenWidth * 0.04,
                          ),
                          SizedBox(width: screenWidth * 0.03),
                          Expanded(
                            child: Text(
                              tip,
                              style: TextStyle(
                                fontSize: bodyFontSize,
                                color: isDarkMode ? Colors.grey.shade300 : Colors.grey.shade700,
                              ),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    )).toList(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard({
    required dynamic disease,
    required String localizedName,
    required bool isDarkMode,
    required double screenWidth,
    required LanguageProvider languageProvider,
    required double smallSpacing,
    required double mediumSpacing,
    required double bodyFontSize,
    required double smallFontSize,
  }) {
    final severityColor = disease.severityColor ?? Colors.orange;
    final confidence = disease.confidence ?? 0;
    // Get the current date for history display
    final DateTime currentDate = DateTime.now();

    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(mediumSpacing),
        child: Row(
          children: [
            Container(
              width: screenWidth * 0.14,
              height: screenWidth * 0.14,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    severityColor.withOpacity(0.2),
                    severityColor.withOpacity(0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: severityColor.withOpacity(0.3),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: severityColor,
                  size: screenWidth * 0.06,
                ),
              ),
            ),
            SizedBox(width: mediumSpacing),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    localizedName,
                    style: TextStyle(
                      fontSize: bodyFontSize,
                      fontWeight: FontWeight.w700,
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: smallSpacing),
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: mediumSpacing * 0.7,
                          vertical: smallSpacing / 3,
                        ),
                        decoration: BoxDecoration(
                          color: severityColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$confidence% ${_getLocalizedString('confidence', languageProvider)}',
                          style: TextStyle(
                            fontSize: smallFontSize,
                            color: severityColor,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: mediumSpacing),
                      Expanded(
                        child: Text(
                          _formatDate(currentDate, languageProvider),
                          style: TextStyle(
                            fontSize: smallFontSize,
                            color: Colors.grey.shade500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper methods for localization
  String _getLocalizedString(String key, LanguageProvider languageProvider) {
    return languageProvider.getLocalizedString(key);
  }

  String _getLocalizedDiseaseName(
    String diseaseName, 
    Language language,
    LanguageProvider languageProvider,
  ) {
    final diseaseMap = {
      'Maize Leaf Blight': {
        'english': 'Maize Leaf Blight',
        'amharic': 'የገብስ ቅጠል ችግር',
        'afanOromo': 'Booqqee Dhukkuba Baalaa'
      },
      'Wheat Rust': {
        'english': 'Wheat Rust',
        'amharic': 'የስንዴ ሮስት',
        'afanOromo': 'Qamadiin Dhukkuba'
      },
      'Teff Smut': {
        'english': 'Teff Smut',
        'amharic': 'የጤፍ ችግር',
        'afanOromo': 'Xaafii Dhukkuba'
      },
      'Coffee Berry Disease': {
        'english': 'Coffee Berry Disease',
        'amharic': 'የቡና ብርሃን ችግር',
        'afanOromo': 'Buna Dhukkuba'
      },
    };

    if (diseaseMap.containsKey(diseaseName)) {
      switch (language) {
        case Language.english:
          return diseaseMap[diseaseName]!['english']!;
        case Language.amharic:
          return diseaseMap[diseaseName]!['amharic']!;
        case Language.afanOromo:
          return diseaseMap[diseaseName]!['afanOromo']!;
      }
    }
    return diseaseName;
  }

  String _formatDate(DateTime date, LanguageProvider languageProvider) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inMinutes < 1) {
      return _getLocalizedString('just_now', languageProvider);
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} ${_getLocalizedString('minutes_ago', languageProvider)}';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} ${_getLocalizedString('hours_ago', languageProvider)}';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} ${_getLocalizedString('days_ago', languageProvider)}';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks ${_getLocalizedString('weeks_ago', languageProvider)}';
    } else {
      return DateFormat('MMM d, yyyy').format(date);
    }
  }
}