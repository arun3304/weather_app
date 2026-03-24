import 'package:flutter/material.dart';
import '../services/location_service.dart';
import '../services/weather_service.dart';
import '../services/groq_service.dart';
import 'package:flutter_animate/flutter_animate.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final LocationService _locationService = LocationService();
  final WeatherService _weatherService = WeatherService();
  final GroqService _groqService = GroqService();

  bool _isLoading = true;
  String _errorMessage = '';
  Map<String, dynamic> _weatherData = {};
  List<Map<String, dynamic>> _forecastData = [];
  String _aiSummary = '';
  String _cityName = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchWeatherByLocation();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Fetch weather using GPS location.
  Future<void> _fetchWeatherByLocation() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    try {
      final position = await _locationService.getCurrentLocation();
      await _fetchWeatherByCoords(position.latitude, position.longitude);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  /// Fetch weather by city name input.
  Future<void> _fetchWeatherByCity(String city) async {
    if (city.trim().isEmpty) return;
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    try {
      final rawData = await _weatherService.getWeatherByCityName(city.trim());
      final forecast = await _weatherService.getForecastByCityName(city.trim());
      final parsed = _weatherService.parseWeatherData(rawData);
      final summary = await _groqService.generateWeatherSummary(parsed, forecast);

      setState(() {
        _weatherData = parsed;
        _forecastData = forecast;
        _aiSummary = summary;
        _cityName = '${parsed['city']}, ${parsed['country']}';
        _isLoading = false;
        _errorMessage = '';
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  /// Core method: fetch weather data from coordinates, then get AI summary.
  Future<void> _fetchWeatherByCoords(double lat, double lon) async {
    try {
      final rawData = await _weatherService.getWeather(lat, lon);
      final forecast = await _weatherService.getForecast(lat, lon);
      final parsed = _weatherService.parseWeatherData(rawData);
      final summary = await _groqService.generateWeatherSummary(parsed, forecast);

      setState(() {
        _weatherData = parsed;
        _forecastData = forecast;
        _aiSummary = summary;
        _cityName = '${parsed['city']}, ${parsed['country']}';
        _isLoading = false;
        _errorMessage = '';
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  String _getWeatherIcon(String description) {
    final desc = description.toLowerCase();
    if (desc.contains('clear')) return '☀️';
    if (desc.contains('cloud')) return '☁️';
    if (desc.contains('rain') || desc.contains('drizzle')) return '🌧️';
    if (desc.contains('thunder')) return '⛈️';
    if (desc.contains('snow')) return '❄️';
    if (desc.contains('mist') || desc.contains('fog') || desc.contains('haze')) {
      return '🌫️';
    }
    return '🌤️';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1A1A2E),
              Color(0xFF16213E),
              Color(0xFF0F3460),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Search bar
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(25),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: Colors.white.withAlpha(38),
                          ),
                        ),
                        child: TextField(
                          controller: _searchController,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'Search city...',
                            hintStyle: TextStyle(
                              color: Colors.white.withAlpha(128),
                            ),
                            prefixIcon: Icon(
                              Icons.search,
                              color: Colors.white.withAlpha(128),
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
                          ),
                          onSubmitted: _fetchWeatherByCity,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // GPS button
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFE94560),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: IconButton(
                        onPressed: _fetchWeatherByLocation,
                        icon: const Icon(
                          Icons.my_location,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ).animate().fade(duration: 500.ms).slideY(begin: -0.2, curve: Curves.easeOut),
              ),
              // Main content
              Expanded(
                child: _isLoading
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const CircularProgressIndicator(
                              color: Color(0xFFE94560),
                            ).animate(onPlay: (controller) => controller.repeat()).shimmer(duration: 1200.ms),
                            const SizedBox(height: 20),
                            const Text(
                              'Fetching weather & AI insights...',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                              ),
                            ).animate().fade(duration: 600.ms).slideY(begin: 0.2),
                          ],
                        ),
                      )
                    : _errorMessage.isNotEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: Color(0xFFE94560),
                                    size: 60,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    _errorMessage,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  ElevatedButton.icon(
                                    onPressed: _fetchWeatherByLocation,
                                    icon: const Icon(Icons.refresh),
                                    label: const Text('Retry'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          const Color(0xFFE94560),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(20),
                                      ),
                                    ),
                                  ),
                                ],
                              ).animate().fade(duration: 400.ms).scale(curve: Curves.easeOutBack),
                            ),
                          )
                        : _buildWeatherContent(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWeatherContent() {
    final emoji = _getWeatherIcon(_weatherData['description'] ?? '');
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const SizedBox(height: 10),
          // City name
          Text(
            _cityName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ).animate().fade(duration: 600.ms).slideY(begin: 0.2, curve: Curves.easeOut),
          const SizedBox(height: 6),
          // Weather description
          Text(
            (_weatherData['description'] ?? '').toString().toUpperCase(),
            style: TextStyle(
              color: Colors.white.withAlpha(179),
              fontSize: 14,
              letterSpacing: 2,
            ),
          ).animate().fade(duration: 600.ms, delay: 100.ms).slideY(begin: 0.2, curve: Curves.easeOut),
          const SizedBox(height: 30),
          // Temperature hero
          Text(
            emoji,
            style: const TextStyle(fontSize: 80),
          )
              .animate(onPlay: (controller) => controller.repeat(reverse: true))
              .moveY(begin: -5, end: 5, duration: 2000.ms, curve: Curves.easeInOut)
              .animate()
              .fade(duration: 800.ms)
              .scale(curve: Curves.easeOutBack),
          const SizedBox(height: 10),
          Text(
            '${_weatherData['temperature']?.toStringAsFixed(1) ?? '--'}°C',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 64,
              fontWeight: FontWeight.w200,
            ),
          ).animate().fade(duration: 800.ms, delay: 200.ms).scale(curve: Curves.easeOut),
          Text(
            'Feels like ${_weatherData['feels_like']?.toStringAsFixed(1) ?? '--'}°C',
            style: TextStyle(
              color: Colors.white.withAlpha(179),
              fontSize: 16,
            ),
          ).animate().fade(duration: 800.ms, delay: 300.ms),
          const SizedBox(height: 30),
          // Weather details grid
          Row(
            children: [
              _buildDetailCard(
                Icons.water_drop,
                'Humidity',
                '${_weatherData['humidity'] ?? '--'}%',
              ).animate().fade(duration: 500.ms, delay: 400.ms).slideY(begin: 0.2),
              const SizedBox(width: 12),
              _buildDetailCard(
                Icons.air,
                'Wind',
                '${_weatherData['wind_speed']?.toStringAsFixed(1) ?? '--'} m/s',
              ).animate().fade(duration: 500.ms, delay: 500.ms).slideY(begin: 0.2),
              const SizedBox(width: 12),
              _buildDetailCard(
                Icons.speed,
                'Pressure',
                '${_weatherData['pressure'] ?? '--'} hPa',
              ).animate().fade(duration: 500.ms, delay: 600.ms).slideY(begin: 0.2),
            ],
          ),
          const SizedBox(height: 24),
          // Forecast List
          if (_forecastData.isNotEmpty) ...[
            _buildForecastList(),
            const SizedBox(height: 24),
          ],
          // AI Summary Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF533483), Color(0xFFE94560)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFE94560).withAlpha(77),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome, color: Colors.white, size: 22),
                    SizedBox(width: 8),
                    Text(
                      'AI Weather Insight',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  _aiSummary,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.5,
                  ),
                ).animate().fade(duration: 800.ms, delay: 300.ms),
              ],
            ),
          ).animate().fade(duration: 600.ms, delay: 700.ms).scale(curve: Curves.easeOutBack, begin: const Offset(0.9, 0.9)),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildDetailCard(IconData icon, String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(20),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withAlpha(25)),
        ),
        child: Column(
          children: [
            Icon(icon, color: const Color(0xFFE94560), size: 28),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withAlpha(153),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForecastList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '24-Hour Forecast',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ).animate().fade(duration: 500.ms, delay: 600.ms).slideX(begin: -0.2),
        const SizedBox(height: 12),
        SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _forecastData.length,
            itemBuilder: (context, index) {
              final item = _forecastData[index];
              final timeStr = item['time'].toString();
              // Extract just the requested hour like '18:00'
              final timeTokens = timeStr.split(' ');
              final hourText = timeTokens.length > 1
                  ? timeTokens[1].substring(0, 5)
                  : '--:--';

              return _buildForecastCard(
                hourText,
                _getWeatherIcon(item['icon'] ?? ''),
                '${item['temperature']?.toStringAsFixed(1) ?? '--'}°',
              ).animate().fade(
                duration: 400.ms,
                delay: Duration(milliseconds: 600 + (index * 100)),
              ).slideY(begin: 0.2);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildForecastCard(String time, String emoji, String temp) {
    return Container(
      width: 80,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withAlpha(25)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Text(
            time,
            style: TextStyle(
              color: Colors.white.withAlpha(179),
              fontSize: 14,
            ),
          ),
          Text(
            emoji,
            style: const TextStyle(fontSize: 28),
          ),
          Text(
            temp,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
