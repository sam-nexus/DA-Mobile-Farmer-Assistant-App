class Weather {
  final String cityName;
  final double temperature;
  final double feelsLike;
  final String condition;
  final String icon;
  final int humidity;
  final double windSpeed;
  final int pressure;
  final double? rainfall;
  final int clouds;
  final DateTime timestamp;

  Weather({
    required this.cityName,
    required this.temperature,
    required this.feelsLike,
    required this.condition,
    required this.icon,
    required this.humidity,
    required this.windSpeed,
    required this.pressure,
    this.rainfall,
    required this.clouds,
    required this.timestamp,
  });

  factory Weather.fromJson(Map<String, dynamic> json) {
    // Handle different API response structures
    final main = json['main'] ?? {};
    final weather = json['weather'] != null && json['weather'].isNotEmpty
        ? json['weather'][0]
        : {};
    final wind = json['wind'] ?? {};
    final clouds = json['clouds'] ?? {};
    final rain = json['rain'] ?? {};

    return Weather(
      cityName: json['name'] ?? 'Unknown',
      temperature: (main['temp'] ?? 0).toDouble(),
      feelsLike: (main['feels_like'] ?? 0).toDouble(),
      condition: weather['description'] ?? 'clear',
      icon: weather['icon'] ?? '01d',
      humidity: main['humidity'] ?? 0,
      windSpeed: (wind['speed'] ?? 0).toDouble(),
      pressure: main['pressure'] ?? 0,
      rainfall: rain['1h'] != null ? (rain['1h'] as num).toDouble() : null,
      clouds: clouds['all'] ?? 0,
      timestamp: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': cityName,
      'main': {
        'temp': temperature,
        'feels_like': feelsLike,
        'humidity': humidity,
        'pressure': pressure,
      },
      'weather': [
        {
          'description': condition,
          'icon': icon,
        }
      ],
      'wind': {
        'speed': windSpeed,
      },
      'clouds': {
        'all': clouds,
      },
      'rain': rainfall != null ? {'1h': rainfall} : {},
    };
  }
}