import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:farmer_assistant/utils/mock_data.dart';
import 'package:farmer_assistant/theme/colors.dart';
import 'package:farmer_assistant/providers/language_provider.dart';
import 'package:farmer_assistant/providers/auth_provider.dart';
import 'package:farmer_assistant/providers/weather_provider.dart';
import 'package:farmer_assistant/models/weather.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final languageProvider = Provider.of<LanguageProvider>(context);
        final weatherProvider = Provider.of<WeatherProvider>(context);
        
        final marketPrices = MockData.getMarketPrices();
        
        if (!authProvider.isInitialized) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final currentUser = authProvider.currentUser;
        final userName = currentUser?.name ?? 'Farmer';
        final userRegion = currentUser?.region ?? 'Addis Ababa';
        final userLanguage = languageProvider.currentLanguage;

        final size = MediaQuery.of(context).size;
        final width = size.width;
        final height = size.height;
        final isDarkMode = Theme.of(context).brightness == Brightness.dark;

        final double baseFontSize = width * 0.04;
        final double sectionTitleFontSize = baseFontSize * 1.1;
        final double largeHeadingSize = width * 0.055;
        final double iconSizeSmall = width * 0.05;
        final double iconSizeMedium = width * 0.065;
        final double iconSizeLarge = width * 0.09;

        return Scaffold(
          backgroundColor: isDarkMode ? Colors.grey.shade900 : Colors.grey.shade50,
          body: RefreshIndicator(
            onRefresh: () async {
              await weatherProvider.refreshWeather();
            },
            child: SingleChildScrollView(
              padding: EdgeInsets.all(width * 0.04),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildWelcomeCard(
                    context,
                    largeHeadingSize,
                    baseFontSize,
                    iconSizeLarge,
                    width,
                    userName,
                    userRegion,
                    languageProvider,
                  ),
                  SizedBox(height: height * 0.025),

                  _buildQuickActions(
                    context,
                    sectionTitleFontSize,
                    iconSizeMedium,
                    iconSizeSmall,
                    width,
                    height,
                    isDarkMode,
                    languageProvider,
                  ),
                  SizedBox(height: height * 0.025),

                  weatherProvider.isLoading
                      ? _buildWeatherLoading(width, height, isDarkMode)
                      : weatherProvider.error != null
                          ? _buildWeatherError(context, width, height, isDarkMode, languageProvider, weatherProvider)
                          : _buildWeatherOverview(
                              context,
                              weatherProvider.forecast,
                              sectionTitleFontSize,
                              baseFontSize,
                              iconSizeMedium,
                              width,
                              isDarkMode,
                              languageProvider,
                              weatherProvider.currentWeather,
                            ),
                  SizedBox(height: height * 0.025),

                  _buildMarketOverview(
                    context,
                    marketPrices,
                    sectionTitleFontSize,
                    baseFontSize,
                    width,
                    isDarkMode,
                    languageProvider,
                    userLanguage,
                  ),
                  SizedBox(height: height * 0.025),

                  _buildRecentActivities(
                    context,
                    sectionTitleFontSize,
                    baseFontSize,
                    iconSizeSmall,
                    width,
                    isDarkMode,
                    languageProvider,
                  ),
                  SizedBox(height: height * 0.05),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildWeatherLoading(double width, double height, bool isDarkMode) {
    return Container(
      height: 180,
      margin: EdgeInsets.only(bottom: 20),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryGreen),
            ),
            SizedBox(height: height * 0.01),
            Text(
              'Loading weather...',
              style: TextStyle(
                fontSize: width * 0.035,
                color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeatherError(
    BuildContext context,
    double width,
    double height,
    bool isDarkMode,
    LanguageProvider languageProvider,
    WeatherProvider weatherProvider,
  ) {
    return Container(
      height: 180,
      margin: EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
          width: 1.5,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_off,
              size: 50,
              color: isDarkMode ? Colors.grey.shade600 : Colors.grey.shade400,
            ),
            SizedBox(height: height * 0.01),
            Text(
              _getLocalizedString('weather_unavailable', languageProvider),
              style: TextStyle(
                fontSize: width * 0.035,
                color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
            ),
            SizedBox(height: height * 0.01),
            TextButton(
              onPressed: () {
                weatherProvider.refreshWeather();
              },
              child: Text(
                _getLocalizedString('retry', languageProvider),
                style: TextStyle(
                  color: AppColors.primaryGreen,
                  fontSize: width * 0.035,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeCard(
    BuildContext context,
    double largeHeadingSize,
    double baseFontSize,
    double iconSizeLarge,
    double width,
    String userName,
    String userRegion,
    LanguageProvider languageProvider,
  ) {
    final hour = DateTime.now().hour;
    final currentLanguage = languageProvider.currentLanguage;

    String greeting;
    if (hour < 12) {
      greeting = _getLocalizedGreeting('morning', currentLanguage);
    } else if (hour < 17) {
      greeting = _getLocalizedGreeting('afternoon', currentLanguage);
    } else {
      greeting = _getLocalizedGreeting('evening', currentLanguage);
    }

    String dateString;
    try {
      final localeString = _getValidLocaleString(currentLanguage);
      final dateFormat = DateFormat('EEEE, MMMM d', localeString);
      dateString = dateFormat.format(DateTime.now());
    } catch (e) {
      final dateFormat = DateFormat('EEEE, MMMM d', 'en_US');
      dateString = dateFormat.format(DateTime.now());
    }

    final localizedRegion = _getLocalizedRegion(userRegion, currentLanguage);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
        image: DecorationImage(
          image: AssetImage('assets/images/card_background.jpg'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            Colors.black.withOpacity(0.3),
            BlendMode.darken,
          ),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(width * 0.05),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$greeting, $userName!',
              style: TextStyle(
                fontSize: largeHeadingSize,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            SizedBox(height: width * 0.01),
            Text(
              dateString,
              style: TextStyle(
                fontSize: baseFontSize * 0.85,
                color: Colors.white.withOpacity(0.9),
              ),
            ),
            SizedBox(height: width * 0.02),
            Row(
              children: [
                Icon(Icons.location_on, size: baseFontSize, color: Colors.white.withOpacity(0.8)),
                SizedBox(width: width * 0.01),
                Text(
                  localizedRegion,
                  style: TextStyle(
                    fontSize: baseFontSize * 0.8,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
            SizedBox(height: width * 0.03),
            Container(
              padding: EdgeInsets.symmetric(horizontal: width * 0.03, vertical: width * 0.015),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.trending_up, color: Colors.white, size: baseFontSize * 0.9),
                  SizedBox(width: width * 0.015),
                  Text(
                    _getLocalizedString('farm_insights_ready', languageProvider),
                    style: TextStyle(
                      fontSize: baseFontSize * 0.8,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(
    BuildContext context,
    double titleFontSize,
    double iconSizeMedium,
    double iconSizeSmall,
    double width,
    double height,
    bool isDarkMode,
    LanguageProvider languageProvider,
  ) {
    final actions = [
      {'icon': Icons.cloud, 'label': 'weather', 'color': Colors.blue, 'route': '/weather'},
      {'icon': Icons.trending_up, 'label': 'market', 'color': Colors.green, 'route': '/market'},
      {'icon': Icons.camera_alt, 'label': 'disease', 'color': Colors.red, 'route': '/disease'},
      {'icon': Icons.chat, 'label': 'assistant', 'color': Colors.purple, 'route': '/chatbot'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: width * 0.02),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _getLocalizedString('quick_actions', languageProvider),
                style: TextStyle(
                  fontSize: titleFontSize,
                  fontWeight: FontWeight.w700,
                  color: isDarkMode ? Colors.white : Colors.black,
                ),
              ),
              IconButton(
                onPressed: () {},
                icon: Icon(Icons.more_horiz, size: iconSizeSmall * 1.2),
                color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ),
        SizedBox(height: height * 0.01),
        SizedBox(
          height: height * 0.14,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: actions.length,
            itemBuilder: (context, index) {
              final action = actions[index];
              final icon = action['icon'] as IconData;
              final label = action['label'] as String;
              final color = action['color'] as Color;
              return GestureDetector(
                onTap: () {
                  // Navigate to respective screen
                },
                child: Container(
                  width: width * 0.22,
                  margin: EdgeInsets.only(right: width * 0.04),
                  decoration: BoxDecoration(
                    color: isDarkMode ? Colors.grey.shade900 : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: iconSizeMedium * 1.1,
                        height: iconSizeMedium * 1.1,
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, color: color, size: iconSizeMedium),
                      ),
                      SizedBox(height: width * 0.015),
                      Text(
                        _getLocalizedString(label, languageProvider),
                        style: TextStyle(
                          fontSize: width * 0.032,
                          fontWeight: FontWeight.w600,
                          color: isDarkMode ? Colors.grey.shade300 : Colors.grey.shade700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildWeatherOverview(
    BuildContext context,
    List<Weather> weatherData,
    double titleFontSize,
    double baseFontSize,
    double iconSizeMedium,
    double width,
    bool isDarkMode,
    LanguageProvider languageProvider,
    Weather? currentWeather,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _getLocalizedString('weather_forecast', languageProvider),
                style: TextStyle(
                  fontSize: titleFontSize,
                  fontWeight: FontWeight.w700,
                  color: isDarkMode ? Colors.white : Colors.black,
                ),
              ),
              TextButton(
                onPressed: () {},
                child: Text(
                  _getLocalizedString('view_all', languageProvider),
                  style: TextStyle(color: AppColors.primaryGreen, fontSize: baseFontSize * 0.9),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 180,
          child: weatherData.isEmpty
              ? Center(
                  child: Text(
                    _getLocalizedString('no_weather_data', languageProvider),
                    style: TextStyle(
                      color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                    ),
                  ),
                )
              : ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: weatherData.length > 5 ? 5 : weatherData.length,
                  physics: const BouncingScrollPhysics(),
                  itemBuilder: (context, index) {
                    final weather = weatherData[index];
                    final date = DateTime.now().add(Duration(days: index));
                    final localizedCondition = _getLocalizedWeatherCondition(weather.condition, languageProvider.currentLanguage);
                    return _AnimatedWeatherCard(
                      weather: weather,
                      isToday: index == 0,
                      isDarkMode: isDarkMode,
                      baseFontSize: baseFontSize,
                      iconSize: iconSizeMedium,
                      width: width,
                      localizedCondition: localizedCondition,
                      languageProvider: languageProvider,
                      date: date,
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildMarketOverview(
    BuildContext context,
    List marketPrices,
    double titleFontSize,
    double baseFontSize,
    double width,
    bool isDarkMode,
    LanguageProvider languageProvider,
    Language userLanguage,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _getLocalizedString('market_prices', languageProvider),
                style: TextStyle(
                  fontSize: titleFontSize,
                  fontWeight: FontWeight.w700,
                  color: isDarkMode ? Colors.white : Colors.black,
                ),
              ),
              TextButton(
                onPressed: () {},
                child: Text(
                  _getLocalizedString('view_all', languageProvider),
                  style: TextStyle(color: AppColors.primaryGreen, fontSize: baseFontSize * 0.9),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: marketPrices.take(3).length,
          separatorBuilder: (_, __) => SizedBox(height: width * 0.02),
          itemBuilder: (context, index) {
            final price = marketPrices[index];
            final localizedCrop = _getLocalizedCrop(price.crop, userLanguage);
            final localizedMarket = _getLocalizedMarket(price.market, userLanguage);
            final localizedTrend = _getLocalizedTrend(price.trend, languageProvider);
            
            return _buildMarketItem(
              price,
              isDarkMode,
              baseFontSize,
              width,
              localizedCrop,
              localizedMarket,
              localizedTrend,
              languageProvider,
            );
          },
        ),
      ],
    );
  }

  Widget _buildMarketItem(
    dynamic price,
    bool isDarkMode,
    double baseFontSize,
    double width,
    String localizedCrop,
    String localizedMarket,
    String localizedTrend,
    LanguageProvider languageProvider,
  ) {
    Color trendColor = price.trend.contains('↑')
        ? Colors.green
        : price.trend.contains('↓')
            ? Colors.red
            : Colors.orange;

    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(width * 0.03),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: trendColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  localizedCrop[0],
                  style: TextStyle(fontSize: baseFontSize, fontWeight: FontWeight.bold, color: trendColor),
                ),
              ),
            ),
            SizedBox(width: width * 0.03),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    localizedCrop,
                    style: TextStyle(
                      fontSize: baseFontSize * 1.05,
                      fontWeight: FontWeight.bold,
                      color: isDarkMode ? Colors.white : Colors.black,
                    ),
                  ),
                  SizedBox(height: width * 0.005),
                  Text(
                    localizedMarket,
                    style: TextStyle(
                      fontSize: baseFontSize * 0.8,
                      color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${price.price} ${_getLocalizedString(price.unit, languageProvider)}',
                  style: TextStyle(
                    fontSize: baseFontSize * 1.1,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryGreen,
                  ),
                ),
                SizedBox(height: width * 0.01),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: width * 0.02, vertical: width * 0.005),
                  decoration: BoxDecoration(
                    color: trendColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    localizedTrend,
                    style: TextStyle(color: trendColor, fontSize: baseFontSize * 0.7, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivities(
    BuildContext context,
    double titleFontSize,
    double baseFontSize,
    double iconSizeSmall,
    double width,
    bool isDarkMode,
    LanguageProvider languageProvider,
  ) {
    final activities = [
      {'icon': Icons.camera_alt, 'title': 'disease_detection', 'subtitle': 'disease_detected_maize', 'time': '2_hours_ago', 'color': Colors.red},
      {'icon': Icons.trending_up, 'title': 'price_alert', 'subtitle': 'maize_price_increased', 'time': '5_hours_ago', 'color': Colors.green},
      {'icon': Icons.cloud, 'title': 'weather_update', 'subtitle': 'rain_expected_tomorrow', 'time': '1_day_ago', 'color': Colors.blue},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            _getLocalizedString('recent_activities', languageProvider),
            style: TextStyle(
              fontSize: titleFontSize,
              fontWeight: FontWeight.w700,
              color: isDarkMode ? Colors.white : Colors.black,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: isDarkMode ? Colors.grey.shade900 : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.all(width * 0.04),
            child: Column(
              children: activities.map((activity) {
                return Column(
                  children: [
                    _buildActivityItem(
                      activity['icon'] as IconData,
                      _getLocalizedString(activity['title'] as String, languageProvider),
                      _getLocalizedString(activity['subtitle'] as String, languageProvider),
                      _getLocalizedTimeAgo(activity['time'] as String, languageProvider),
                      activity['color'] as Color,
                      iconSizeSmall,
                      baseFontSize,
                      width,
                      isDarkMode,
                    ),
                    if (activity != activities.last) SizedBox(height: width * 0.05),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActivityItem(
    IconData icon,
    String title,
    String subtitle,
    String time,
    Color color,
    double iconSize,
    double baseFontSize,
    double width,
    bool isDarkMode,
  ) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: color, size: iconSize),
        ),
        SizedBox(width: width * 0.03),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: width * 0.038,
                  fontWeight: FontWeight.w600,
                  color: isDarkMode ? Colors.white : Colors.black,
                ),
              ),
              SizedBox(height: width * 0.005),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: width * 0.032,
                  color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        Text(
          time,
          style: TextStyle(
            fontSize: width * 0.028,
            color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // ---------- Helper methods (unchanged) ----------
  String _getLocalizedString(String key, LanguageProvider languageProvider) {
    return languageProvider.getLocalizedString(key);
  }

  String _getLocalizedGreeting(String timeOfDay, Language currentLanguage) {
    final greetings = {
      'morning': {'english': 'Good Morning', 'amharic': 'እንደምን አደርክ', 'afanOromo': 'Akkam bulte'},
      'afternoon': {'english': 'Good Afternoon', 'amharic': 'እንደምን ዋልክ', 'afanOromo': 'Akkam oolte'},
      'evening': {'english': 'Good Evening', 'amharic': 'እንደምን አመሸህ', 'afanOromo': 'Akkam ga\'ii'},
    };
    
    switch (currentLanguage) {
      case Language.english:
        return greetings[timeOfDay]!['english']!;
      case Language.amharic:
        return greetings[timeOfDay]!['amharic']!;
      case Language.afanOromo:
        return greetings[timeOfDay]!['afanOromo']!;
    }
  }

  String _getValidLocaleString(Language language) {
    switch (language) {
      case Language.english:
        return 'en_US';
      case Language.amharic:
        return 'am_ET';
      case Language.afanOromo:
        return 'en_US';
    }
  }

  String _getLocalizedRegion(String region, Language language) {
    final regionMap = {
      'Addis Ababa': {'english': 'Addis Ababa', 'amharic': 'አዲስ አበባ', 'afanOromo': 'Finfinnee'},
      'Oromia': {'english': 'Oromia', 'amharic': 'ኦሮሚያ', 'afanOromo': 'Oromiyaa'},
      'Amhara': {'english': 'Amhara', 'amharic': 'አማራ', 'afanOromo': 'Amarra'},
      'Tigray': {'english': 'Tigray', 'amharic': 'ትግራይ', 'afanOromo': 'Tigraay'},
      'SNNPR': {'english': 'SNNPR', 'amharic': 'ደቡብ ህዝቦች', 'afanOromo': 'Baha Naannoo Oromiyaa'},
      'Afar': {'english': 'Afar', 'amharic': 'አፋር', 'afanOromo': 'Affaar'},
      'Somali': {'english': 'Somali', 'amharic': 'ሶማሌ', 'afanOromo': 'Somaalee'},
    };

    if (regionMap.containsKey(region)) {
      switch (language) {
        case Language.english:
          return regionMap[region]!['english']!;
        case Language.amharic:
          return regionMap[region]!['amharic']!;
        case Language.afanOromo:
          return regionMap[region]!['afanOromo']!;
      }
    }
    return region;
  }

  String _getLocalizedDayFromDate(DateTime date, Language language) {
    final dayAbbr = DateFormat('E').format(date);
    
    final dayMap = {
      'Mon': {'english': 'Mon', 'amharic': 'ሰኞ', 'afanOromo': 'Wiixata'},
      'Tue': {'english': 'Tue', 'amharic': 'ማክሰኞ', 'afanOromo': 'Qibxata'},
      'Wed': {'english': 'Wed', 'amharic': 'ረቡዕ', 'afanOromo': 'Roobii'},
      'Thu': {'english': 'Thu', 'amharic': 'ሐሙስ', 'afanOromo': 'Kamiisa'},
      'Fri': {'english': 'Fri', 'amharic': 'ዓርብ', 'afanOromo': 'Jimaata'},
      'Sat': {'english': 'Sat', 'amharic': 'ቅዳሜ', 'afanOromo': 'Sanbata'},
      'Sun': {'english': 'Sun', 'amharic': 'እሑድ', 'afanOromo': 'Dilbata'},
    };

    if (dayMap.containsKey(dayAbbr)) {
      switch (language) {
        case Language.english:
          return dayMap[dayAbbr]!['english']!;
        case Language.amharic:
          return dayMap[dayAbbr]!['amharic']!;
        case Language.afanOromo:
          return dayMap[dayAbbr]!['afanOromo']!;
      }
    }
    return dayAbbr;
  }

  String _getWeatherIcon(String condition) {
    condition = condition.toLowerCase();
    if (condition.contains('sun') || condition.contains('clear')) return '☀️';
    if (condition.contains('rain')) return '🌧️';
    if (condition.contains('cloud')) return '☁️';
    if (condition.contains('part')) return '⛅';
    if (condition.contains('thunder') || condition.contains('storm')) return '⚡';
    return '🌡️';
  }

  String _getLocalizedWeatherCondition(String condition, Language language) {
    final conditionMap = {
      'clear': {'english': 'Clear', 'amharic': 'ንጹህ', 'afanOromo': 'Qulqulluu'},
      'sunny': {'english': 'Sunny', 'amharic': 'ፀሃያማ', 'afanOromo': 'Aduu'},
      'partly cloudy': {'english': 'Partly Cloudy', 'amharic': 'ከፊል ደመናማ', 'afanOromo': 'Duumeessa qooda'},
      'cloudy': {'english': 'Cloudy', 'amharic': 'ደመናማ', 'afanOromo': 'Duumeessa'},
      'rainy': {'english': 'Rainy', 'amharic': 'ዝናባማ', 'afanOromo': 'Rooba'},
      'rain': {'english': 'Rain', 'amharic': 'ዝናብ', 'afanOromo': 'Bokkaa'},
    };

    final lowerCondition = condition.toLowerCase();
    
    for (final key in conditionMap.keys) {
      if (lowerCondition.contains(key)) {
        switch (language) {
          case Language.english:
            return conditionMap[key]!['english']!;
          case Language.amharic:
            return conditionMap[key]!['amharic']!;
          case Language.afanOromo:
            return conditionMap[key]!['afanOromo']!;
        }
      }
    }
    return condition;
  }

  String _getLocalizedCrop(String crop, Language language) {
    final cropMap = {
      'Maize': {'english': 'Maize', 'amharic': 'በቆሎ', 'afanOromo': 'Booqqee'},
      'Wheat': {'english': 'Wheat', 'amharic': 'ስንዴ', 'afanOromo': 'Qamadi'},
      'Teff': {'english': 'Teff', 'amharic': 'ጤፍ', 'afanOromo': 'Xaafii'},
      'Barley': {'english': 'Barley', 'amharic': 'ገብስ', 'afanOromo': 'Garbuu'},
      'Coffee': {'english': 'Coffee', 'amharic': 'ቡና', 'afanOromo': 'Buna'},
    };

    if (cropMap.containsKey(crop)) {
      switch (language) {
        case Language.english:
          return cropMap[crop]!['english']!;
        case Language.amharic:
          return cropMap[crop]!['amharic']!;
        case Language.afanOromo:
          return cropMap[crop]!['afanOromo']!;
      }
    }
    return crop;
  }

  String _getLocalizedMarket(String market, Language language) {
    final marketMap = {
      'Addis Mercato': {'english': 'Addis Mercato', 'amharic': 'አዲስ መርካቶ', 'afanOromo': 'Mercato Finfinnee'},
      'Shashemene Market': {'english': 'Shashemene Market', 'amharic': 'ሻሸመኔ ገበያ', 'afanOromo': 'Gabaasaa Shashamannee'},
      'Bahir Dar Market': {'english': 'Bahir Dar Market', 'amharic': 'ባሕር ዳር ገበያ', 'afanOromo': 'Gabaasaa Bahir Daar'},
    };

    if (marketMap.containsKey(market)) {
      switch (language) {
        case Language.english:
          return marketMap[market]!['english']!;
        case Language.amharic:
          return marketMap[market]!['amharic']!;
        case Language.afanOromo:
          return marketMap[market]!['afanOromo']!;
      }
    }
    return market;
  }

  String _getLocalizedTrend(String trend, LanguageProvider languageProvider) {
    if (trend.contains('↑')) {
      return languageProvider.getLocalizedString('price_up');
    } else if (trend.contains('↓')) {
      return languageProvider.getLocalizedString('price_down');
    }
    return trend;
  }

  String _getLocalizedTimeAgo(String timeKey, LanguageProvider languageProvider) {
    return languageProvider.getLocalizedString(timeKey);
  }
}

// Animated weather card with custom animations and background colors
class _AnimatedWeatherCard extends StatefulWidget {
  final Weather weather;
  final bool isToday;
  final bool isDarkMode;
  final double baseFontSize;
  final double iconSize;
  final double width;
  final String localizedCondition;
  final LanguageProvider languageProvider;
  final DateTime date;

  const _AnimatedWeatherCard({
    required this.weather,
    required this.isToday,
    required this.isDarkMode,
    required this.baseFontSize,
    required this.iconSize,
    required this.width,
    required this.localizedCondition,
    required this.languageProvider,
    required this.date,
  });

  @override
  State<_AnimatedWeatherCard> createState() => _AnimatedWeatherCardState();
}

class _AnimatedWeatherCardState extends State<_AnimatedWeatherCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _getBackgroundColor() {
    final condition = widget.weather.condition.toLowerCase();
    if (widget.isDarkMode) {
      if (condition.contains('sun') || condition.contains('clear')) {
        return Colors.orange.shade900.withOpacity(0.4);
      } else if (condition.contains('rain')) {
        return Colors.blue.shade900.withOpacity(0.5);
      } else if (condition.contains('cloud') || condition.contains('part')) {
        return Colors.grey.shade800;
      } else {
        return Colors.grey.shade900;
      }
    } else {
      if (condition.contains('sun') || condition.contains('clear')) {
        return const Color(0xFFFFF3E0); // Light orange/cream
      } else if (condition.contains('rain')) {
        return const Color(0xFFE3F2FD); // Light blue
      } else if (condition.contains('cloud') || condition.contains('part')) {
        return const Color(0xFFF5F5F5); // Light grey
      } else {
        return Colors.white;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final condition = widget.weather.condition.toLowerCase();
    final isSunny = condition.contains('sun') || condition.contains('clear');
    final isRainy = condition.contains('rain');
    final isCloudy = condition.contains('cloud') || condition.contains('part');

    Widget animatedIcon;
    if (isSunny) {
      animatedIcon = AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.rotate(
            angle: _controller.value * 2 * 3.14159,
            child: child,
          );
        },
        child: const Text('☀️', style: TextStyle(fontSize: 32)),
      );
    } else if (isRainy) {
      animatedIcon = AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Opacity(
            opacity: 0.5 + _controller.value * 0.5,
            child: const Text('🌧️', style: TextStyle(fontSize: 32)),
          );
        },
      );
    } else if (isCloudy) {
      animatedIcon = AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(_controller.value * 10, 0),
            child: const Text('☁️', style: TextStyle(fontSize: 32)),
          );
        },
      );
    } else {
      animatedIcon = Text(_getWeatherIcon(widget.weather.condition), style: const TextStyle(fontSize: 32));
    }

    final day = _getLocalizedDayFromDate(widget.date, widget.languageProvider.currentLanguage);
    final backgroundColor = _getBackgroundColor();

    return Container(
      width: 100, // reduced width
      margin: const EdgeInsets.only(right: 12),
      padding: EdgeInsets.all(widget.width * 0.03),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: widget.isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.isToday ? _getLocalizedString('today', widget.languageProvider) : day,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: widget.baseFontSize * 0.8,
                  color: widget.isToday ? AppColors.primaryGreen : (widget.isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              animatedIcon,
            ],
          ),
          SizedBox(height: widget.width * 0.02),
          Text(
            '${widget.weather.temperature.round()}°C',
            style: TextStyle(
              fontSize: widget.baseFontSize * 1.2,
              fontWeight: FontWeight.bold,
              color: widget.isDarkMode ? Colors.white : Colors.black,
            ),
          ),
          SizedBox(height: widget.width * 0.005),
          Text(
            widget.localizedCondition,
            style: TextStyle(
              fontSize: widget.baseFontSize * 0.7,
              color: widget.isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  String _getLocalizedString(String key, LanguageProvider lp) {
    return lp.getLocalizedString(key);
  }

  String _getLocalizedDayFromDate(DateTime date, Language language) {
    final dayAbbr = DateFormat('E').format(date);
    final dayMap = {
      'Mon': {'english': 'Mon', 'amharic': 'ሰኞ', 'afanOromo': 'Wiixata'},
      'Tue': {'english': 'Tue', 'amharic': 'ማክሰኞ', 'afanOromo': 'Qibxata'},
      'Wed': {'english': 'Wed', 'amharic': 'ረቡዕ', 'afanOromo': 'Roobii'},
      'Thu': {'english': 'Thu', 'amharic': 'ሐሙስ', 'afanOromo': 'Kamiisa'},
      'Fri': {'english': 'Fri', 'amharic': 'ዓርብ', 'afanOromo': 'Jimaata'},
      'Sat': {'english': 'Sat', 'amharic': 'ቅዳሜ', 'afanOromo': 'Sanbata'},
      'Sun': {'english': 'Sun', 'amharic': 'እሑድ', 'afanOromo': 'Dilbata'},
    };
    if (dayMap.containsKey(dayAbbr)) {
      switch (language) {
        case Language.english:
          return dayMap[dayAbbr]!['english']!;
        case Language.amharic:
          return dayMap[dayAbbr]!['amharic']!;
        case Language.afanOromo:
          return dayMap[dayAbbr]!['afanOromo']!;
      }
    }
    return dayAbbr;
  }

  String _getWeatherIcon(String condition) {
    condition = condition.toLowerCase();
    if (condition.contains('sun') || condition.contains('clear')) return '☀️';
    if (condition.contains('rain')) return '🌧️';
    if (condition.contains('cloud')) return '☁️';
    if (condition.contains('part')) return '⛅';
    if (condition.contains('thunder') || condition.contains('storm')) return '⚡';
    return '🌡️';
  }
}