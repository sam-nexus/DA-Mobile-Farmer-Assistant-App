import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:farmer_assistant/theme/colors.dart';
import 'package:farmer_assistant/providers/language_provider.dart';
import 'package:geolocator/geolocator.dart';
import '../services/weather_service.dart';
import '../services/ai_advice_service.dart';
import '../models/weather.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  final WeatherService _weatherService = WeatherService();
  final AiAdviceService _aiAdviceService = AiAdviceService();

  Weather? _currentWeather;
  List<Weather> _forecast = [];
  String? _aiAdvice;
  bool _isGeneratingAdvice = false;
  String? _farmerAdvice;

  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _errorMessage;
  bool _locationPermissionDenied = false;
  bool _usingCachedData = false;
  String _selectedLocation = 'Current Location';
  final List<Map<String, dynamic>> _savedLocations = [];

  @override
  void initState() {
    super.initState();
    _initializeScreen();
  }

  Future<void> _initializeScreen() async {
    final cachedWeather = await _weatherService.getLastCachedWeather();
    final cachedForecast = await _weatherService.getLastCachedForecast();

    setState(() {
      if (cachedWeather != null) _currentWeather = cachedWeather;
      if (cachedForecast != null) _forecast = cachedForecast;
      _isLoading = _currentWeather == null;
      _usingCachedData = _currentWeather != null;
    });

    if (_currentWeather != null) {
      final language = _getLanguageCode(
        context.read<LanguageProvider>().currentLanguage,
      );
      final locationKey = _currentWeather!.cityName;
      final cachedAdvice = await _aiAdviceService.getCachedAdvice(
        locationKey,
        language,
      );
      if (cachedAdvice != null) {
        setState(() => _aiAdvice = cachedAdvice);
      } else {
        _generateAiAdvice(_currentWeather!, _forecast);
      }
      _updateFarmerAdvice();
    }

    _refreshWeather();
  }

  void _updateFarmerAdvice() {
    if (_currentWeather != null) {
      setState(() {
        _farmerAdvice = WeatherService.getFarmerFriendlyExplanation(
          _currentWeather!,
        );
      });
    }
  }

  Future<void> _refreshWeather() async {
    if (_isRefreshing) return;

    setState(() {
      _isRefreshing = true;
      if (_currentWeather == null) {
        _errorMessage = null;
        _locationPermissionDenied = false;
      }
    });

    bool locationEnabled = await Geolocator.isLocationServiceEnabled();
    LocationPermission permission = await Geolocator.checkPermission();

    if (!locationEnabled ||
        permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (_currentWeather != null) {
        _showCachedDataWarning(locationEnabled, permission);
        setState(() => _isRefreshing = false);
        return;
      } else {
        _handleRefreshError('location_services_disabled');
        return;
      }
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
      );
      await _fetchWeatherData(
        position.latitude,
        position.longitude,
        isRefresh: true,
      );
      setState(() => _usingCachedData = false);
    } catch (e) {
      if (_currentWeather != null) {
        _showCachedDataWarning(true, LocationPermission.always);
        setState(() => _isRefreshing = false);
      } else {
        _handleRefreshError('location_error');
      }
    }
  }

  void _showCachedDataWarning(
    bool locationEnabled,
    LocationPermission permission,
  ) {
    final message = !locationEnabled
        ? 'Location is off. Showing cached weather data. Turn on location for live updates.'
        : permission == LocationPermission.denied
        ? 'Location permission denied. Showing cached data. Grant permission for live weather.'
        : 'No internet connection. Showing cached weather data.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _handleRefreshError(String messageKey, {bool permanent = false}) {
    if (_currentWeather == null) {
      setState(() {
        _errorMessage = messageKey;
        // Also treat location services disabled as a permission-like error
        _locationPermissionDenied =
            permanent || messageKey == 'location_services_disabled';
        _isLoading = false;
        _isRefreshing = false;
      });
    } else {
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
    double lat,
    double lon, {
    bool isRefresh = false,
  }) async {
    try {
      final results = await Future.wait([
        _weatherService.getCurrentWeather(lat, lon),
        _weatherService.getForecast(lat, lon),
      ]);

      final weather = results[0] as Weather;
      final forecast = results[1] as List<Weather>;

      setState(() {
        _currentWeather = weather;
        _forecast = forecast;
        _isLoading = false;
        _isRefreshing = false;
        _errorMessage = null;
        _usingCachedData = false;
      });

      _generateAiAdvice(weather, forecast);
      _updateFarmerAdvice();
    } catch (e) {
      if (isRefresh && _currentWeather != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not refresh weather data. Showing cached.'),
          ),
        );
        setState(() => _isRefreshing = false);
      } else {
        setState(() {
          _errorMessage = 'weather_fetch_error';
          _isLoading = false;
          _isRefreshing = false;
        });
      }
    }
  }

  Future<void> _generateAiAdvice(
    Weather weather,
    List<Weather> forecast,
  ) async {
    if (_isGeneratingAdvice) return;
    setState(() => _isGeneratingAdvice = true);
    final languageProvider = context.read<LanguageProvider>();
    final language = _getLanguageCode(languageProvider.currentLanguage);
    final locationKey = weather.cityName;

    final cached = await _aiAdviceService.getCachedAdvice(
      locationKey,
      language,
    );
    if (cached != null) {
      setState(() {
        _aiAdvice = cached;
        _isGeneratingAdvice = false;
      });
      return;
    }

    try {
      final advice = await _aiAdviceService.generateAdvice(
        weather,
        forecast,
        language,
      );
      await _aiAdviceService.cacheAdvice(locationKey, language, advice);
      setState(() {
        _aiAdvice = advice;
        _isGeneratingAdvice = false;
      });
    } catch (e) {
      final fallback = _aiAdviceService.getFallbackAdvice(weather);
      setState(() {
        _aiAdvice = fallback;
        _isGeneratingAdvice = false;
      });
    }
  }

  String _getLanguageCode(Language language) {
    switch (language) {
      case Language.english:
        return 'en';
      case Language.amharic:
        return 'am';
      case Language.afanOromo:
        return 'om';
    }
  }

  Future<void> _detectLocation() async {
    setState(() => _isLoading = _currentWeather == null);
    await _refreshWeather();
  }

  Future<void> _selectLocation(Map<String, dynamic> location) async {
    setState(() {
      _isLoading = true;
      _selectedLocation = location['name'];
    });
    await _fetchWeatherData(
      location['latitude'],
      location['longitude'],
      isRefresh: false,
    );
  }

  String _getWeatherIcon(String condition) {
    condition = condition.toLowerCase();
    if (condition.contains('sun') || condition.contains('clear')) return '☀️';
    if (condition.contains('cloud') && condition.contains('part')) return '⛅';
    if (condition.contains('cloud')) return '☁️';
    if (condition.contains('rain') && condition.contains('light')) return '🌦️';
    if (condition.contains('rain')) return '🌧️';
    if (condition.contains('thunder') || condition.contains('storm'))
      return '⚡';
    if (condition.contains('fog') || condition.contains('mist')) return '🌫️';
    if (condition.contains('snow')) return '❄️';
    return '☀️';
  }

  String _getConditionTextKey(String condition) {
    condition = condition.toLowerCase();
    if (condition.contains('sun') || condition.contains('clear'))
      return 'sunny';
    if (condition.contains('cloud') && condition.contains('part'))
      return 'partly_cloudy';
    if (condition.contains('cloud')) return 'cloudy';
    if (condition.contains('rain') && condition.contains('light'))
      return 'light_rain';
    if (condition.contains('rain')) return 'rainy';
    if (condition.contains('thunder') || condition.contains('storm'))
      return 'storm';
    if (condition.contains('fog') || condition.contains('mist')) return 'foggy';
    if (condition.contains('snow')) return 'snowy';
    return 'sunny';
  }

  String _getSprayingSafetyKey(Weather weather) {
    return weather.windSpeed > 15
        ? 'not_safe_for_spraying'
        : 'safe_for_spraying';
  }

  String _getWarningKey(Weather weather) {
    if (weather.temperature > 35) return 'heat_warning';
    if (weather.windSpeed > 25) return 'wind_warning';
    if (weather.condition.toLowerCase().contains('storm'))
      return 'storm_warning';
    return '';
  }

  bool _shouldShowWarning(Weather weather) {
    return weather.temperature > 35 ||
        weather.windSpeed > 25 ||
        weather.condition.toLowerCase().contains('storm');
  }

  double _getResponsiveFontSize(BuildContext context, double base) {
    final width = MediaQuery.of(context).size.width;
    if (width < 360) return base * 0.9;
    if (width < 600) return base;
    return base * 1.1;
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
                size: screenWidth * 0.035,
                color: Colors.white.withOpacity(0.9),
              ),
              SizedBox(width: screenWidth * 0.008),
              Flexible(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: screenWidth * 0.032,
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
              fontSize: screenWidth * 0.024,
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
          child: Icon(icon, color: color, size: screenWidth * 0.045),
        ),
        SizedBox(width: screenWidth * 0.02),
        Expanded(
          child: Text(
            languageProvider.getLocalizedString(textKey),
            style: TextStyle(
              fontSize: screenWidth * 0.034,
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
                      fontSize: screenWidth * 0.045,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: screenWidth * 0.003),
                  Text(
                    languageProvider.getLocalizedString(subtitleKey),
                    style: TextStyle(
                      fontSize: screenWidth * 0.03,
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
                    fontSize: screenWidth * 0.03,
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
    final cardWidth = screenWidth * 0.22;
    final cardHeight = screenHeight * 0.15;

    Color getCardColor() {
      final cond = condition.toLowerCase();
      if (cond.contains('sun') || cond.contains('clear')) {
        return isDarkMode
            ? Colors.orange.shade800.withOpacity(0.5)
            : const Color(0xFFFFF3E0);
      } else if (cond.contains('rain')) {
        return isDarkMode
            ? Colors.blue.shade800.withOpacity(0.5)
            : const Color(0xFFE3F2FD);
      } else if (cond.contains('cloud')) {
        return isDarkMode
            ? Colors.grey.shade800.withOpacity(0.5)
            : const Color(0xFFF5F5F5);
      } else {
        return isDarkMode
            ? Colors.grey.shade900.withOpacity(0.5)
            : Colors.white;
      }
    }

    return Container(
      width: cardWidth,
      height: cardHeight,
      margin: EdgeInsets.only(right: screenWidth * 0.015),
      padding: EdgeInsets.all(screenWidth * 0.02),
      decoration: BoxDecoration(
        color: getCardColor(),
        borderRadius: BorderRadius.circular(12),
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
              fontSize: screenWidth * 0.032,
              fontWeight: isToday ? FontWeight.w700 : FontWeight.w600,
              color: isToday
                  ? AppColors.primaryGreen
                  : (isDarkMode ? Colors.grey.shade400 : Colors.grey.shade700),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(condition, style: TextStyle(fontSize: screenWidth * 0.055)),
          Text(
            languageProvider.getLocalizedString(conditionTextKey),
            style: TextStyle(
              fontSize: screenWidth * 0.022,
              color: isDarkMode ? Colors.grey.shade500 : Colors.grey.shade600,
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
                    fontSize: screenWidth * 0.034,
                    fontWeight: FontWeight.w700,
                    color: isDarkMode ? Colors.white : Colors.black,
                  ),
                ),
                TextSpan(
                  text: ' / ',
                  style: TextStyle(
                    fontSize: screenWidth * 0.024,
                    color: Colors.grey.shade400,
                  ),
                ),
                TextSpan(
                  text: '${lowTemp.round()}°',
                  style: TextStyle(
                    fontSize: screenWidth * 0.026,
                    color: isDarkMode
                        ? Colors.grey.shade500
                        : Colors.grey.shade600,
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
        color: isDarkMode
            ? Colors.grey.shade900.withOpacity(0.5)
            : Colors.white,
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
        padding: EdgeInsets.all(screenWidth * 0.025),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: screenWidth * 0.14,
              height: screenWidth * 0.14,
              decoration: BoxDecoration(
                color: bgColor.withOpacity(isDarkMode ? 0.15 : 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: screenWidth * 0.065),
            ),
            SizedBox(height: screenWidth * 0.015),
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
        if (location.containsKey('latitude')) _selectLocation(location);
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: screenWidth * 0.04,
          vertical: screenWidth * 0.018,
        ),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  colors: [AppColors.primaryGreen, AppColors.secondaryGreen],
                )
              : null,
          color: selected
              ? null
              : (isDarkMode ? Colors.grey.shade800 : Colors.grey.shade100),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? AppColors.primaryGreen
                : (isDarkMode ? Colors.grey.shade700 : Colors.grey.shade300),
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
                fontSize: screenWidth * 0.03,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected
                    ? Colors.white
                    : (isDarkMode
                          ? Colors.grey.shade300
                          : Colors.grey.shade700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetectLocationButton(
    BuildContext context,
    bool isDarkMode,
    LanguageProvider languageProvider,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: screenWidth * 0.02,
        vertical: screenWidth * 0.025,
      ),
      child: ElevatedButton.icon(
        onPressed: _detectLocation,
        style: ElevatedButton.styleFrom(
          backgroundColor: isDarkMode
              ? Colors.blue.shade800
              : Colors.blue.shade50,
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
        icon: Icon(Icons.my_location, size: screenWidth * 0.04),
        label: Text(
          languageProvider.getLocalizedString('detect_my_location'),
          style: TextStyle(
            fontSize: screenWidth * 0.034,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildErrorWidget(
    BuildContext context,
    bool isDarkMode,
    LanguageProvider languageProvider,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;
    return SliverFillRemaining(
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(screenWidth * 0.08),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _locationPermissionDenied
                    ? Icons.location_off
                    : Icons.error_outline,
                size: screenWidth * 0.15,
                color: _locationPermissionDenied ? Colors.orange : Colors.red,
              ),
              SizedBox(height: screenWidth * 0.05),
              Text(
                languageProvider.getLocalizedString(
                  _errorMessage ?? 'unknown_error',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: screenWidth * 0.045,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: screenWidth * 0.02),
              Text(
                languageProvider.getLocalizedString('please_try_again'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: screenWidth * 0.038,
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
                    fontSize: screenWidth * 0.038,
                    color: Colors.white,
                  ),
                ),
              ),
              if (_locationPermissionDenied ||
                  _errorMessage == 'location_services_disabled') ...[
                SizedBox(height: screenWidth * 0.03),
                TextButton(
                  onPressed: () => Geolocator.openLocationSettings(),
                  child: Text(
                    languageProvider.getLocalizedString('open_settings'),
                    style: TextStyle(
                      fontSize: screenWidth * 0.034,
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
      final localeString = _getDateFormatLocale(
        languageProvider.currentLanguage,
      );
      return DateFormat('EEE', localeString).format(date);
    } catch (e) {
      return DateFormat('EEE', 'en_US').format(date);
    }
  }

  String _formatDate(DateTime date, LanguageProvider languageProvider) {
    try {
      final localeString = _getDateFormatLocale(
        languageProvider.currentLanguage,
      );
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

    final appBarHeight = screenHeight * 0.28; // increased to avoid overflow
    final temperatureFontSize = screenWidth * 0.12;
    final locationFontSize = screenWidth * 0.045;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: isDarkMode
            ? Colors.grey.shade900
            : Colors.grey.shade50,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColors.primaryGreen,
                ),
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
        backgroundColor: isDarkMode
            ? Colors.grey.shade900
            : Colors.grey.shade50,
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: appBarHeight,
              floating: false,
              pinned: true,
              backgroundColor: Colors.transparent,
              elevation: 0,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  margin: EdgeInsets.all(screenWidth * 0.035),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                    image: DecorationImage(
                      image: AssetImage('assets/images/weather.jpg'),
                      fit: BoxFit.cover,
                      colorFilter: ColorFilter.mode(
                        Colors.black.withOpacity(0.35),
                        BlendMode.darken,
                      ),
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final availableHeight = constraints.maxHeight;
                        final verticalMargin = availableHeight * 0.02;
                        final topPadding = verticalMargin.clamp(4.0, 12.0);
                        final bottomPadding = verticalMargin.clamp(4.0, 12.0);
                        return Container(
                          margin: EdgeInsets.symmetric(
                            horizontal: screenWidth * 0.035,
                            vertical: topPadding,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.location_on,
                                              color: Colors.white.withOpacity(
                                                0.9,
                                              ),
                                              size: locationFontSize * 0.8,
                                            ),
                                            SizedBox(
                                              width: screenWidth * 0.012,
                                            ),
                                            Flexible(
                                              child: Text(
                                                _currentWeather?.cityName ??
                                                    languageProvider
                                                        .getLocalizedString(
                                                          'unknown_location',
                                                        ),
                                                style: TextStyle(
                                                  fontSize: locationFontSize
                                                      .clamp(14, 16),
                                                  fontWeight: FontWeight.bold,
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
                                          _formatDate(
                                            DateTime.now(),
                                            languageProvider,
                                          ),
                                          style: TextStyle(
                                            fontSize: screenWidth * 0.03,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.white.withOpacity(
                                              0.9,
                                            ),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: EdgeInsets.all(
                                      screenWidth * 0.015,
                                    ),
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
                                            ? _getWeatherIcon(
                                                _currentWeather!.condition,
                                              )
                                            : '☀️',
                                        style: TextStyle(
                                          fontSize: screenWidth * 0.06,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Flexible(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.baseline,
                                      textBaseline: TextBaseline.alphabetic,
                                      children: [
                                        Text(
                                          _currentWeather != null
                                              ? _getWeatherIcon(
                                                  _currentWeather!.condition,
                                                )
                                              : '☀️',
                                          style: TextStyle(
                                            fontSize: temperatureFontSize * 0.8,
                                          ),
                                        ),
                                        SizedBox(width: screenWidth * 0.015),
                                        Text(
                                          _currentWeather != null
                                              ? '${_currentWeather!.temperature.round()}'
                                              : '--',
                                          style: TextStyle(
                                            fontSize: temperatureFontSize.clamp(
                                              28,
                                              40,
                                            ),
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                            height: 0.8,
                                          ),
                                        ),
                                        if (_currentWeather != null) ...[
                                          SizedBox(width: screenWidth * 0.008),
                                          Transform.translate(
                                            offset: Offset(
                                              0,
                                              -temperatureFontSize * 0.12,
                                            ),
                                            child: Text(
                                              '.${(_currentWeather!.temperature - _currentWeather!.temperature.truncate()).abs().toStringAsFixed(0)}°C',
                                              style: TextStyle(
                                                fontSize:
                                                    temperatureFontSize * 0.3,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white.withOpacity(
                                                  0.95,
                                                ),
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
                                              _getConditionTextKey(
                                                _currentWeather!.condition,
                                              ),
                                            )
                                          : '--',
                                      style: TextStyle(
                                        fontSize: screenWidth * 0.036,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white.withOpacity(0.9),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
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
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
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
                              SizedBox(height: bottomPadding),
                            ],
                          ),
                        );
                      },
                    ),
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
              expandedHeight: appBarHeight,
              floating: false,
              pinned: true,
              backgroundColor: Colors.transparent,
              elevation: 0,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  margin: EdgeInsets.all(screenWidth * 0.035),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                    image: DecorationImage(
                      image: AssetImage('assets/images/weather.jpg'),
                      fit: BoxFit.cover,
                      colorFilter: ColorFilter.mode(
                        Colors.black.withOpacity(0.35),
                        BlendMode.darken,
                      ),
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final availableHeight = constraints.maxHeight;
                        // Increased vertical margins to create more breathing room
                        final verticalMargin = availableHeight * 0.03;
                        final topPadding = verticalMargin.clamp(8.0, 18.0);
                        final bottomPadding = verticalMargin.clamp(8.0, 18.0);
                        return Container(
                          margin: EdgeInsets.symmetric(
                            horizontal: screenWidth * 0.035,
                            vertical: topPadding,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment
                                .spaceBetween, // Distribute space evenly
                            children: [
                              // Top row: location + date and icon
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.location_on,
                                              color: Colors.white.withOpacity(
                                                0.9,
                                              ),
                                              size: locationFontSize * 0.8,
                                            ),
                                            SizedBox(
                                              width: screenWidth * 0.012,
                                            ),
                                            Flexible(
                                              child: Text(
                                                _currentWeather?.cityName ??
                                                    languageProvider
                                                        .getLocalizedString(
                                                          'unknown_location',
                                                        ),
                                                style: TextStyle(
                                                  fontSize: locationFontSize
                                                      .clamp(14, 16),
                                                  fontWeight: FontWeight.bold,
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
                                          _formatDate(
                                            DateTime.now(),
                                            languageProvider,
                                          ),
                                          style: TextStyle(
                                            fontSize: screenWidth * 0.03,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.white.withOpacity(
                                              0.9,
                                            ),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: EdgeInsets.all(
                                      screenWidth * 0.015,
                                    ),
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
                                            ? _getWeatherIcon(
                                                _currentWeather!.condition,
                                              )
                                            : '☀️',
                                        style: TextStyle(
                                          fontSize: screenWidth * 0.06,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              // Middle: temperature and condition
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(
                                        _currentWeather != null
                                            ? _getWeatherIcon(
                                                _currentWeather!.condition,
                                              )
                                            : '☀️',
                                        style: TextStyle(
                                          fontSize: temperatureFontSize * 0.4,
                                        ),
                                      ),
                                      SizedBox(width: screenWidth * 0.015),
                                      Text(
                                        _currentWeather != null
                                            ? '${_currentWeather!.temperature.round()}'
                                            : '--',
                                        style: TextStyle(
                                          fontSize: temperatureFontSize.clamp(
                                            28,
                                            40,
                                          ),
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                          height: 0.8,
                                        ),
                                      ),
                                      if (_currentWeather != null) ...[
                                        SizedBox(width: screenWidth * 0.008),
                                        Transform.translate(
                                          offset: Offset(
                                            0,
                                            -temperatureFontSize * 0.12,
                                          ),
                                          child: Text(
                                            '.${(_currentWeather!.temperature - _currentWeather!.temperature.truncate()).abs().toStringAsFixed(0)}°C',
                                            style: TextStyle(
                                              fontSize:
                                                  temperatureFontSize * 0.3,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white.withOpacity(
                                                0.95,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  SizedBox(height: screenHeight * 0.006),
                                  Text(
                                    _currentWeather != null
                                        ? languageProvider.getLocalizedString(
                                            _getConditionTextKey(
                                              _currentWeather!.condition,
                                            ),
                                          )
                                        : '--',
                                    style: TextStyle(
                                      fontSize: screenWidth * 0.036,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white.withOpacity(0.9),
                                    ),
                                  ),
                                ],
                              ),
                              // Bottom metrics row
                              Container(
                                constraints: BoxConstraints(
                                  maxWidth: screenWidth * 0.82,
                                ),
                                padding: EdgeInsets.symmetric(
                                  horizontal: screenWidth * 0.015,
                                  vertical: screenHeight * 0.008,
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
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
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
                              SizedBox(height: bottomPadding),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            if (_isRefreshing)
              SliverToBoxAdapter(
                child: LinearProgressIndicator(
                  backgroundColor: Colors.transparent,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppColors.primaryGreen,
                  ),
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
                        height: screenHeight * 0.18,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          shrinkWrap: true,
                          itemCount: _forecast.length > 7
                              ? 7
                              : _forecast.length,
                          itemBuilder: (context, index) {
                            final weather = _forecast[index];
                            final date = DateTime.now().add(
                              Duration(days: index),
                            );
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
                          color: isDarkMode
                              ? Colors.grey.shade900.withOpacity(0.5)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDarkMode
                                ? Colors.grey.shade800
                                : Colors.grey.shade200,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.auto_awesome,
                                      color: AppColors.primaryGreen,
                                      size: screenWidth * 0.045,
                                    ),
                                    SizedBox(width: screenWidth * 0.015),
                                    Text(
                                      'AI Farming Advice',
                                      style: TextStyle(
                                        fontSize: screenWidth * 0.038,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primaryGreen,
                                      ),
                                    ),
                                  ],
                                ),
                                if (!_isGeneratingAdvice)
                                  IconButton(
                                    icon: Icon(
                                      Icons.refresh,
                                      size: screenWidth * 0.04,
                                    ),
                                    onPressed: () => _generateAiAdvice(
                                      _currentWeather!,
                                      _forecast,
                                    ),
                                    tooltip: 'Regenerate advice',
                                  ),
                              ],
                            ),
                            SizedBox(height: screenHeight * 0.015),
                            if (_isGeneratingAdvice)
                              const Center(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(vertical: 20),
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            else if (_aiAdvice != null)
                              Text(
                                _aiAdvice!,
                                style: TextStyle(
                                  fontSize: screenWidth * 0.036,
                                  color: isDarkMode
                                      ? Colors.white70
                                      : Colors.grey.shade800,
                                  height: 1.5,
                                ),
                              )
                            else
                              Text(
                                'Tap refresh to get AI advice.',
                                style: TextStyle(
                                  fontSize: screenWidth * 0.034,
                                  color: Colors.grey,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                          ],
                        ),
                      ),
                      languageProvider,
                    ),
                  SizedBox(height: screenHeight * 0.02),
                  if (_currentWeather != null && _farmerAdvice != null)
                    Container(
                      margin: EdgeInsets.symmetric(
                        horizontal: screenWidth * 0.02,
                      ),
                      padding: EdgeInsets.all(screenWidth * 0.03),
                      decoration: BoxDecoration(
                        color: isDarkMode
                            ? Colors.green.shade900.withOpacity(0.3)
                            : Colors.green.shade50,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDarkMode
                              ? Colors.green.shade800
                              : Colors.green.shade200,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.wb_sunny,
                                color: Colors.orange,
                                size: screenWidth * 0.045,
                              ),
                              SizedBox(width: screenWidth * 0.01),
                              Text(
                                'Farmer\'s Advice',
                                style: TextStyle(
                                  fontSize: screenWidth * 0.038,
                                  fontWeight: FontWeight.bold,
                                  color: isDarkMode
                                      ? Colors.white
                                      : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: screenHeight * 0.01),
                          Text(
                            _farmerAdvice!,
                            style: TextStyle(
                              fontSize: screenWidth * 0.034,
                              color: isDarkMode
                                  ? Colors.white70
                                  : Colors.grey.shade800,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  SizedBox(height: screenHeight * 0.02),
                  if (_currentWeather != null)
                    _buildSection(
                      context,
                      'farm_weather_details',
                      'essential_farming_info',
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        childAspectRatio: 1.25,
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
                            (_currentWeather!.temperature * 0.5)
                                .toStringAsFixed(1),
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
                            _currentWeather!.windSpeed > 15
                                ? Colors.red
                                : Colors.green,
                            _currentWeather!.windSpeed > 15
                                ? Colors.red
                                : Colors.green,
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
                  if (_currentWeather != null &&
                      _shouldShowWarning(_currentWeather!))
                    Container(
                      margin: EdgeInsets.symmetric(
                        horizontal: screenWidth * 0.02,
                      ),
                      padding: EdgeInsets.all(screenWidth * 0.03),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.orange.shade50,
                            Colors.orange.shade100.withOpacity(0.7),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(screenWidth * 0.018),
                            decoration: const BoxDecoration(
                              color: Colors.orange,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.notifications_active,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: screenWidth * 0.02),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  languageProvider.getLocalizedString(
                                    'farming_alert',
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  languageProvider.getLocalizedString(
                                    _getWarningKey(_currentWeather!),
                                  ),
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
                        padding: EdgeInsets.symmetric(
                          horizontal: screenWidth * 0.02,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              languageProvider.getLocalizedString(
                                'select_location',
                              ),
                              style: TextStyle(
                                fontSize: screenWidth * 0.045,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: screenWidth * 0.003),
                            Text(
                              languageProvider.getLocalizedString(
                                'choose_farming_region',
                              ),
                              style: TextStyle(
                                fontSize: screenWidth * 0.03,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: screenWidth * 0.025),
                      Container(
                        height: screenHeight * 0.055,
                        margin: EdgeInsets.symmetric(
                          horizontal: screenWidth * 0.02,
                        ),
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _savedLocations.isEmpty
                              ? 1
                              : _savedLocations.length,
                          itemBuilder: (context, index) {
                            if (_savedLocations.isEmpty) {
                              return Padding(
                                padding: EdgeInsets.only(
                                  right: screenWidth * 0.015,
                                ),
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
                                right: index < _savedLocations.length - 1
                                    ? screenWidth * 0.015
                                    : 0,
                              ),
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
                      _buildDetectLocationButton(
                        context,
                        isDarkMode,
                        languageProvider,
                      ),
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
