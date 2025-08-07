import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../widgets/weather_screen_clipper.dart';

// --- DATA MODELS (Updated) ---
class WeatherData {
  final String city;
  final double temperature;
  final String condition;
  final String icon;
  final int sunrise;
  final int sunset;
  final double windSpeed;
  final int humidity;

  WeatherData({
    required this.city,
    required this.temperature,
    required this.condition,
    required this.icon,
    required this.sunrise,
    required this.sunset,
    required this.windSpeed,
    required this.humidity,
  });

  factory WeatherData.fromJson(Map<String, dynamic> json) {
    return WeatherData(
      city: json['name'],
      temperature: (json['main']['temp'] as num).toDouble(),
      condition: json['weather'][0]['description'],
      icon: json['weather'][0]['icon'],
      sunrise: json['sys']['sunrise'],
      sunset: json['sys']['sunset'],
      windSpeed: (json['wind']['speed'] as num).toDouble(),
      humidity: json['main']['humidity'] as int,
    );
  }

  bool isDayTime() {
    final currentTime = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
    return currentTime > sunrise && currentTime < sunset;
  }
}

class ForecastData {
  final DateTime date;
  final double temperature;
  final String icon;

  ForecastData({required this.date, required this.temperature, required this.icon});

  factory ForecastData.fromJson(Map<String, dynamic> json) {
    return ForecastData(
      date: DateTime.fromMillisecondsSinceEpoch(json['dt'] * 1000),
      temperature: (json['main']['temp'] as num).toDouble(),
      icon: json['weather'][0]['icon'],
    );
  }
}

// --- API SERVICE (Updated with Search) ---
class WeatherService {
  static const String apiKey = 'a91069aa71c90fce7b8a59c81215d7fb';
  static const String baseUrl = 'https://api.openweathermap.org/data/2.5';

  Future<Map<String, dynamic>> _fetchWeatherAndForecast(String urlPart) async {
    final weatherUrl = Uri.parse('$baseUrl/weather?$urlPart&appid=$apiKey&units=metric');
    final forecastUrl = Uri.parse('$baseUrl/forecast?$urlPart&appid=$apiKey&units=metric');

    final weatherResponse = await http.get(weatherUrl);
    final forecastResponse = await http.get(forecastUrl);

    if (weatherResponse.statusCode == 200 && forecastResponse.statusCode == 200) {
      final weatherData = WeatherData.fromJson(jsonDecode(weatherResponse.body));
      final forecastList = (jsonDecode(forecastResponse.body)['list'] as List)
          .where((item) => item['dt_txt'].contains('12:00:00'))
          .map((json) => ForecastData.fromJson(json))
          .toList();
      return {'weather': weatherData, 'forecast': forecastList};
    } else {
      throw Exception('Failed to load weather data. City may not be found.');
    }
  }

  Future<Map<String, dynamic>> getWeatherByLocation(double lat, double lon) async {
    return _fetchWeatherAndForecast('lat=$lat&lon=$lon');
  }

  Future<Map<String, dynamic>> getWeatherByCity(String city) async {
    return _fetchWeatherAndForecast('q=$city');
  }
}

// --- MAIN HOME SCREEN WIDGET ---
class WeatherHomeScreen extends StatefulWidget {
  const WeatherHomeScreen({super.key});

  @override
  _WeatherHomeScreenState createState() => _WeatherHomeScreenState();
}

class _WeatherHomeScreenState extends State<WeatherHomeScreen> with TickerProviderStateMixin {
  WeatherData? _currentWeather;
  List<ForecastData>? _forecast;
  bool _isLoading = true;
  String? _errorMessage;
  bool _showDetails = false;
  bool _isSearching = false;

  late AnimationController _animationController;
  final TextEditingController _searchController = TextEditingController();

  // For parallax effect
  double _gyroX = 0.0, _gyroY = 0.0;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(vsync: this, duration: const Duration(seconds: 20))..repeat();

    // Listen to device motion for the parallax effect
    accelerometerEvents.listen((AccelerometerEvent event) {
      if (mounted) {
        setState(() {
          // Using a LERP for smoother motion
          _gyroX = ui.lerpDouble(_gyroX, event.y, 0.1)!;
          _gyroY = ui.lerpDouble(_gyroY, event.x, 0.1)!;
        });
      }
    });

    _fetchWeatherDataByLocation();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchWeatherData(Future<Map<String, dynamic>> Function() fetcher) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data = await fetcher();
      setState(() {
        _currentWeather = data['weather'];
        _forecast = data['forecast'];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _fetchWeatherDataByLocation() async {
    try {
      Position position = await _determinePosition();
      await _fetchWeatherData(() => WeatherService().getWeatherByLocation(position.latitude, position.longitude));
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  void _fetchWeatherDataByCity(String city) async {
    if (city.isEmpty) return;
    await _fetchWeatherData(() => WeatherService().getWeatherByCity(city));
  }

  // --- UI BUILD METHODS ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfffdfaf5),
      body: GestureDetector(
        onTap: () {
          if (_isSearching) {
            setState(() => _isSearching = false);
            FocusScope.of(context).unfocus();
          } else if (!_isLoading && _errorMessage == null) {
            HapticFeedback.lightImpact();
            setState(() => _showDetails = !_showDetails);
          }
        },
        child: Stack(
          children: [
            if (_currentWeather != null)
              CustomPaint(
                size: Size.infinite,
                painter: LivingWatercolorPainter(
                  animation: _animationController,
                  weatherType: _getWatercolorStyle(_currentWeather!)['weatherType'],
                  weatherColors: _getWatercolorStyle(_currentWeather!)['colors'],
                ),
              ),

            if (_currentWeather != null) _buildParallaxUI(),

            if (_isLoading) const Center(child: CircularProgressIndicator(color: Colors.black54)),
            if (_errorMessage != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.kalam(color: Colors.red[800], fontSize: 18)
                  ),
                ),
              ),

            _buildDetailsOverlay(),
            _buildSearchOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildParallaxUI() {
    final xOffset = _gyroX * 8; // Reduced intensity for a more subtle effect
    final yOffset = _gyroY * 8;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: _isSearching
          ? const SizedBox.shrink()
          : Transform.translate(
        offset: Offset(xOffset, yOffset),
        child: _buildInkUI(),
      ),
    );
  }

  // ### MODIFIED WIDGET TO FIX THE OVERFLOW ###
  Widget _buildInkUI() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _currentWeather!.city,
                        style: GoogleFonts.kalam(fontSize: 34, fontWeight: FontWeight.bold, color: Colors.black.withOpacity(0.75)),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        softWrap: false,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${_currentWeather!.temperature.toStringAsFixed(0)}°',
                        style: GoogleFonts.kalam(fontSize: 72, height: 1.1, color: Colors.black.withOpacity(0.8)),
                      ),
                      Text(
                        _currentWeather!.condition.capitalize(),
                        style: GoogleFonts.kalam(fontSize: 22, color: Colors.black.withOpacity(0.6)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 10,),
            // The IconButton is no longer pushed off-screen.
            IconButton(
              padding: const EdgeInsets.all(12),
              icon: Icon(Icons.search, color: Colors.black.withOpacity(0.6), size: 28),
              onPressed: () {
                HapticFeedback.lightImpact();
                setState(() => _isSearching = true);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailsOverlay() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: child),
      child: !_showDetails
          ? const SizedBox.shrink()
          : ClipRRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                border: Border.all(color: Colors.white.withOpacity(0.2))
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(30.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Details", style: GoogleFonts.kalam(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black.withOpacity(0.7))),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildInfoColumn(Icons.air, '${_currentWeather!.windSpeed} m/s', 'Wind'),
                        _buildInfoColumn(Icons.water_drop_outlined, '${_currentWeather!.humidity}%', 'Humidity'),
                      ],
                    ),
                    const Divider(color: Colors.black26, height: 40),
                    Text("5-Day Forecast", style: GoogleFonts.kalam(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black.withOpacity(0.7))),
                    const SizedBox(height: 15),
                    Expanded(child: _buildForecastList()),
                    Center(child: Text("Tap anywhere to close", style: GoogleFonts.kalam(fontSize: 16, color: Colors.black.withOpacity(0.5)))),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchOverlay() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: !_isSearching
          ? const SizedBox.shrink()
          : Container(
        color: Colors.black.withOpacity(0.3),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: TextField(
              controller: _searchController,
              autofocus: true,
              style: GoogleFonts.kalam(color: Colors.white, fontSize: 24),
              decoration: InputDecoration(
                hintText: "Search for a city...",
                hintStyle: GoogleFonts.kalam(color: Colors.white70, fontSize: 24),
                border: InputBorder.none,
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear, color: Colors.white),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    setState(() => _isSearching = false);
                  },
                ),
              ),
              onSubmitted: (value) {
                _fetchWeatherDataByCity(value);
                _searchController.clear();
                setState(() => _isSearching = false);
                FocusScope.of(context).unfocus();
              },
            ),
          ),
        ),
      ),
    );
  }

  // --- HELPER WIDGETS & METHODS ---

  ListView _buildForecastList() {
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: _forecast?.length ?? 0,
      itemBuilder: (context, index) {
        final forecast = _forecast![index];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10.0),
          child: Row(children: [
            Expanded(flex: 3, child: Text(DateFormat('EEEE').format(forecast.date), style: GoogleFonts.kalam(fontSize: 20, color: Colors.black.withOpacity(0.7)))),
            Icon(_getWeatherIcon(forecast.icon), color: Colors.black.withOpacity(0.6), size: 28),
            const SizedBox(width: 15),
            Expanded(flex: 1, child: Text('${forecast.temperature.toStringAsFixed(0)}°', textAlign: TextAlign.right, style: GoogleFonts.kalam(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black.withOpacity(0.8)))),
          ]),
        );
      },
    );
  }

  Widget _buildInfoColumn(IconData icon, String value, String label) => Column(children: [
    Icon(icon, color: Colors.black.withOpacity(0.6)), const SizedBox(height: 8),
    Text(value, style: GoogleFonts.kalam(fontSize: 18, color: Colors.black.withOpacity(0.8), fontWeight: FontWeight.bold)),
    Text(label, style: GoogleFonts.kalam(fontSize: 14, color: Colors.black.withOpacity(0.6)))]);

  Map<String, dynamic> _getWatercolorStyle(WeatherData weather) {
    final isDay = weather.isDayTime();
    final icon = weather.icon;
    if (icon.contains('01')) return {'weatherType': 'sunny', 'colors': isDay ? [const Color(0xfff8eec9), const Color(0xffa7c8e8), const Color(0xfff5d491)] : [const Color(0xff1e2a4d), const Color(0xff3c4a6d)]};
    if (icon.contains('09') || icon.contains('10') || icon.contains('11')) return {'weatherType': 'rainy', 'colors': isDay ? [const Color(0xffa3b1c6), const Color(0xffd4d9e1), const Color(0xff8b9aaf)] : [const Color(0xff2d3a4b), const Color(0xff5e6a7b)]};
    return {'weatherType': 'cloudy', 'colors': isDay ? [const Color(0xffd4d9e1), const Color(0xffc2c8d1), const Color(0xffeef2f5)] : [const Color(0xff4a5462), const Color(0xff8e98a5)]};
  }

  Future<Position> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return Future.error('Location services are disabled.');
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return Future.error('Location permissions are denied');
    }
    if (permission == LocationPermission.deniedForever) return Future.error('Location permissions are permanently denied.');
    return await Geolocator.getCurrentPosition();
  }

  IconData _getWeatherIcon(String iconCode) {
    switch (iconCode) {
      case '01d': return Icons.wb_sunny_outlined;
      case '01n': return Icons.nightlight_round_outlined;
      case '02d': case '03d': case '04d': return Icons.cloud_outlined;
      case '02n': case '03n': case '04n': return Icons.cloud_outlined;
      case '09d': case '09n': return Icons.grain_outlined;
      case '10d': case '10n': return Icons.water_drop_outlined;
      case '11d': case '11n': return Icons.flash_on_outlined;
      case '13d': case '13n': return Icons.ac_unit_outlined;
      case '50d': case '50n': return Icons.foggy;
      default: return Icons.cloud_outlined;
    }
  }
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return "";
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}
