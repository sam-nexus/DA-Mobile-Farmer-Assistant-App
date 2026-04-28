import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:farmer_assistant/providers/auth_provider.dart';
import 'package:farmer_assistant/providers/theme_provider.dart';
import 'package:farmer_assistant/providers/language_provider.dart';
import 'package:farmer_assistant/services/notification_service.dart';
import 'dashboard_screen.dart'; // contains SafeDashboard
import 'weather_screen.dart';
import 'market_screen.dart';
import 'disease_screen.dart';
import 'community_screen.dart';
import 'chatbot_screen.dart';
import 'profile_screen.dart';
import 'notifications_screen.dart';
import 'about_screen.dart';
import 'feedback_screen.dart';
import 'settings_screen.dart';

class MainAppScreen extends StatefulWidget {
  const MainAppScreen({super.key});

  @override
  State<MainAppScreen> createState() => _MainAppScreenState();
}

class _MainAppScreenState extends State<MainAppScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  final PageController _pageController = PageController(initialPage: 0);
  bool _showChatbotButton = true;
  int _unreadCount = 0;
  final NotificationService _notificationService = NotificationService();

  // Global key to allow external refresh (e.g., from FCM handler)
  static final GlobalKey<_MainAppScreenState> navigatorStateKey = GlobalKey();

  // Use SafeDashboard directly – it already contains error handling and a rebuild after first frame
  final List<Widget> _screens = [
    const SafeDashboard(key: PageStorageKey('dashboard')),
    const WeatherScreen(key: PageStorageKey('weather')),
    const CommunityScreen(key: PageStorageKey('community')),
    const DiseaseDetectionScreen(key: PageStorageKey('disease')),
    const MarketScreen(key: PageStorageKey('market')),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUnreadCount();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadUnreadCount();
    }
  }

  Future<void> _loadUnreadCount() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.token == null) return;

    final count = await _notificationService.getUnreadCount(
      authProvider.token!,
    );
    if (mounted && _unreadCount != count) {
      setState(() {
        _unreadCount = count;
      });
    }
  }

  // Public method to refresh badge from outside (called from main.dart when a notification arrives)
  void refreshUnreadCount() {
    _loadUnreadCount();
  }

  void _onItemTapped(int index) {
    if (_currentIndex == index) return;
    setState(() {
      _currentIndex = index;
    });
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  void _navigateToChatbot(BuildContext context) {
    setState(() {
      _showChatbotButton = false;
    });
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ChatbotScreen()),
    ).then((_) {
      if (mounted) {
        setState(() {
          _showChatbotButton = true;
        });
      }
    });
  }

  void _navigateToNotifications() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NotificationsScreen()),
    );
    _loadUnreadCount();
  }

  String _getLocalizedString(String key, LanguageProvider languageProvider) {
    return languageProvider.getLocalizedString(key);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final languageProvider = Provider.of<LanguageProvider>(context);
    final screenSize = MediaQuery.of(context).size;
    final screenHeight = screenSize.height;
    final screenWidth = screenSize.width;
    final safeAreaBottom = MediaQuery.of(context).padding.bottom;

    final isSmallScreen = screenHeight < 700;
    final isVerySmallScreen = screenHeight < 600;

    final baseNavHeight = isVerySmallScreen
        ? 52.0
        : (isSmallScreen ? 56.0 : 60.0);
    final navBarHeight = baseNavHeight + safeAreaBottom;

    final iconSize = isVerySmallScreen
        ? screenHeight * 0.022
        : (isSmallScreen ? screenHeight * 0.024 : screenHeight * 0.025);

    return Scaffold(
      key: navigatorStateKey,
      appBar: _buildCustomAppBar(
        context,
        themeProvider,
        authProvider,
        languageProvider,
        screenHeight,
        _unreadCount,
      ),
      body: Stack(
        children: [
          SizedBox.expand(
            child: PageView(
              controller: _pageController,
              onPageChanged: (index) {
                if (_currentIndex != index) {
                  setState(() {
                    _currentIndex = index;
                  });
                }
              },
              children: _screens,
            ),
          ),
          if (_showChatbotButton)
            Positioned(
              right: screenWidth * 0.04,
              bottom: navBarHeight - 15,
              child: _buildChatbotFloatingButton(context, iconSize),
            ),
        ],
      ),
      bottomNavigationBar: _buildBottomNavigationBar(
        context,
        themeProvider,
        navBarHeight,
        iconSize,
        safeAreaBottom,
      ),
    );
  }

  Widget _buildChatbotFloatingButton(BuildContext context, double iconSize) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 8,
            spreadRadius: 1,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: FloatingActionButton.small(
        onPressed: () => _navigateToChatbot(context),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 2,
        child: Icon(Icons.smart_toy_outlined, size: iconSize * 1.2),
      ),
    );
  }

  PreferredSizeWidget _buildCustomAppBar(
    BuildContext context,
    ThemeProvider themeProvider,
    AuthProvider authProvider,
    LanguageProvider languageProvider,
    double screenHeight,
    int unreadCount,
  ) {
    final user = authProvider.currentUser;
    final isDarkMode = themeProvider.isDarkMode;
    final screenWidth = MediaQuery.of(context).size.width;

    return AppBar(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      elevation: 0,
      leadingWidth: screenWidth * 0.15,
      leading: Padding(
        padding: const EdgeInsets.only(left: 8.0),
        child: IconButton(
          icon: Icon(
            Icons.menu,
            color: isDarkMode ? Colors.white70 : Colors.grey[700],
            size: screenHeight * 0.026,
          ),
          onPressed: () {
            _showMenuModal(context, isDarkMode, screenHeight, languageProvider);
          },
        ),
      ),
      title: const SizedBox.shrink(),
      centerTitle: true,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 4.0),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                icon: Icon(
                  Icons.notifications_outlined,
                  color: isDarkMode ? Colors.white70 : Colors.grey[700],
                  size: screenHeight * 0.024,
                ),
                onPressed: _navigateToNotifications,
              ),
              if (unreadCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: CircleAvatar(
                    radius: 10,
                    backgroundColor: Colors.red,
                    child: Text(
                      unreadCount > 99 ? '99+' : unreadCount.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProfileScreen()),
            );
          },
          child: Padding(
            padding: const EdgeInsets.only(right: 16, left: 4),
            child: CircleAvatar(
              radius: screenHeight * 0.02,
              backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
              child: CircleAvatar(
                radius: screenHeight * 0.018,
                backgroundImage: const AssetImage('assets/images/proIcon.jpg'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showMenuModal(
    BuildContext context,
    bool isDarkMode,
    double screenHeight,
    LanguageProvider languageProvider,
  ) {
    final menuFontSize = screenHeight * 0.016;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          margin: const EdgeInsets.only(top: 50),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey[400],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                _buildMenuOption(
                  context,
                  Icons.settings_outlined,
                  _getLocalizedString('settings', languageProvider),
                  menuFontSize,
                  () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SettingsScreen(),
                      ),
                    );
                  },
                ),
                // _buildMenuOption(
                //   context,
                //   Icons.feedback_outlined,
                //   _getLocalizedString('feedback', languageProvider),
                //   menuFontSize,
                //   () {
                //     Navigator.pop(context);
                //     Navigator.push(
                //       context,
                //       MaterialPageRoute(
                //         builder: (context) => const FeedbackScreen(),
                //       ),
                //     );
                //   },
                // ),
                _buildMenuOption(
                  context,
                  Icons.info_outline,
                  _getLocalizedString('about_app', languageProvider),
                  menuFontSize,
                  () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AboutScreen(),
                      ),
                    );
                  },
                ),
                _buildMenuOption(
                  context,
                  Icons.language_outlined,
                  _getLocalizedString('language', languageProvider),
                  menuFontSize,
                  () {
                    Navigator.pop(context);
                    _showLanguageDialog(context, languageProvider);
                  },
                ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.dark_mode_outlined,
                            color: isDarkMode
                                ? Colors.white70
                                : Colors.grey[700],
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _getLocalizedString('dark_mode', languageProvider),
                            style: TextStyle(
                              color: isDarkMode ? Colors.white : Colors.black87,
                              fontSize: menuFontSize,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      Consumer<ThemeProvider>(
                        builder: (context, themeProvider, child) {
                          return Switch(
                            value: themeProvider.isDarkMode,
                            onChanged: (value) {
                              themeProvider.toggleTheme(value);
                            },
                            activeThumbColor: Theme.of(context).primaryColor,
                          );
                        },
                      ),
                    ],
                  ),
                ),
                SizedBox(height: MediaQuery.of(context).viewInsets.bottom + 8),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showLanguageDialog(
    BuildContext context,
    LanguageProvider languageProvider,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(_getLocalizedString('select_language', languageProvider)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildLanguageOption(
                context,
                'English',
                'EN',
                Language.english,
                languageProvider,
              ),
              _buildLanguageOption(
                context,
                'አማርኛ',
                'AM',
                Language.amharic,
                languageProvider,
              ),
              _buildLanguageOption(
                context,
                'Afaan Oromoo',
                'OM',
                Language.afanOromo,
                languageProvider,
              ),
            ],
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

    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).primaryColor.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? Theme.of(context).primaryColor
                : Colors.transparent,
          ),
        ),
        child: Center(
          child: Text(
            languageCode,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isSelected ? Theme.of(context).primaryColor : Colors.grey,
            ),
          ),
        ),
      ),
      title: Text(
        languageName,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected
              ? Theme.of(context).primaryColor
              : Theme.of(context).textTheme.bodyLarge?.color,
        ),
      ),
      trailing: isSelected
          ? Icon(Icons.check_circle, color: Theme.of(context).primaryColor)
          : null,
      onTap: () {
        languageProvider.setLanguage(language);
        Navigator.pop(context);
      },
    );
  }

  Widget _buildMenuOption(
    BuildContext context,
    IconData icon,
    String text,
    double fontSize,
    VoidCallback onTap,
  ) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: isDarkMode ? Colors.grey[800] : Colors.grey[100],
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          color: isDarkMode ? Colors.white70 : Colors.grey[700],
          size: 20,
        ),
      ),
      title: Text(
        text,
        style: TextStyle(
          color: isDarkMode ? Colors.white : Colors.black87,
          fontSize: fontSize,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: isDarkMode ? Colors.white54 : Colors.grey[400],
      ),
      onTap: onTap,
    );
  }

  Widget _buildBottomNavigationBar(
    BuildContext context,
    ThemeProvider themeProvider,
    double navBarHeight,
    double iconSize,
    double safeAreaBottom,
  ) {
    final theme = Theme.of(context);
    final isDarkMode = themeProvider.isDarkMode;

    return Container(
      height: navBarHeight,
      margin: const EdgeInsets.all(8.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: isDarkMode ? Colors.grey[900] : Colors.grey[50],
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 12,
            spreadRadius: 2,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: safeAreaBottom + 6.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(
              icon: Icons.home_outlined,
              activeIcon: Icons.home_filled,
              index: 0,
              theme: theme,
              isDarkMode: isDarkMode,
              iconSize: iconSize,
              isSelected: _currentIndex == 0,
            ),
            _buildNavItem(
              icon: Icons.cloud_outlined,
              activeIcon: Icons.cloud,
              index: 1,
              theme: theme,
              isDarkMode: isDarkMode,
              iconSize: iconSize,
              isSelected: _currentIndex == 1,
            ),
            _buildNavItem(
              icon: Icons.people_outline,
              activeIcon: Icons.people,
              index: 2,
              theme: theme,
              isDarkMode: isDarkMode,
              iconSize: iconSize,
              isSelected: _currentIndex == 2,
            ),
            _buildNavItem(
              icon: Icons.camera_alt_outlined,
              activeIcon: Icons.camera_alt,
              index: 3,
              theme: theme,
              isDarkMode: isDarkMode,
              iconSize: iconSize,
              isSelected: _currentIndex == 3,
            ),
            _buildNavItem(
              icon: Icons.store_outlined,
              activeIcon: Icons.store,
              index: 4,
              theme: theme,
              isDarkMode: isDarkMode,
              iconSize: iconSize,
              isSelected: _currentIndex == 4,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required IconData activeIcon,
    required int index,
    required ThemeData theme,
    required bool isDarkMode,
    required double iconSize,
    required bool isSelected,
  }) {
    final containerSize = iconSize * 2.2;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _onItemTapped(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        width: containerSize,
        height: containerSize,
        padding: const EdgeInsets.all(4.0),
        transform: Matrix4.translationValues(0, isSelected ? -4.0 : 0.0, 0),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelected
              ? theme.primaryColor
              : (isDarkMode ? Colors.grey[800] : Colors.grey[200]),
          gradient: isSelected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    theme.primaryColor,
                    theme.primaryColor.withOpacity(0.9),
                  ],
                )
              : null,
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? theme.primaryColor.withOpacity(0.3)
                  : Colors.black.withOpacity(0.1),
              blurRadius: isSelected ? 10 : 3,
              offset: Offset(0, isSelected ? 4 : 2),
            ),
          ],
        ),
        child: Icon(
          isSelected ? activeIcon : icon,
          size: iconSize * 1.15,
          color: isSelected
              ? Colors.white
              : (isDarkMode ? Colors.white70 : Colors.grey[600]),
        ),
      ),
    );
  }
}
