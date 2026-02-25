import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:farmer_assistant/theme/colors.dart';
import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import '../providers/language_provider.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;

  @override
  void initState() {
    super.initState();
    
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );
    
    _slideAnimation = Tween<double>(begin: 30.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.2, 0.8, curve: Curves.easeOutCubic),
      ),
    );
    
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  double _getResponsiveFontSize(BuildContext context, double baseSize) {
    final size = MediaQuery.of(context).size;
    final shortestSide = size.shortestSide;
    
    if (shortestSide < 350) return baseSize * 0.8;   // Very small phones
    if (shortestSide < 400) return baseSize * 0.9;   // Small phones
    if (shortestSide < 600) return baseSize;         // Normal phones
    if (shortestSide < 800) return baseSize * 1.1;   // Small tablets
    return baseSize * 1.2;                           // Large tablets
  }

  double _getResponsivePadding(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final shortestSide = size.shortestSide;
    
    if (shortestSide < 350) return 16.0;
    if (shortestSide < 400) return 20.0;
    if (shortestSide < 600) return 24.0;
    if (shortestSide < 800) return 32.0;
    return 40.0;
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.height < 700;
    final isPortrait = size.height > size.width;
    final theme = Theme.of(context);
    
    final responsivePadding = _getResponsivePadding(context);
    final baseFontSize = isSmallScreen ? 14.0 : 16.0;

    return Scaffold(
      body: Stack(
        children: [
          // Background Image with dark overlay
          Positioned.fill(
            child: Container(
              color: theme.primaryColor.withOpacity(0.1), // Fallback color
              child: Image.asset(
                'assets/images/farm_background.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: AppColors.primaryGreen,
                  );
                },
              ),
            ),
          ),

          // Dark overlay for better text readability
          Container(
            color: Colors.black.withOpacity(0.5),
          ),

          SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: responsivePadding,
                vertical: 16,
              ),
              child: Column(
                children: [
                  // Language Selector at Top Right
                  AnimatedBuilder(
                    animation: _fadeAnimation,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, -20 * (1 - _fadeAnimation.value)),
                        child: Opacity(
                          opacity: _fadeAnimation.value,
                          child: child,
                        ),
                      );
                    },
                    child: Align(
                      alignment: Alignment.topRight,
                      child: GestureDetector(
                        onTap: () {
                          _showLanguageSelector(context, languageProvider);
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: _getResponsiveFontSize(context, 12),
                            vertical: _getResponsiveFontSize(context, 8),
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.3),
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.language_rounded,
                                color: Colors.white,
                                size: _getResponsiveFontSize(context, 18),
                              ),
                              SizedBox(width: _getResponsiveFontSize(context, 4)),
                              Text(
                                _getLanguageFlag(languageProvider.currentLanguage),
                                style: GoogleFonts.poppins(
                                  fontSize: _getResponsiveFontSize(context, 14),
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: _getResponsiveFontSize(context, 2)),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: Colors.white,
                                size: _getResponsiveFontSize(context, 20),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  Spacer(),

                  // App Logo
                  AnimatedBuilder(
                    animation: _fadeAnimation,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, 20 * (1 - _fadeAnimation.value)),
                        child: Opacity(
                          opacity: _fadeAnimation.value,
                          child: child,
                        ),
                      );
                    },
                    child: Center(
                      child: Container(
                        width: isPortrait
                            ? size.width * 0.3
                            : size.height * 0.2,
                        height: isPortrait
                            ? size.width * 0.3
                            : size.height * 0.2,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 20,
                              spreadRadius: 2,
                              offset: Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Image.asset(
                            'assets/images/appicon.png',
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                decoration: BoxDecoration(
                                  color: AppColors.primaryGreen.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Center(
                                  child: Icon(
                                    Icons.agriculture_rounded,
                                    color: Colors.white,
                                    size: _getResponsiveFontSize(context, 40),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: _getResponsiveFontSize(context, 24)),

                  // Welcome Text Section - Centered for professional look
                  AnimatedBuilder(
                    animation: _slideAnimation,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, _slideAnimation.value),
                        child: Opacity(
                          opacity: _fadeAnimation.value,
                          child: child,
                        ),
                      );
                    },
                    child: Column(
                      children: [
                        // Welcome to text
                        Text(
                          languageProvider.getLocalizedString('welcome_to'),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: _getResponsiveFontSize(context, 20),
                            fontWeight: FontWeight.w300,
                            color: Colors.white.withOpacity(0.9),
                            letterSpacing: 0.5,
                          ),
                        ),

                        SizedBox(height: _getResponsiveFontSize(context, 8)),

                        // App Name
                        Text(
                          languageProvider.getLocalizedString('app_name'),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.montserrat(
                            fontSize: _getResponsiveFontSize(context, 36),
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.2,
                          ),
                        ),

                        SizedBox(height: _getResponsiveFontSize(context, 20)),

                        // Description - Professional centered text
                        Container(
                          constraints: BoxConstraints(
                            maxWidth: size.width * 0.8,
                          ),
                          child: Text(
                            languageProvider.getLocalizedString('welcome_description'),
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              fontSize: _getResponsiveFontSize(context, 16),
                              fontWeight: FontWeight.w400,
                              color: Colors.white.withOpacity(0.85),
                              height: 1.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Spacer(),

                  // Action Buttons
                  AnimatedBuilder(
                    animation: _slideAnimation,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, 20 * (1 - _fadeAnimation.value)),
                        child: Opacity(
                          opacity: _fadeAnimation.value,
                          child: child,
                        ),
                      );
                    },
                    child: Column(
                      children: [
                        // Get Started Button
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 15,
                                spreadRadius: 0,
                                offset: Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Material(
                            borderRadius: BorderRadius.circular(16),
                            color: Colors.white,
                            child: InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  PageRouteBuilder(
                                    pageBuilder: (context, animation, secondaryAnimation) =>
                                        const RegisterScreen(),
                                    transitionsBuilder:
                                        (context, animation, secondaryAnimation, child) {
                                      return FadeTransition(
                                        opacity: animation,
                                        child: child,
                                      );
                                    },
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(16),
                              splashColor: AppColors.primaryGreen.withOpacity(0.2),
                              child: Container(
                                width: double.infinity,
                                height: _getResponsiveFontSize(context, 56),
                                padding: EdgeInsets.symmetric(
                                  horizontal: _getResponsiveFontSize(context, 20),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      languageProvider.getLocalizedString('get_started'),
                                      style: GoogleFonts.inter(
                                        fontSize: _getResponsiveFontSize(context, 16),
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primaryGreen,
                                      ),
                                    ),
                                    SizedBox(width: _getResponsiveFontSize(context, 8)),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      color: AppColors.primaryGreen,
                                      size: _getResponsiveFontSize(context, 20),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        SizedBox(height: _getResponsiveFontSize(context, 16)),

                        // Login Button
                        Container(
                          width: double.infinity,
                          child: Material(
                            borderRadius: BorderRadius.circular(16),
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  PageRouteBuilder(
                                    pageBuilder: (context, animation, secondaryAnimation) =>
                                        const LoginScreen(),
                                    transitionsBuilder:
                                        (context, animation, secondaryAnimation, child) {
                                      return FadeTransition(
                                        opacity: animation,
                                        child: child,
                                      );
                                    },
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(16),
                              splashColor: Colors.white.withOpacity(0.2),
                              child: Container(
                                width: double.infinity,
                                height: _getResponsiveFontSize(context, 56),
                                padding: EdgeInsets.symmetric(
                                  horizontal: _getResponsiveFontSize(context, 20),
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.4),
                                    width: 1.5,
                                  ),
                                ),
                                child: Center(
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        languageProvider.getLocalizedString('already_have_account'),
                                        style: GoogleFonts.inter(
                                          fontSize: _getResponsiveFontSize(context, 15),
                                          fontWeight: FontWeight.w500,
                                          color: Colors.white,
                                        ),
                                      ),
                                      SizedBox(width: _getResponsiveFontSize(context, 6)),
                                      Icon(
                                        Icons.login_rounded,
                                        color: Colors.white,
                                        size: _getResponsiveFontSize(context, 18),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        SizedBox(height: MediaQuery.of(context).padding.bottom + 20),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getLanguageFlag(Language language) {
    switch (language) {
      case Language.english:
        return 'EN';
      case Language.amharic:
        return 'አማ';
      case Language.afanOromo:
        return 'OM';
    }
  }

  void _showLanguageSelector(BuildContext context, LanguageProvider languageProvider) {
    final size = MediaQuery.of(context).size;
    final baseFontSize = size.shortestSide < 400 ? 14.0 : 16.0;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          margin: EdgeInsets.only(top: size.height * 0.1),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 20,
                spreadRadius: 0,
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(_getResponsivePadding(context)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Drag Handle
                  Container(
                    width: 50,
                    height: 4,
                    margin: EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  // Title
                  Text(
                    languageProvider.getLocalizedString('select_language'),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: _getResponsiveFontSize(context, 20),
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),

                  SizedBox(height: _getResponsiveFontSize(context, 24)),

                  // Language Options
                  _buildLanguageOption(
                    context,
                    'English',
                    'EN',
                    Language.english,
                    languageProvider,
                  ),
                  SizedBox(height: _getResponsiveFontSize(context, 12)),
                  _buildLanguageOption(
                    context,
                    'አማርኛ',
                    'አማ',
                    Language.amharic,
                    languageProvider,
                  ),
                  SizedBox(height: _getResponsiveFontSize(context, 12)),
                  _buildLanguageOption(
                    context,
                    'Afaan Oromoo',
                    'OM',
                    Language.afanOromo,
                    languageProvider,
                  ),

                  SizedBox(height: _getResponsiveFontSize(context, 24)),

                  // Done Button
                  SizedBox(
                    width: double.infinity,
                    child: Material(
                      borderRadius: BorderRadius.circular(12),
                      color: AppColors.primaryGreen,
                      child: InkWell(
                        onTap: () {
                          Navigator.pop(context);
                        },
                        borderRadius: BorderRadius.circular(12),
                        splashColor: Colors.white.withOpacity(0.2),
                        child: Container(
                          height: _getResponsiveFontSize(context, 52),
                          padding: EdgeInsets.symmetric(
                            horizontal: _getResponsiveFontSize(context, 20),
                          ),
                          child: Center(
                            child: Text(
                              languageProvider.getLocalizedString('done'),
                              style: GoogleFonts.inter(
                                fontSize: _getResponsiveFontSize(context, 16),
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLanguageOption(
    BuildContext context,
    String languageName,
    String languageCode,
    Language language,
    LanguageProvider languageProvider,
  ) {
    final isSelected = languageProvider.currentLanguage == language;
    final fontSize = _getResponsiveFontSize(context, 14);

    return Material(
      borderRadius: BorderRadius.circular(12),
      color: isSelected
          ? AppColors.primaryGreen.withOpacity(0.1)
          : Theme.of(context).cardColor,
      child: InkWell(
        onTap: () {
          languageProvider.setLanguage(language);
          Navigator.pop(context);
        },
        borderRadius: BorderRadius.circular(12),
        splashColor: AppColors.primaryGreen.withOpacity(0.2),
        child: Container(
          padding: EdgeInsets.all(_getResponsiveFontSize(context, 12)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.primaryGreen : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              // Language Code
              Container(
                width: _getResponsiveFontSize(context, 40),
                height: _getResponsiveFontSize(context, 40),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primaryGreen : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    languageCode,
                    style: GoogleFonts.inter(
                      fontSize: _getResponsiveFontSize(context, 14),
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
              ),
              
              SizedBox(width: _getResponsiveFontSize(context, 12)),
              
              // Language Name
              Expanded(
                child: Text(
                  languageName,
                  style: GoogleFonts.inter(
                    fontSize: _getResponsiveFontSize(context, 16),
                    fontWeight: FontWeight.w500,
                    color: isSelected ? AppColors.primaryGreen : Colors.black87,
                  ),
                ),
              ),
              
              // Checkmark if selected
              if (isSelected)
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primaryGreen,
                  size: _getResponsiveFontSize(context, 24),
                ),
            ],
          ),
        ),
      ),
    );
  }
}