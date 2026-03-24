import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class GroqService {
  static const String _baseUrl = 'https://api.groq.com/openai/v1/chat/completions';
  static const String _model = 'llama-3.3-70b-versatile';

  /// Generates an AI summary/explanation of the weather data using Groq API.
  /// Falls back to a local summary if the API call fails.
  Future<String> generateWeatherSummary(
      Map<String, dynamic> weatherData, [List<Map<String, dynamic>>? forecastData]) async {
    final apiKey = dotenv.env['GROQ_API_KEY'];
    if (apiKey == null || apiKey.isEmpty || apiKey.contains('your_')) {
      return _generateLocalSummary(weatherData);
    }

    String forecastContext = '';
    if (forecastData != null && forecastData.isNotEmpty) {
      forecastContext = '\nUpcoming 24-Hour Forecast:\n';
      for (var f in forecastData) {
        forecastContext += '- ${f['time']}: ${f['temperature']}°C\n';
      }
    }

    final prompt = '''
You are an expert, friendly weather assistant. Based on the following current weather data and upcoming forecast, provide an insightful and detailed weather report. 
Please include:
1. A natural, engaging description of the current weather conditions.
2. What it actually feels like outside, referencing both temperature and humidity/wind.
3. An analysis of the upcoming 24-hour forecast (if provided): will it get colder, warmer, or rain?
4. Comprehensive practical suggestions (what to wear, whether to carry an umbrella, outdoor activity suitability, etc.).

Current Weather Data:
- City: ${weatherData['city']}, ${weatherData['country']}
- Temperature: ${weatherData['temperature']}°C
- Feels Like: ${weatherData['feels_like']}°C
- Humidity: ${weatherData['humidity']}%
- Pressure: ${weatherData['pressure']} hPa
- Conditions: ${weatherData['description']}
- Wind Speed: ${weatherData['wind_speed']} m/s
$forecastContext

Respond in a conversational, friendly, and structured tone. Limit to 2-3 short paragraphs to keep it readable on a mobile screen.
''';

    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode({
          'model': _model,
          'messages': [
            {
              'role': 'user',
              'content': prompt,
            }
          ],
          'temperature': 0.7,
          'max_tokens': 600,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices']?[0]?['message']?['content'];
        if (content != null && content.toString().isNotEmpty) {
          return content.toString();
        }
      }
    } catch (e) {
      // Fall through to local summary
    }

    return _generateLocalSummary(weatherData);
  }

  /// Generates a basic weather summary without AI when API is unavailable.
  String _generateLocalSummary(Map<String, dynamic> weatherData) {
    final city = weatherData['city'] ?? 'your area';
    final temp = weatherData['temperature']?.toStringAsFixed(1) ?? '--';
    final feelsLike = weatherData['feels_like']?.toStringAsFixed(1) ?? '--';
    final description = weatherData['description'] ?? 'unknown conditions';
    final humidity = weatherData['humidity'] ?? '--';
    final windSpeed = weatherData['wind_speed']?.toStringAsFixed(1) ?? '--';

    String suggestion;
    final tempVal = (weatherData['temperature'] as num?)?.toDouble() ?? 25.0;
    final desc = description.toString().toLowerCase();

    if (desc.contains('rain') || desc.contains('drizzle')) {
      suggestion = 'Don\'t forget to carry an umbrella! ☔';
    } else if (tempVal > 35) {
      suggestion = 'Stay hydrated and wear light clothing! 🧊';
    } else if (tempVal > 25) {
      suggestion = 'Light and breathable clothing is recommended. 👕';
    } else if (tempVal > 15) {
      suggestion = 'A light jacket might come in handy. 🧥';
    } else {
      suggestion = 'Bundle up warmly before heading out! 🧣';
    }

    return 'Currently in $city, it\'s $temp°C with $description. '
        'It feels like $feelsLike°C with humidity at $humidity% '
        'and wind speeds of $windSpeed m/s. $suggestion\n\n'
        '⚠️ AI-powered insights are temporarily unavailable. '
        'This is a basic summary.';
  }
}
