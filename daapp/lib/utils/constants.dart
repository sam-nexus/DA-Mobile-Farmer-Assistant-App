class AppConstants {
  // API Endpoints (Mock)
  static const String apiBaseUrl = 'https://api.farmer-assistant.com';
  
  // App Settings
  static const String appName = 'AI Farmer Assistant';
  static const String appVersion = '1.0.0';
  static const String supportEmail = 'support@farmerassistant.com';
  static const String supportPhone = '+251 123 456 789';
  
  // Localization
  static const List<String> supportedLanguages = [
    'English',
    'Amharic',
    'Afan Oromo',
    'Tigrinya',
    'Somali',
  ];
  
  static const List<String> regions = [
    'Addis Ababa',
    'Oromia',
    'Amhara',
    'Tigray',
    'SNNPR',
    'Somali',
    'Afar',
    'Benishangul-Gumuz',
    'Gambela',
    'Harari',
    'Dire Dawa',
  ];
  
  static const List<String> crops = [
    'Maize',
    'Wheat',
    'Teff',
    'Barley',
    'Sorghum',
    'Millet',
    'Rice',
    'Beans',
    'Peas',
    'Lentils',
    'Chickpeas',
  ];
  
  static const Map<String, String> cropEmojis = {
    'Maize': '🌽',
    'Wheat': '🌾',
    'Teff': '🟫',
    'Barley': '🌾',
    'Sorghum': '🌾',
    'Millet': '🌾',
    'Rice': '🍚',
    'Beans': '🫘',
    'Peas': '🟢',
    'Lentils': '🟤',
    'Chickpeas': '🟤',
  };
}