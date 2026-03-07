import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:farmer_assistant/theme/colors.dart';
import 'package:farmer_assistant/providers/language_provider.dart';
import 'package:geolocator/geolocator.dart';
import '../services/weather_service.dart';
import '../models/weather.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  final WeatherService _weatherService = WeatherService();
  Weather? _currentWeather;
  List<Weather> _forecast = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _errorMessage;
  bool _locationPermissionDenied = false;
  String _selectedLocation = 'Current Location';
  final List<Map<String, dynamic>> _savedLocations = [];

  @override
  void initState() {
    super.initState();
    _initializeScreen();
  }

  Future<void> _initializeScreen() async {
    // Load cached data first
    final cachedWeather = await _weatherService.getLastCachedWeather();
    final cachedForecast = await _weatherService.getLastCachedForecast();

    setState(() {
      if (cachedWeather != null) _currentWeather = cachedWeather;
      if (cachedForecast != null) _forecast = cachedForecast;
      // If we have at least weather, stop full-screen loading
      _isLoading = _currentWeather == null;
    });

    // Always refresh in the background
    _refreshWeather();
  }

  Future<void> _refreshWeather() async {
    // Don't start another refresh if already running
    if (_isRefreshing) return;

    setState(() {
      _isRefreshing = true;
      // Clear errors only if we have no cached data to show
      if (_currentWeather == null) {
        _errorMessage = null;
        _locationPermissionDenied = false;
      }
    });

    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _handleRefreshError('location_services_disabled');
        return;
      }

      // Check and request permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _handleRefreshError('location_permission_denied', permanent: false);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _handleRefreshError('location_permission_permanent', permanent: true);
        return;
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
      );

      // Fetch fresh weather
      await _fetchWeatherData(
        position.latitude,
        position.longitude,
        isRefresh: true,
      );
    } catch (e) {
      _handleRefreshError('location_error');
    }
  }

  void _handleRefreshError(String messageKey, {bool permanent = false}) {
    if (_currentWeather == null) {
      // No cached data → show full error screen
      setState(() {
        _errorMessage = messageKey;
        _locationPermissionDenied = permanent;
        _isLoading = false;
        _isRefreshing = false;
      });
    } else {
      // Have cached data → just show a snackbar
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.read<LanguageProvider>().getLocalizedString(messageKey),
          ),
        ),
      );
      setState(() => _isRefreshing = false);
    }
  }

  Future<void> _fetchWeatherData(
    double lat, double lon, {
    bool isRefresh = false,
  }) async {
    try {
      // Fetch current weather and forecast in parallel
      final results = await Future.wait([
        _weatherService.getCurrentWeather(lat, lon),
        _weatherService.getForecast(lat, lon),
      ]);

      setState(() {
        _currentWeather = results[0] as Weather;
        _forecast = results[1] as List<Weather>;
        _isLoading = false;
        _isRefreshing = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (isRefresh && _currentWeather != null) {
        // Refresh failed but we have old data – just notify
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not refresh weather data')),
        );
        setState(() => _isRefreshing = false);
      } else {
        // No cached data and fetch failed → show error
        setState(() {
          _errorMessage = 'weather_fetch_error';
          _isLoading = false;
          _isRefreshing = false;
        });
      }
    }
  }

  Future<void> _detectLocation() async {
    // User explicitly wants current location → refresh
    setState(() {
      _isLoading = _currentWeather == null; // show loader only if no cache
    });
    await _refreshWeather();
  }

  Future<void> _selectLocation(Map<String, dynamic> location) async {
    setState(() {
      _isLoading = true; // always show loader for manual location change
      _selectedLocation = location['name'];
    });

    await _fetchWeatherData(
      location['latitude'],
      location['longitude'],
      isRefresh: false, // treat as full load
    );
  }

  // The rest of the helper methods remain exactly the same as in your original code
  // (I'm including them here for completeness, but they are unchanged)

  String _getWeatherIcon(String condition) {
    condition = condition.toLowerCase();
    if (condition.contains('sun') || condition.contains('clear')) return '☀️';
    if (condition.contains('cloud') && condition.contains('part')) return '⛅';
    if (condition.contains('cloud')) return '☁️';
    if (condition.contains('rain') && condition.contains('light')) return '🌦️';
    if (condition.contains('rain')) return '🌧️';
    if (condition.contains('thunder') || condition.contains('storm')) return '⚡';
    if (condition.contains('fog') || condition.contains('mist')) return '🌫️';
    if (condition.contains('snow')) return '❄️';
    return '☀️';
  }

  String _getConditionTextKey(String condition) {
    condition = condition.toLowerCase();
    if (condition.contains('sun') || condition.contains('clear')) return 'sunny';
    if (condition.contains('cloud') && condition.contains('part')) return 'partly_cloudy';
    if (condition.contains('cloud')) return 'cloudy';
    if (condition.contains('rain') && condition.contains('light')) return 'light_rain';
    if (condition.contains('rain')) return 'rainy';
    if (condition.contains('thunder') || condition.contains('storm')) return 'storm';
    if (condition.contains('fog') || condition.contains('mist')) return 'foggy';
    if (condition.contains('snow')) return 'snowy';
    return 'sunny';
  }

  String _getFarmingAdvice(Weather weather) {
    if (weather.temperature > 35) {
      return 'high_temp_advice';
    } else if (weather.temperature < 10) {
      return 'low_temp_advice';
    } else if (weather.condition.toLowerCase().contains('rain')) {
      return 'rain_advice';
    } else if (weather.humidity > 80) {
      return 'high_humidity_advice';
    } else if (weather.windSpeed > 20) {
      return 'high_wind_advice';
    } else {
      return 'optimal_conditions_advice';
    }
  }

  String _getDaySummaryKey(Weather weather) {
    if (weather.temperature > 30) return 'hot_day';
    if (weather.condition.toLowerCase().contains('rain')) return 'rainy_day';
    return 'perfect_farming_day';
  }

  String _getPlantingAdviceKey(Weather weather) {
    if (weather.temperature > 30) return 'delay_planting_advice';
    return 'planting_advice';
  }

  String _getWateringAdviceKey(Weather weather) {
    if (weather.humidity > 70) return 'reduce_watering_advice';
    return 'watering_advice';
  }

  String _getHarvestAdviceKey(Weather weather) {
    if (weather.condition.toLowerCase().contains('rain')) return 'delay_harvest_advice';
    return 'harvest_advice';
  }

  String _getSoilMoistureKey(Weather weather) {
    if (weather.humidity > 70) return 'soil_moisture_high';
    if (weather.humidity < 40) return 'soil_moisture_low';
    return 'soil_moisture_optimal';
  }

  String _getSprayingSafetyKey(Weather weather) {
    return weather.windSpeed > 15 ? 'not_safe_for_spraying' : 'safe_for_spraying';
  }

  String _getWarningKey(Weather weather) {
    if (weather.temperature > 35) return 'heat_warning';
    if (weather.windSpeed > 25) return 'wind_warning';
    if (weather.condition.toLowerCase().contains('storm')) return 'storm_warning';
    return '';
  }

  bool _shouldShowWarning(Weather weather) {
    return weather.temperature > 35 ||
        weather.windSpeed > 25 ||
        weather.condition.toLowerCase().contains('storm');
  }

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
            languageProvider.getLocalizedString(label),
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

  Widget _buildAdvicePoint(
    BuildContext context,
    IconData icon,
    String textKey,
    Color color,
    bool isDarkMode,
    LanguageProvider languageProvider,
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
            languageProvider.getLocalizedString(textKey),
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

  Widget _buildForecastCard(
    BuildContext context,
    DateTime date,
    String condition,
    String conditionTextKey,
    double highTemp,
    double lowTemp,
    bool isToday,
    bool isDarkMode,
    LanguageProvider languageProvider,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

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
          Text(
            condition,
            style: TextStyle(fontSize: screenWidth * 0.045),
          ),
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
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${highTemp.round()}°',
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
                  text: '${lowTemp.round()}°',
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

  Widget _buildLocationChip(
    BuildContext context,
    String locationKey,
    bool selected,
    bool isDarkMode,
    LanguageProvider languageProvider,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;

    return GestureDetector(
      onTap: () {
        final location = _savedLocations.firstWhere(
          (loc) => loc['key'] == locationKey,
          orElse: () => {'key': locationKey, 'name': locationKey},
        );
        if (location.containsKey('latitude')) {
          _selectLocation(location);
        }
      },
      child: Container(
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
      ),
    );
  }

  Widget _buildDetectLocationButton(BuildContext context, bool isDarkMode, LanguageProvider languageProvider) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: screenWidth * 0.02, vertical: screenWidth * 0.025),
      child: ElevatedButton.icon(
        onPressed: _detectLocation,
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

  Widget _buildErrorWidget(BuildContext context, bool isDarkMode, LanguageProvider languageProvider) {
    final screenWidth = MediaQuery.of(context).size.width;

    return SliverFillRemaining(
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(screenWidth * 0.08),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _locationPermissionDenied ? Icons.location_off : Icons.error_outline,
                size: screenWidth * 0.15,
                color: _locationPermissionDenied ? Colors.orange : Colors.red,
              ),
              SizedBox(height: screenWidth * 0.05),
              Text(
                languageProvider.getLocalizedString(_errorMessage ?? 'unknown_error'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: screenWidth * 0.04,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: screenWidth * 0.02),
              Text(
                languageProvider.getLocalizedString('please_try_again'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: screenWidth * 0.035,
                  color: Colors.grey.shade600,
                ),
              ),
              SizedBox(height: screenWidth * 0.08),
              ElevatedButton(
                onPressed: _detectLocation,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  padding: EdgeInsets.symmetric(
                    horizontal: screenWidth * 0.08,
                    vertical: screenWidth * 0.04,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  languageProvider.getLocalizedString('retry'),
                  style: TextStyle(
                    fontSize: screenWidth * 0.035,
                    color: Colors.white,
                  ),
                ),
              ),
              if (_locationPermissionDenied) ...[
                SizedBox(height: screenWidth * 0.03),
                TextButton(
                  onPressed: () {
                    Geolocator.openAppSettings();
                  },
                  child: Text(
                    languageProvider.getLocalizedString('open_settings'),
                    style: TextStyle(
                      fontSize: screenWidth * 0.03,
                      color: Colors.blue,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _getDateFormatLocale(Language language) {
    switch (language) {
      case Language.english:
        return 'en_US';
      case Language.amharic:
        return 'am_ET';
      case Language.afanOromo:
        return 'en_US';
    }
  }

  String _formatDay(DateTime date, LanguageProvider languageProvider) {
    try {
      final localeString = _getDateFormatLocale(languageProvider.currentLanguage);
      return DateFormat('EEE', localeString).format(date);
    } catch (e) {
      return DateFormat('EEE', 'en_US').format(date);
    }
  }

  String _formatDate(DateTime date, LanguageProvider languageProvider) {
    try {
      final localeString = _getDateFormatLocale(languageProvider.currentLanguage);
      return DateFormat('EEE, MMM d', localeString).format(date);
    } catch (e) {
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

    final appBarHeight = screenHeight * 0.24;
    final temperatureFontSize = screenWidth * 0.11;
    final locationFontSize = screenWidth * 0.04;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: isDarkMode ? Colors.grey.shade900 : Colors.grey.shade50,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryGreen),
              ),
              SizedBox(height: screenWidth * 0.04),
              Text(
                languageProvider.getLocalizedString('fetching_weather'),
                style: TextStyle(
                  fontSize: screenWidth * 0.04,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        backgroundColor: isDarkMode ? Colors.grey.shade900 : Colors.grey.shade50,
        body: CustomScrollView(
          slivers: [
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
                  ),
                ),
              ),
            ),
            _buildErrorWidget(context, isDarkMode, languageProvider),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: isDarkMode ? Colors.grey.shade900 : Colors.grey.shade50,
      body: RefreshIndicator(
        onRefresh: _refreshWeather,
        color: AppColors.primaryGreen,
        child: CustomScrollView(
          slivers: [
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
                              SizedBox(
                                height: availableHeight * 0.25,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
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
                                                  _currentWeather?.cityName ??
                                                      languageProvider.getLocalizedString('unknown_location'),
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
                                          _currentWeather != null
                                              ? _getWeatherIcon(_currentWeather!.condition)
                                              : '☀️',
                                          style: TextStyle(
                                            fontSize: screenWidth * 0.055,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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
                                          _currentWeather != null
                                              ? '${_currentWeather!.temperature.round()}'
                                              : '--',
                                          style: TextStyle(
                                            fontSize: temperatureFontSize.clamp(28, 40),
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                            height: 0.8,
                                          ),
                                        ),
                                        if (_currentWeather != null) ...[
                                          SizedBox(width: screenWidth * 0.008),
                                          Transform.translate(
                                            offset: Offset(0, -temperatureFontSize * 0.12),
                                            child: Text(
                                              '.${(_currentWeather!.temperature - _currentWeather!.temperature.truncate()).abs().toStringAsFixed(0)}°C',
                                              style: TextStyle(
                                                fontSize: temperatureFontSize * 0.3,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white.withOpacity(0.95),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    SizedBox(height: screenHeight * 0.002),
                                    Text(
                                      _currentWeather != null
                                          ? languageProvider.getLocalizedString(
                                              _getConditionTextKey(_currentWeather!.condition))
                                          : '--',
                                      style: TextStyle(
                                        fontSize: screenWidth * 0.032,
                                        color: Colors.white.withOpacity(0.9),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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
                                        _currentWeather != null
                                            ? '${_currentWeather!.humidity}%'
                                            : '--',
                                        'humidity',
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
                                        _currentWeather != null
                                            ? '${_currentWeather!.windSpeed.toStringAsFixed(1)} km/h'
                                            : '--',
                                        'wind',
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
                                        _currentWeather != null
                                            ? '${_currentWeather!.pressure} hPa'
                                            : '--',
                                        'pressure',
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

            // Optional subtle progress indicator while refreshing
            if (_isRefreshing)
              SliverToBoxAdapter(
                child: LinearProgressIndicator(
                  backgroundColor: Colors.transparent,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryGreen),
                ),
              ),

            SliverPadding(
              padding: EdgeInsets.only(
                top: screenWidth * 0.025,
                left: screenWidth * 0.02,
                right: screenWidth * 0.02,
                bottom: screenWidth * 0.035,
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (_forecast.isNotEmpty)
                    _buildSection(
                      context,
                      '7_day_forecast',
                      'plan_farming_activities',
                      SizedBox(
                        height: screenHeight * 0.17,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          shrinkWrap: true,
                          itemCount: _forecast.length > 7 ? 7 : _forecast.length,
                          itemBuilder: (context, index) {
                            final weather = _forecast[index];
                            final date = DateTime.now().add(Duration(days: index));
                            return _buildForecastCard(
                              context,
                              date,
                              _getWeatherIcon(weather.condition),
                              _getConditionTextKey(weather.condition),
                              weather.temperature + 2,
                              weather.temperature - 3,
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
                  if (_currentWeather != null)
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
                                        languageProvider.getLocalizedString(
                                          _getDaySummaryKey(_currentWeather!)),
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
                            Text(
                              languageProvider.getLocalizedString(
                                _getFarmingAdvice(_currentWeather!)),
                              style: TextStyle(
                                fontSize: screenWidth * 0.032,
                                color: isDarkMode ? Colors.white70 : Colors.grey.shade800,
                                height: 1.5,
                              ),
                            ),
                            SizedBox(height: screenHeight * 0.012),
                            Column(
                              children: [
                                _buildAdvicePoint(
                                  context,
                                  Icons.agriculture,
                                  _getPlantingAdviceKey(_currentWeather!),
                                  Colors.green,
                                  isDarkMode,
                                  languageProvider,
                                ),
                                SizedBox(height: screenHeight * 0.01),
                                _buildAdvicePoint(
                                  context,
                                  Icons.water_drop,
                                  _getWateringAdviceKey(_currentWeather!),
                                  Colors.blue,
                                  isDarkMode,
                                  languageProvider,
                                ),
                                SizedBox(height: screenHeight * 0.01),
                                _buildAdvicePoint(
                                  context,
                                  Icons.insights,
                                  _getHarvestAdviceKey(_currentWeather!),
                                  Colors.orange,
                                  isDarkMode,
                                  languageProvider,
                                ),
                              ],
                            ),
                            SizedBox(height: screenHeight * 0.015),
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
                                          languageProvider.getLocalizedString(
                                            _getSoilMoistureKey(_currentWeather!)),
                                          style: TextStyle(
                                            fontSize: screenWidth * 0.028,
                                            color: isDarkMode ? Colors.white70 : Colors.grey.shade700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${_currentWeather!.humidity}%',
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
                  if (_currentWeather != null)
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
                            '${_currentWeather!.rainfall?.toStringAsFixed(1) ?? '0'} mm',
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
                            (_currentWeather!.temperature * 0.5).toStringAsFixed(1),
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
                            '${_currentWeather!.windSpeed.toStringAsFixed(1)} km/h',
                            _getSprayingSafetyKey(_currentWeather!),
                            Icons.air,
                            _currentWeather!.windSpeed > 15 ? Colors.red : Colors.green,
                            _currentWeather!.windSpeed > 15 ? Colors.red : Colors.green,
                            isDarkMode,
                            languageProvider,
                          ),
                          _buildFarmerDetailCard(
                            context,
                            'sunlight_hours',
                            '${(12 - (_currentWeather!.clouds / 100 * 6)).toStringAsFixed(1)} hrs',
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
                  if (_currentWeather != null && _shouldShowWarning(_currentWeather!))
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
                                  languageProvider.getLocalizedString(
                                    _getWarningKey(_currentWeather!)),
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
                      Container(
                        height: screenHeight * 0.055,
                        margin: EdgeInsets.symmetric(horizontal: screenWidth * 0.02),
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _savedLocations.isEmpty ? 1 : _savedLocations.length,
                          itemBuilder: (context, index) {
                            if (_savedLocations.isEmpty) {
                              return Padding(
                                padding: EdgeInsets.only(right: screenWidth * 0.015),
                                child: _buildLocationChip(
                                  context,
                                  'add_location',
                                  false,
                                  isDarkMode,
                                  languageProvider,
                                ),
                              );
                            }
                            final location = _savedLocations[index];
                            return Padding(
                              padding: EdgeInsets.only(
                                  right: index < _savedLocations.length - 1 ? screenWidth * 0.015 : 0),
                              child: _buildLocationChip(
                                context,
                                location['key'],
                                _selectedLocation == location['name'],
                                isDarkMode,
                                languageProvider,
                              ),
                            );
                          },
                        ),
                      ),
                      _buildDetectLocationButton(context, isDarkMode, languageProvider),
                    ],
                  ),
                  SizedBox(height: screenHeight * 0.04),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}