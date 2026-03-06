import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:farmer_assistant/theme/colors.dart';
import 'package:farmer_assistant/providers/language_provider.dart';
import 'package:farmer_assistant/screens/register_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<OnboardingPage> _pages = [
    OnboardingPage(
      titleKey: 'welcome_to_farmer_assistant',
      descriptionKey: 'welcome_description',
      imagePath: 'assets/images/appicon.png',
      color: AppColors.primaryGreen,
    ),
    OnboardingPage(
      titleKey: 'smart_weather_forecasts',
      descriptionKey: 'weather_description',
      imagePath: 'assets/images/onboarding_weather.png',
      color: Colors.orange,
    ),
    OnboardingPage(
      titleKey: 'disease_detection',
      descriptionKey: 'disease_description',
      imagePath: 'assets/images/onboarding_disease.jpg',
      color: Colors.red,
    ),
    OnboardingPage(
      titleKey: 'market_prices',
      descriptionKey: 'market_description',
      imagePath: 'assets/images/onboarding_market.jpg',
      color: Colors.blue,
    ),
    OnboardingPage(
      titleKey: 'ai_chat_assistant',
      descriptionKey: 'chat_description',
      imagePath: 'assets/images/onboarding_chat.png',
      color: Colors.purple,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final size = MediaQuery.of(context).size;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? Colors.grey.shade900 : Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Skip button
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: size.width * 0.05,
                vertical: size.height * 0.02,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () {
                      _navigateToAuth(context);
                    },
                    child: Text(
                      languageProvider.getLocalizedString('skip'),
                      style: TextStyle(
                        color: AppColors.primaryGreen,
                        fontSize: size.width * 0.04,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // PageView
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (int page) {
                  setState(() {
                    _currentPage = page;
                  });
                },
                itemBuilder: (context, index) {
                  return _buildOnboardingPage(
                    context,
                    _pages[index],
                    size,
                    isDarkMode,
                    languageProvider,
                  );
                },
              ),
            ),

            // Page indicators
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                (index) => _buildPageIndicator(index, isDarkMode),
              ),
            ),

            SizedBox(height: size.height * 0.05),

            // Next/Get Started button
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: size.width * 0.08,
                vertical: size.height * 0.02,
              ),
              child: ElevatedButton(
                onPressed: () {
                  if (_currentPage == _pages.length - 1) {
                    _navigateToAuth(context);
                  } else {
                    _pageController.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  minimumSize: Size(double.infinity, size.height * 0.06),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 3,
                ),
                child: Text(
                  _currentPage == _pages.length - 1
                      ? languageProvider.getLocalizedString('get_started')
                      : languageProvider.getLocalizedString('next'),
                  style: TextStyle(
                    fontSize: size.width * 0.04,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),

            SizedBox(height: size.height * 0.02),
          ],
        ),
      ),
    );
  }

  Widget _buildOnboardingPage(
    BuildContext context,
    OnboardingPage page,
    Size size,
    bool isDarkMode,
    LanguageProvider languageProvider,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: size.width * 0.06),
      child: Column(
        children: [
          // Image section (more than half screen)
          Expanded(
            flex: 6, // 60% of space
            child: Container(
              width: double.infinity,
              margin: EdgeInsets.only(top: size.height * 0.02),
              child: Center(
                child: ClipOval(
                  child: Container(
                    width: size.width * 0.7,
                    height: size.width * 0.7,
                    decoration: BoxDecoration(
                      color: page.color.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Image.asset(
                      page.imagePath,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Center(
                          child: Icon(
                            Icons.broken_image,
                            size: size.width * 0.2,
                            color: page.color,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Title and description (at bottom)
          Expanded(
            flex: 4, // 40% of space
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  languageProvider.getLocalizedString(page.titleKey),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: size.width * 0.06,
                    fontWeight: FontWeight.w800,
                    color: isDarkMode ? Colors.white : Colors.black,
                  ),
                ),
                SizedBox(height: size.height * 0.02),
                Text(
                  languageProvider.getLocalizedString(page.descriptionKey),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: size.width * 0.04,
                    color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade700,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPageIndicator(int index, bool isDarkMode) {
    return Container(
      width: _currentPage == index ? 20 : 8,
      height: 8,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: _currentPage == index
            ? AppColors.primaryGreen
            : isDarkMode
                ? Colors.grey.shade700
                : Colors.grey.shade300,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }

  void _navigateToAuth(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => const RegisterScreen(),
      ),
    );
  }
}

class OnboardingPage {
  final String titleKey;
  final String descriptionKey;
  final String imagePath;
  final Color color;

  OnboardingPage({
    required this.titleKey,
    required this.descriptionKey,
    required this.imagePath,
    required this.color,
  });
}