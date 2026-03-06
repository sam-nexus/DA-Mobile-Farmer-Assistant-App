import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:farmer_assistant/utils/mock_data.dart';
import 'package:farmer_assistant/theme/colors.dart';
import 'package:farmer_assistant/providers/language_provider.dart';
import 'package:farmer_assistant/providers/auth_provider.dart';
import 'package:farmer_assistant/providers/weather_provider.dart'; // Add this import
import 'package:farmer_assistant/models/weather.dart'; // Add this import

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    //final weatherData = MockData.getWeatherForecast();
    final marketPrices = MockData.getMarketPrices();
    final languageProvider = Provider.of<LanguageProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final weatherProvider = Provider.of<WeatherProvider>(context); // Add this
    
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
    final double largeHeadingSize = width * 0.06;
    final double iconSizeSmall = width * 0.05;
    final double iconSizeMedium = width * 0.07;
    final double iconSizeLarge = width * 0.09;

    return SingleChildScrollView(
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

          // Weather Overview with real data
          weatherProvider.isLoading
              ? _buildWeatherLoading(width, height, isDarkMode)
              : weatherProvider.error != null
                  ? _buildWeatherError(context, width, height, isDarkMode, languageProvider, weatherProvider)
                  : _buildWeatherOverview(
                      context, 
                      weatherProvider.forecast, // Pass real forecast data
                      sectionTitleFontSize, 
                      baseFontSize, 
                      iconSizeMedium, 
                      width, 
                      isDarkMode,
                      languageProvider,
                      weatherProvider.currentWeather, // Pass current weather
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
          SizedBox(height: height * 0.05), // Increased bottom padding
        ],
      ),
    );
  }

  // Add loading widget for weather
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

  // Add error widget for weather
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
        borderRadius: BorderRadius.circular(16),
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

    // Get localized greeting
    String greeting;
    if (hour < 12) {
      greeting = _getLocalizedGreeting('morning', currentLanguage);
    } else if (hour < 17) {
      greeting = _getLocalizedGreeting('afternoon', currentLanguage);
    } else {
      greeting = _getLocalizedGreeting('evening', currentLanguage);
    }

    // Get localized date format
    String dateString;
    try {
      final localeString = _getValidLocaleString(currentLanguage);
      final dateFormat = DateFormat('EEEE, MMMM d', localeString);
      dateString = dateFormat.format(DateTime.now());
    } catch (e) {
      // Fallback to English if locale not supported
      final dateFormat = DateFormat('EEEE, MMMM d', 'en_US');
      dateString = dateFormat.format(DateTime.now());
    }

    // Get localized region name
    final localizedRegion = _getLocalizedRegion(userRegion, currentLanguage);

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryGreen, AppColors.secondaryGreen],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryGreen.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(width * 0.05),
        child: Column(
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
                        '$greeting, $userName!',
                        style: TextStyle(
                          fontSize: largeHeadingSize,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: width * 0.01),
                      Text(
                        dateString,
                        style: TextStyle(
                          fontSize: baseFontSize * 0.9,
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
                Container(
                  width: iconSizeLarge * 1.3,
                  height: iconSizeLarge * 1.3,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(Icons.agriculture, size: iconSizeLarge, color: Colors.white),
                ),
              ],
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
    return Container(
      constraints: BoxConstraints(
        maxHeight: height * 0.2, // Increased max height
        minHeight: height * 0.18, // Increased min height
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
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
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: width * 0.02),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildCompactActionButton(
                    context, 
                    Icons.cloud, 
                    _getLocalizedString('weather', languageProvider), 
                    Colors.blue, 
                    iconSizeMedium, 
                    width
                  ),
                  _buildCompactActionButton(
                    context, 
                    Icons.trending_up, 
                    _getLocalizedString('market', languageProvider), 
                    Colors.green, 
                    iconSizeMedium, 
                    width
                  ),
                  _buildCompactActionButton(
                    context, 
                    Icons.camera_alt, 
                    _getLocalizedString('disease', languageProvider), 
                    Colors.red, 
                    iconSizeMedium, 
                    width
                  ),
                  _buildCompactActionButton(
                    context, 
                    Icons.chat, 
                    _getLocalizedString('assistant', languageProvider), 
                    Colors.purple, 
                    iconSizeMedium, 
                    width
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactActionButton(
    BuildContext context, 
    IconData icon, 
    String label, 
    Color color, 
    double iconSize, 
    double width
  ) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: width * 0.2,
      height: width * 0.24,
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
          width: 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: iconSize * 1.2,
            height: iconSize * 1.2,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: iconSize),
          ),
          SizedBox(height: width * 0.015),
          Text(
            label,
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
                onPressed: () {
                  // Navigate to weather screen
                  // You can add navigation here if needed
                },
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
          height: 180, // Increased height to prevent overflow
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
                  itemCount: weatherData.length > 5 ? 5 : weatherData.length, // Show max 5 days
                  physics: const BouncingScrollPhysics(),
                  itemBuilder: (context, index) {
                    final weather = weatherData[index];
                    final date = DateTime.now().add(Duration(days: index));
                    final localizedCondition = _getLocalizedWeatherCondition(weather.condition, languageProvider.currentLanguage);
                    return _buildWeatherCard(
                      weather, 
                      index == 0, 
                      isDarkMode, 
                      baseFontSize, 
                      iconSizeMedium, 
                      width,
                      localizedCondition,
                      languageProvider,
                      date,
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildWeatherCard(
    Weather weather, 
    bool isToday, 
    bool isDarkMode, 
    double baseFontSize, 
    double iconSize, 
    double width,
    String localizedCondition,
    LanguageProvider languageProvider,
    DateTime date,
  ) {
    Color cardColor = const Color(0xFFF5F5F5);
    if (weather.condition.toLowerCase().contains('sun') || weather.condition.toLowerCase().contains('clear')) {
      cardColor = const Color(0xFFFFF3E0);
    } else if (weather.condition.toLowerCase().contains('rain')) {
      cardColor = const Color(0xFFE3F2FD);
    }
    if (isDarkMode) cardColor = Colors.grey.shade900.withOpacity(0.7);

    // Localize day names
    final day = _getLocalizedDayFromDate(date, languageProvider.currentLanguage);

    return Container(
      width: 120,
      margin: const EdgeInsets.only(right: 12),
      padding: EdgeInsets.all(width * 0.03),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
          width: 1.5,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isToday ? _getLocalizedString('today', languageProvider) : day,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: baseFontSize * 0.8,
                  color: isToday ? AppColors.primaryGreen : (isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: width * 0.015),
              Text(_getWeatherIcon(weather.condition), style: TextStyle(fontSize: iconSize)),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${weather.temperature.round()}°C',
                style: TextStyle(
                  fontSize: baseFontSize * 1.2,
                  fontWeight: FontWeight.w800,
                  color: isDarkMode ? Colors.white : Colors.black,
                ),
              ),
              SizedBox(height: width * 0.005),
              Text(
                localizedCondition,
                style: TextStyle(
                  fontSize: baseFontSize * 0.75,
                  color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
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
        Column(
          children: marketPrices.take(3).map((price) {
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
          }).toList(),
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
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(width * 0.03),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: trendColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  localizedCrop[0],
                  style: TextStyle(fontSize: baseFontSize, fontWeight: FontWeight.w800, color: trendColor),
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
                      fontWeight: FontWeight.w700,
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
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryGreen,
                  ),
                ),
                SizedBox(height: width * 0.01),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: width * 0.02, vertical: width * 0.005),
                  decoration: BoxDecoration(
                    color: trendColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    localizedTrend,
                    style: TextStyle(color: trendColor, fontSize: baseFontSize * 0.75, fontWeight: FontWeight.w700),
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
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
              width: 1.5,
            ),
          ),
          child: Padding(
            padding: EdgeInsets.all(width * 0.04),
            child: Column(
              children: [
                _buildActivityItem(
                  Icons.camera_alt, 
                  _getLocalizedString('disease_detection', languageProvider),
                  _getLocalizedString('disease_detected_maize', languageProvider),
                  _getLocalizedTimeAgo('2_hours_ago', languageProvider),
                  Colors.red, 
                  iconSizeSmall, 
                  baseFontSize, 
                  width, 
                  isDarkMode
                ),
                SizedBox(height: width * 0.05), // Increased spacing
                _buildActivityItem(
                  Icons.trending_up, 
                  _getLocalizedString('price_alert', languageProvider),
                  _getLocalizedString('maize_price_increased', languageProvider),
                  _getLocalizedTimeAgo('5_hours_ago', languageProvider),
                  Colors.green, 
                  iconSizeSmall, 
                  baseFontSize, 
                  width, 
                  isDarkMode
                ),
                SizedBox(height: width * 0.05), // Increased spacing
                _buildActivityItem(
                  Icons.cloud, 
                  _getLocalizedString('weather_update', languageProvider),
                  _getLocalizedString('rain_expected_tomorrow', languageProvider),
                  _getLocalizedTimeAgo('1_day_ago', languageProvider),
                  Colors.blue, 
                  iconSizeSmall, 
                  baseFontSize, 
                  width, 
                  isDarkMode
                ),
              ],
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
    bool isDarkMode
  ) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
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
                  fontWeight: FontWeight.w700,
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

  // Helper methods for localization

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
    // Use supported locales only
    switch (language) {
      case Language.english:
        return 'en_US';
      case Language.amharic:
        return 'am_ET';
      case Language.afanOromo:
        return 'en_US'; // Fallback to English for Afan Oromo (locale not supported by intl)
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
    // Get day abbreviation from date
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