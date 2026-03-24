import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class WeatherService {
  final String _baseUrl = 'https://api.openweathermap.org/data/2.5/weather';

  /// Fetches weather data from OpenWeatherMap API for the given coordinates.
  Future<Map<String, dynamic>> getWeather(double lat, double lon) async {
    final apiKey = dotenv.env['OPENWEATHER_API_KEY'];
    if (apiKey == null || apiKey.isEmpty || apiKey.contains('your_')) {
      throw Exception('OpenWeather API key is not configured in .env file.');
    }

    final url = Uri.parse(
      '$_baseUrl?lat=$lat&lon=$lon&appid=$apiKey&units=metric',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception(
        'Failed to fetch weather data: ${response.statusCode} ${response.body}',
      );
    }
  }

  /// Fetches weather data from OpenWeatherMap API for the given city name.
  Future<Map<String, dynamic>> getWeatherByCityName(String cityName) async {
    final apiKey = dotenv.env['OPENWEATHER_API_KEY'];
    if (apiKey == null || apiKey.isEmpty || apiKey.contains('your_')) {
      throw Exception('OpenWeather API key is not configured in .env file.');
    }

    final url = Uri.parse(
      '$_baseUrl?q=${Uri.encodeComponent(cityName)}&appid=$apiKey&units=metric',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception(
        'City not found or failed to fetch weather data.',
      );
    }
  }

  /// Parses the raw API response into a cleaner map.
  Map<String, dynamic> parseWeatherData(Map<String, dynamic> rawData) {
    return {
      'city': rawData['name'] ?? 'Unknown',
      'temperature': rawData['main']['temp']?.toDouble() ?? 0.0,
      'feels_like': rawData['main']['feels_like']?.toDouble() ?? 0.0,
      'humidity': rawData['main']['humidity'] ?? 0,
      'pressure': rawData['main']['pressure'] ?? 0,
      'description':
          rawData['weather'] != null && (rawData['weather'] as List).isNotEmpty
              ? rawData['weather'][0]['description']
              : 'N/A',
      'icon':
          rawData['weather'] != null && (rawData['weather'] as List).isNotEmpty
              ? rawData['weather'][0]['icon']
              : '01d',
      'wind_speed': rawData['wind']['speed']?.toDouble() ?? 0.0,
      'country': rawData['sys']['country'] ?? '',
    };
  }

  /// Fetches 3-hour forecast data from OpenWeatherMap API for the given coordinates.
  Future<List<Map<String, dynamic>>> getForecast(double lat, double lon) async {
    final apiKey = dotenv.env['OPENWEATHER_API_KEY'];
    if (apiKey == null || apiKey.isEmpty || apiKey.contains('your_')) {
      throw Exception('OpenWeather API key is not configured in .env file.');
    }

    final url = Uri.parse(
      'https://api.openweathermap.org/data/2.5/forecast?lat=$lat&lon=$lon&appid=$apiKey&units=metric',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      return parseForecastData(jsonDecode(response.body));
    } else {
      throw Exception(
        'Failed to fetch forecast data: ${response.statusCode}',
      );
    }
  }

  /// Fetches 3-hour forecast data from OpenWeatherMap API for the given city name.
  Future<List<Map<String, dynamic>>> getForecastByCityName(String cityName) async {
    final apiKey = dotenv.env['OPENWEATHER_API_KEY'];
    if (apiKey == null || apiKey.isEmpty || apiKey.contains('your_')) {
      throw Exception('OpenWeather API key is not configured in .env file.');
    }

    final url = Uri.parse(
      'https://api.openweathermap.org/data/2.5/forecast?q=${Uri.encodeComponent(cityName)}&appid=$apiKey&units=metric',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      return parseForecastData(jsonDecode(response.body));
    } else {
      throw Exception(
        'City not found or failed to fetch forecast data.',
      );
    }
  }

  /// Parses the raw forecast API response to get the next 8 intervals (24 hours).
  List<Map<String, dynamic>> parseForecastData(Map<String, dynamic> rawData) {
    final List<dynamic> list = rawData['list'] ?? [];
    // Limit to next 8 items (8 * 3 hours = 24 hours of forecast)
    final forecastItems = list.take(8).toList();

    return forecastItems.map((item) {
      return {
        'time': item['dt_txt'], // e.g., "2023-11-20 18:00:00"
        'temperature': item['main']['temp']?.toDouble() ?? 0.0,
        'icon': item['weather'] != null && (item['weather'] as List).isNotEmpty
            ? item['weather'][0]['icon']
            : '01d',
      };
    }).toList();
  }
}

