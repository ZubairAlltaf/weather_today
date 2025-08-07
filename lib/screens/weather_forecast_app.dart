import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';


class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Weather Forecast',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const WeatherHomePage(),
    );
  }
}

// Weather data models
class WeatherData {
  final String city;
  final double temperature;
  final String condition;
  final double windSpeed;
  final int humidity;
  final String icon;

  WeatherData({
    required this.city,
    required this.temperature,
    required this.condition,
    required this.windSpeed,
    required this.humidity,
    required this.icon,
  });

  factory WeatherData.fromJson(Map<String, dynamic> json, String city) {
    return WeatherData(
      city: city,
      temperature: (json['main']['temp'] as num).toDouble(),
      condition: json['weather'][0]['description'],
      windSpeed: (json['wind']['speed'] as num).toDouble(),
      humidity: json['main']['humidity'] as int,
      icon: json['weather'][0]['icon'],
    );
  }
}

class ForecastData {
  final DateTime date;
  final double temperature;
  final String condition;
  final String icon;

  ForecastData({
    required this.date,
    required this.temperature,
    required this.condition,
    required this.icon,
  });

  factory ForecastData.fromJson(Map<String, dynamic> json) {
    return ForecastData(
      date: DateTime.fromMillisecondsSinceEpoch(json['dt'] * 1000),
      temperature: (json['main']['temp'] as num).toDouble(),
      condition: json['weather'][0]['description'],
      icon: json['weather'][0]['icon'],
    );
  }
}

// Weather API service
class WeatherService {
  static const String apiKey = 'YOUR_API_KEY_HERE'; // Replace with your OpenWeatherMap API key
  static const String baseUrl = 'https://api.openweathermap.org/data/2.5';

  Future<WeatherData> getCurrentWeather(String city) async {
    final url = Uri.parse('$baseUrl/weather?q=$city&appid=$apiKey&units=metric');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      return WeatherData.fromJson(jsonDecode(response.body), city);
    } else {
      throw Exception('Failed to load weather data');
    }
  }

  Future<List<ForecastData>> getFiveDayForecast(String city) async {
    final url = Uri.parse('$baseUrl/forecast?q=$city&appid=$apiKey&units=metric');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List<dynamic> list = data['list'];
      return list
          .where((item) => item['dt_txt'].contains('12:00:00')) // Get daily noon forecast
          .map((json) => ForecastData.fromJson(json))
          .toList();
    } else {
      throw Exception('Failed to load forecast data');
    }
  }
}

// Main weather page
class WeatherHomePage extends StatefulWidget {
  const WeatherHomePage({super.key});

  @override
  _WeatherHomePageState createState() => _WeatherHomePageState();
}

class _WeatherHomePageState extends State<WeatherHomePage> {
  final WeatherService _weatherService = WeatherService();
  final TextEditingController _cityController = TextEditingController();
  WeatherData? _currentWeather;
  List<ForecastData>? _forecast;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchWeather('London'); // Default city
  }

  Future<void> _fetchWeather(String city) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final weather = await _weatherService.getCurrentWeather(city);
      final forecast = await _weatherService.getFiveDayForecast(city);
      setState(() {
        _currentWeather = weather;
        _forecast = forecast;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error fetching weather data: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Weather Forecast'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // City input
            TextField(
              controller: _cityController,
              decoration: InputDecoration(
                labelText: 'Enter city',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () {
                    if (_cityController.text.isNotEmpty) {
                      _fetchWeather(_cityController.text);
                    }
                  },
                ),
              ),
              onSubmitted: (value) {
                if (value.isNotEmpty) {
                  _fetchWeather(value);
                }
              },
            ),
            const SizedBox(height: 20),
            // Loading indicator or error message
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_errorMessage != null)
              Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              )
            else if (_currentWeather != null)
                Column(
                  children: [
                    // Current weather
                    Card(
                      elevation: 4,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            Text(
                              _currentWeather!.city,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Image.network(
                              'http://openweathermap.org/img/wn/${_currentWeather!.icon}@2x.png',
                              width: 80,
                              height: 80,
                            ),
                            Text(
                              '${_currentWeather!.temperature.toStringAsFixed(1)}°C',
                              style: const TextStyle(fontSize: 32),
                            ),
                            Text(
                              _currentWeather!.condition.capitalize(),
                              style: const TextStyle(fontSize: 18),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('Wind: ${_currentWeather!.windSpeed} m/s'),
                                const SizedBox(width: 20),
                                Text('Humidity: ${_currentWeather!.humidity}%'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    // 5-day forecast
                    const Text(
                      '5-Day Forecast',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 120,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _forecast?.length ?? 0,
                        itemBuilder: (context, index) {
                          final forecast = _forecast![index];
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Column(
                                children: [
                                  Text(
                                    DateFormat('EEE').format(forecast.date),
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  Image.network(
                                    'http://openweathermap.org/img/wn/${forecast.icon}@2x.png',
                                    width: 50,
                                    height: 50,
                                  ),
                                  Text('${forecast.temperature.toStringAsFixed(1)}°C'),
                                  Text(forecast.condition.capitalize()),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
          ],
        ),
      ),
    );
  }
}

// Extension to capitalize first letter
extension StringExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}