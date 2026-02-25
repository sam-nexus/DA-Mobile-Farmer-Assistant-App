import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:farmer_assistant/theme/colors.dart';
import 'package:farmer_assistant/providers/language_provider.dart';

class WeatherScreen extends StatelessWidget {
  const WeatherScreen({super.key});

  // Helper method for responsive weather metrics
  Widget _buildResponsiveWeatherMetric(
    BuildContext context,
    String value,
    String label,
    IconData icon,
    LanguageProvider languageProvider,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;
    
    return SizedBox(
      width: screenWidth * 0.16,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: screenWidth * 0.03,
                color: Colors.white.withOpacity(0.9),
              ),
              SizedBox(width: screenWidth * 0.008),
              Flexible(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: screenWidth * 0.028,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          SizedBox(height: screenWidth * 0.003),
          Text(
            label,
            style: TextStyle(
              fontSize: screenWidth * 0.022,
              color: Colors.white.withOpacity(0.7),
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // Helper for advice points in Today's Description
  Widget _buildAdvicePoint(
    BuildContext context,
    IconData icon,
    String text,
    Color color,
    bool isDarkMode,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;
    
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(screenWidth * 0.015),
          decoration: BoxDecoration(
            color: color.withOpacity(isDarkMode ? 0.15 : 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: color,
            size: screenWidth * 0.04,
          ),
        ),
        SizedBox(width: screenWidth * 0.02),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: screenWidth * 0.03,
              color: isDarkMode ? Colors.white70 : Colors.grey.shade800,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  // Helper method for sections
  Widget _buildSection(
    BuildContext context,
    String titleKey,
    String subtitleKey,
    Widget child,
    LanguageProvider languageProvider,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;
    
    return Container(
      margin: EdgeInsets.symmetric(horizontal: screenWidth * 0.02),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    languageProvider.getLocalizedString(titleKey),
                    style: TextStyle(
                      fontSize: screenWidth * 0.04,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: screenWidth * 0.003),
                  Text(
                    languageProvider.getLocalizedString(subtitleKey),
                    style: TextStyle(
                      fontSize: screenWidth * 0.028,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () {},
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  languageProvider.getLocalizedString('view_all'),
                  style: TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: screenWidth * 0.028,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: screenWidth * 0.025),
          child,
        ],
      ),
    );
  }

  // Professional 7-Day Forecast Card - Ultra compact version
  Widget _buildForecastCard(
    BuildContext context,
    DateTime date,
    String condition,
    String conditionTextKey,
    int highTemp,
    int lowTemp,
    bool isToday,
    bool isDarkMode,
    LanguageProvider languageProvider,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    
    // Ultra compact sizing
    final cardWidth = screenWidth * 0.19;
    final cardHeight = screenHeight * 0.13;
    
    return Container(
      width: cardWidth,
      height: cardHeight,
      margin: EdgeInsets.only(right: screenWidth * 0.012),
      padding: EdgeInsets.all(screenWidth * 0.015),
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey.shade900.withOpacity(0.5) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Day only (remove date)
          Text(
            isToday 
              ? languageProvider.getLocalizedString('today') 
              : _formatDay(date, languageProvider),
            style: TextStyle(
              fontSize: screenWidth * 0.026,
              fontWeight: isToday ? FontWeight.w700 : FontWeight.w600,
              color: isToday ? AppColors.primaryGreen : Colors.grey.shade700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          
          // Weather Icon - Very small
          Text(
            condition,
            style: TextStyle(fontSize: screenWidth * 0.045),
          ),
          
          // Condition Text - Single line
          Text(
            languageProvider.getLocalizedString(conditionTextKey),
            style: TextStyle(
              fontSize: screenWidth * 0.018,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          
          // Temperature in one line (High/Low)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$highTemp°',
                  style: TextStyle(
                    fontSize: screenWidth * 0.028,
                    fontWeight: FontWeight.w700,
                    color: isDarkMode ? Colors.white : Colors.black,
                  ),
                ),
                TextSpan(
                  text: ' / ',
                  style: TextStyle(
                    fontSize: screenWidth * 0.022,
                    color: Colors.grey.shade400,
                  ),
                ),
                TextSpan(
                  text: '$lowTemp°',
                  style: TextStyle(
                    fontSize: screenWidth * 0.024,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // Farmer-focused Weather Detail Card - Updated
  Widget _buildFarmerDetailCard(
    BuildContext context,
    String titleKey,
    String value,
    String subtitleKey,
    IconData icon,
    Color color,
    Color bgColor,
    bool isDarkMode,
    LanguageProvider languageProvider,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;
    
    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey.shade900.withOpacity(0.5) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(screenWidth * 0.03),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Icon with Background
            Container(
              width: screenWidth * 0.1,
              height: screenWidth * 0.1,
              decoration: BoxDecoration(
                color: bgColor.withOpacity(isDarkMode ? 0.15 : 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: color,
                size: screenWidth * 0.045,
              ),
            ),
            SizedBox(height: screenWidth * 0.02),
            // Content
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  languageProvider.getLocalizedString(titleKey),
                  style: TextStyle(
                    fontSize: screenWidth * 0.028,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: screenWidth * 0.003),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: screenWidth * 0.038,
                    fontWeight: FontWeight.w700,
                    color: isDarkMode ? Colors.white : Colors.black,
                  ),
                ),
                SizedBox(height: screenWidth * 0.003),
                Text(
                  languageProvider.getLocalizedString(subtitleKey),
                  style: TextStyle(
                    fontSize: screenWidth * 0.024,
                    color: Colors.grey.shade500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Helper method for location chips
  Widget _buildLocationChip(
    BuildContext context,
    String locationKey,
    bool selected,
    bool isDarkMode,
    LanguageProvider languageProvider,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;
    
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: screenWidth * 0.04,
        vertical: screenWidth * 0.018,
      ),
      decoration: BoxDecoration(
        gradient: selected
            ? LinearGradient(
                colors: [
                  AppColors.primaryGreen,
                  AppColors.secondaryGreen,
                ],
              )
            : null,
        color: selected
            ? null
            : isDarkMode
                ? Colors.grey.shade800
                : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selected
              ? AppColors.primaryGreen
              : isDarkMode
                  ? Colors.grey.shade700
                  : Colors.grey.shade300,
          width: selected ? 0 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (selected)
            Icon(
              Icons.check_circle,
              size: screenWidth * 0.03,
              color: Colors.white.withOpacity(0.9),
            ),
          if (selected) SizedBox(width: screenWidth * 0.008),
          Text(
            languageProvider.getLocalizedString(locationKey),
            style: TextStyle(
              fontSize: screenWidth * 0.028,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected
                  ? Colors.white
                  : isDarkMode
                      ? Colors.grey.shade300
                      : Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }

  // Detect Location Button
  Widget _buildDetectLocationButton(BuildContext context, bool isDarkMode, LanguageProvider languageProvider) {
    final screenWidth = MediaQuery.of(context).size.width;
    
    return Container(
      margin: EdgeInsets.symmetric(horizontal: screenWidth * 0.02, vertical: screenWidth * 0.025),
      child: ElevatedButton.icon(
        onPressed: () {
          // Detect location functionality
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: isDarkMode ? Colors.blue.shade800 : Colors.blue.shade50,
          foregroundColor: isDarkMode ? Colors.white : Colors.blue.shade800,
          padding: EdgeInsets.symmetric(
            horizontal: screenWidth * 0.04,
            vertical: screenWidth * 0.025,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          elevation: 0,
          side: BorderSide(
            color: isDarkMode ? Colors.blue.shade700 : Colors.blue.shade200,
            width: 1,
          ),
        ),
        icon: Icon(
          Icons.my_location,
          size: screenWidth * 0.035,
        ),
        label: Text(
          languageProvider.getLocalizedString('detect_my_location'),
          style: TextStyle(
            fontSize: screenWidth * 0.03,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  // FIXED: Get locale string for DateFormat - Fixed for Afan Oromo
  String _getDateFormatLocale(Language language) {
    switch (language) {
      case Language.english:
        return 'en_US';
      case Language.amharic:
        return 'am_ET';
      case Language.afanOromo:
        return 'en_US';  // Fallback to English for Afan Oromo
    }
  }

  String _formatDay(DateTime date, LanguageProvider languageProvider) {
    try {
      final localeString = _getDateFormatLocale(languageProvider.currentLanguage);
      return DateFormat('EEE', localeString).format(date);
    } catch (e) {
      // Fallback to English if locale is not supported
      return DateFormat('EEE', 'en_US').format(date);
    }
  }

  String _formatDate(DateTime date, LanguageProvider languageProvider) {
    try {
      final localeString = _getDateFormatLocale(languageProvider.currentLanguage);
      return DateFormat('EEE, MMM d', localeString).format(date);
    } catch (e) {
      // Fallback to English if locale is not supported
      return DateFormat('EEE, MMM d', 'en_US').format(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final languageProvider = context.watch<LanguageProvider>();

    // Calculate responsive sizes - reduced for smaller screens
    final appBarHeight = screenHeight * 0.24;
    final temperatureFontSize = screenWidth * 0.11;
    final locationFontSize = screenWidth * 0.04;

    return Scaffold(
      backgroundColor: isDarkMode ? Colors.grey.shade900 : Colors.grey.shade50,
      body: CustomScrollView(
        slivers: [
          // App Bar with Current Weather - Reduced size
          SliverAppBar(
            expandedHeight: appBarHeight.clamp(200, 230),
            floating: false,
            pinned: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                margin: EdgeInsets.all(screenWidth * 0.035),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF2C3E50),
                      const Color(0xFF3498DB).withOpacity(0.9),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: SafeArea(
                  bottom: false,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final availableHeight = constraints.maxHeight;
                      
                      return Container(
                        margin: EdgeInsets.symmetric(
                          horizontal: screenWidth * 0.035,
                          vertical: screenHeight * 0.012,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            // Compact Header Row
                            SizedBox(
                              height: availableHeight * 0.25,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Location and Date
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.location_on,
                                              color: Colors.white.withOpacity(0.9),
                                              size: locationFontSize * 0.8,
                                            ),
                                            SizedBox(width: screenWidth * 0.012),
                                            Flexible(
                                              child: Text(
                                                languageProvider.getLocalizedString('addis_ababa'),
                                                style: TextStyle(
                                                  fontSize: locationFontSize.clamp(14, 16),
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.white,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                        SizedBox(height: screenHeight * 0.003),
                                        Text(
                                          _formatDate(DateTime.now(), languageProvider),
                                          style: TextStyle(
                                            fontSize: screenWidth * 0.028,
                                            color: Colors.white.withOpacity(0.8),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  
                                  // Weather Icon - Reduced size
                                  Container(
                                    padding: EdgeInsets.all(screenWidth * 0.015),
                                    constraints: BoxConstraints(
                                      maxWidth: screenWidth * 0.1,
                                      maxHeight: screenWidth * 0.1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.25),
                                        width: 1.2,
                                      ),
                                    ),
                                    child: Center(
                                      child: Text(
                                        '☀️',
                                        style: TextStyle(
                                          fontSize: screenWidth * 0.055,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            
                            // Temperature Display - Reduced size
                            SizedBox(
                              height: availableHeight * 0.35,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(
                                        '28',
                                        style: TextStyle(
                                          fontSize: temperatureFontSize.clamp(28, 40),
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white,
                                          height: 0.8,
                                        ),
                                      ),
                                      SizedBox(width: screenWidth * 0.008),
                                      Transform.translate(
                                        offset: Offset(0, -temperatureFontSize * 0.12),
                                        child: Text(
                                          '.5°C',
                                          style: TextStyle(
                                            fontSize: temperatureFontSize * 0.3,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white.withOpacity(0.95),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: screenHeight * 0.002),
                                  Text(
                                    languageProvider.getLocalizedString('sunny'),
                                    style: TextStyle(
                                      fontSize: screenWidth * 0.032,
                                      color: Colors.white.withOpacity(0.9),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            
                            // Weather Metrics - More compact
                            SizedBox(
                              height: availableHeight * 0.25,
                              child: Container(
                                constraints: BoxConstraints(
                                  maxWidth: screenWidth * 0.82,
                                ),
                                padding: EdgeInsets.symmetric(
                                  horizontal: screenWidth * 0.015,
                                  vertical: screenHeight * 0.006,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.2),
                                    width: 0.8,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                  children: [
                                    _buildResponsiveWeatherMetric(
                                      context,
                                      '65%',
                                      languageProvider.getLocalizedString('humidity'),
                                      Icons.water_drop,
                                      languageProvider,
                                    ),
                                    Container(
                                      height: screenHeight * 0.03,
                                      width: 0.5,
                                      color: Colors.white.withOpacity(0.2),
                                    ),
                                    _buildResponsiveWeatherMetric(
                                      context,
                                      '10 km/h',
                                      languageProvider.getLocalizedString('wind'),
                                      Icons.air,
                                      languageProvider,
                                    ),
                                    Container(
                                      height: screenHeight * 0.03,
                                      width: 0.5,
                                      color: Colors.white.withOpacity(0.2),
                                    ),
                                    _buildResponsiveWeatherMetric(
                                      context,
                                      '1013 hPa',
                                      languageProvider.getLocalizedString('pressure'),
                                      Icons.compress,
                                      languageProvider,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),

          // Main Content
          SliverPadding(
            padding: EdgeInsets.only(
              top: screenWidth * 0.025,
              left: screenWidth * 0.02,
              right: screenWidth * 0.02,
              bottom: screenWidth * 0.035,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // 7-Day Forecast with Horizontal Scroll - Reduced height
                _buildSection(
                  context,
                  '7_day_forecast',
                  'plan_farming_activities',
                  SizedBox(
                    height: screenHeight * 0.17,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      shrinkWrap: true,
                      itemCount: 7,
                      itemBuilder: (context, index) {
                        final date = DateTime.now().add(Duration(days: index));
                        final conditions = ['☀️', '⛅', '🌧️', '🌤️', '🌦️', '⚡', '🌫️'];
                        final conditionTextKeys = [
                          'sunny',
                          'partly_cloudy',
                          'rainy',
                          'mostly_sunny',
                          'light_rain',
                          'storm',
                          'foggy'
                        ];
                        
                        return _buildForecastCard(
                          context,
                          date,
                          conditions[index % conditions.length],
                          conditionTextKeys[index % conditionTextKeys.length],
                          30 - index,
                          25 - index,
                          index == 0,
                          isDarkMode,
                          languageProvider,
                        );
                      },
                    ),
                  ),
                  languageProvider,
                ),

                SizedBox(height: screenHeight * 0.025),

                // Today's Weather Description Section for Farmers
                _buildSection(
                  context,
                  'todays_weather_description',
                  'farmers_guide_today',
                  Container(
                    padding: EdgeInsets.all(screenWidth * 0.03),
                    decoration: BoxDecoration(
                      color: isDarkMode ? Colors.grey.shade900.withOpacity(0.5) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
                        width: 1,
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Weather Summary
                        Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(screenWidth * 0.02),
                              decoration: BoxDecoration(
                                color: Colors.amber.withOpacity(isDarkMode ? 0.15 : 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.wb_sunny,
                                color: Colors.amber,
                                size: screenWidth * 0.05,
                              ),
                            ),
                            SizedBox(width: screenWidth * 0.025),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    languageProvider.getLocalizedString('weather_summary'),
                                    style: TextStyle(
                                      fontSize: screenWidth * 0.032,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  SizedBox(height: screenHeight * 0.004),
                                  Text(
                                    languageProvider.getLocalizedString('perfect_farming_day'),
                                    style: TextStyle(
                                      fontSize: screenWidth * 0.036,
                                      fontWeight: FontWeight.w700,
                                      color: isDarkMode ? Colors.white : Colors.black,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        
                        SizedBox(height: screenHeight * 0.015),
                        
                        // Plain Language Description
                        Text(
                          languageProvider.getLocalizedString('today_is_sunny'),
                          style: TextStyle(
                            fontSize: screenWidth * 0.032,
                            color: isDarkMode ? Colors.white70 : Colors.grey.shade800,
                            height: 1.5,
                          ),
                        ),
                        
                        SizedBox(height: screenHeight * 0.012),
                        
                        // Farming Advice Points
                        Column(
                          children: [
                            _buildAdvicePoint(
                              context,
                              Icons.agriculture,
                              languageProvider.getLocalizedString('planting_advice'),
                              Colors.green,
                              isDarkMode,
                            ),
                            SizedBox(height: screenHeight * 0.01),
                            _buildAdvicePoint(
                              context,
                              Icons.water_drop,
                              languageProvider.getLocalizedString('watering_advice'),
                              Colors.blue,
                              isDarkMode,
                            ),
                            SizedBox(height: screenHeight * 0.01),
                            _buildAdvicePoint(
                              context,
                              Icons.insights,
                              languageProvider.getLocalizedString('harvest_advice'),
                              Colors.orange,
                              isDarkMode,
                            ),
                          ],
                        ),
                        
                        SizedBox(height: screenHeight * 0.015),
                        
                        // Soil Condition
                        Container(
                          padding: EdgeInsets.all(screenWidth * 0.025),
                          decoration: BoxDecoration(
                            color: Colors.brown.withOpacity(isDarkMode ? 0.1 : 0.05),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.brown.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(screenWidth * 0.018),
                                decoration: BoxDecoration(
                                  color: Colors.brown.withOpacity(0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.grass,
                                  color: Colors.brown.shade700,
                                  size: screenWidth * 0.04,
                                ),
                              ),
                              SizedBox(width: screenWidth * 0.025),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      languageProvider.getLocalizedString('soil_condition'),
                                      style: TextStyle(
                                        fontSize: screenWidth * 0.03,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.brown.shade700,
                                      ),
                                    ),
                                    SizedBox(height: screenHeight * 0.002),
                                    Text(
                                      languageProvider.getLocalizedString('soil_moisture_optimal'),
                                      style: TextStyle(
                                        fontSize: screenWidth * 0.028,
                                        color: isDarkMode ? Colors.white70 : Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '65%',
                                style: TextStyle(
                                  fontSize: screenWidth * 0.034,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.brown.shade800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  languageProvider,
                ),

                SizedBox(height: screenHeight * 0.025),

                // Weather Details for Farmers
                _buildSection(
                  context,
                  'farm_weather_details',
                  'essential_farming_info',
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    childAspectRatio: 1.15,
                    crossAxisSpacing: screenWidth * 0.02,
                    mainAxisSpacing: screenHeight * 0.012,
                    padding: EdgeInsets.zero,
                    children: [
                      _buildFarmerDetailCard(
                        context,
                        'rainfall',
                        '30%',
                        'chance_tomorrow',
                        Icons.cloudy_snowing,
                        Colors.lightBlue,
                        Colors.lightBlue,
                        isDarkMode,
                        languageProvider,
                      ),
                      _buildFarmerDetailCard(
                        context,
                        'growing_degree',
                        '15.2',
                        'accumulated_heat',
                        Icons.thermostat_auto,
                        Colors.orange,
                        Colors.orange,
                        isDarkMode,
                        languageProvider,
                      ),
                      _buildFarmerDetailCard(
                        context,
                        'wind_speed',
                        '10 km/h',
                        'safe_for_spraying',
                        Icons.air,
                        Colors.green,
                        Colors.green,
                        isDarkMode,
                        languageProvider,
                      ),
                      _buildFarmerDetailCard(
                        context,
                        'sunlight_hours',
                        '8.5 hrs',
                        'today_duration',
                        Icons.wb_sunny,
                        Colors.amber,
                        Colors.amber,
                        isDarkMode,
                        languageProvider,
                      ),
                    ],
                  ),
                  languageProvider,
                ),

                SizedBox(height: screenHeight * 0.025),

                // Weather Alert
                Container(
                  margin: EdgeInsets.symmetric(horizontal: screenWidth * 0.02),
                  padding: EdgeInsets.all(screenWidth * 0.03),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.orange.shade50,
                        Colors.orange.shade100.withOpacity(0.7),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.orange.shade200, width: 1),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(screenWidth * 0.018),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade100,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.notifications_active,
                          color: Colors.orange,
                          size: screenWidth * 0.045,
                        ),
                      ),
                      SizedBox(width: screenWidth * 0.02),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    languageProvider.getLocalizedString('farming_alert'),
                                    style: TextStyle(
                                      fontSize: screenWidth * 0.032,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.orange.shade800,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                SizedBox(width: screenWidth * 0.012),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: screenWidth * 0.015,
                                    vertical: screenHeight * 0.001,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.shade100,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    languageProvider.getLocalizedString('important'),
                                    style: TextStyle(
                                      fontSize: screenWidth * 0.024,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.orange.shade800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: screenHeight * 0.005),
                            Text(
                              languageProvider.getLocalizedString('optimal_planting_window'),
                              style: TextStyle(
                                fontSize: screenWidth * 0.028,
                                color: Colors.orange.shade700,
                                height: 1.3,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: screenHeight * 0.025),

                // Location Selector with Detect Button
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.02),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            languageProvider.getLocalizedString('select_location'),
                            style: TextStyle(
                              fontSize: screenWidth * 0.04,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: screenWidth * 0.003),
                          Text(
                            languageProvider.getLocalizedString('choose_farming_region'),
                            style: TextStyle(
                              fontSize: screenWidth * 0.028,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: screenWidth * 0.025),
                    
                    // Location Chips
                    Container(
                      height: screenHeight * 0.055,
                      margin: EdgeInsets.symmetric(horizontal: screenWidth * 0.02),
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: 5,
                        itemBuilder: (context, index) {
                          final locationKeys = [
                            'addis_ababa',
                            'oromia',
                            'amhara',
                            'tigray',
                            'snnpr'
                          ];
                          return Padding(
                            padding: EdgeInsets.only(right: index < 4 ? screenWidth * 0.015 : 0),
                            child: _buildLocationChip(
                              context,
                              locationKeys[index],
                              index == 0,
                              isDarkMode,
                              languageProvider,
                            ),
                          );
                        },
                      ),
                    ),
                    
                    // Detect Location Button
                    _buildDetectLocationButton(context, isDarkMode, languageProvider),
                  ],
                ),

                SizedBox(height: screenHeight * 0.04),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}