import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart'; // Add this dependency

void main() {
  runApp(const MyApp());
}

/// -----------------------------
/// AI Service (Simple, On-Device)
/// -----------------------------
class AIService {
  /// Generate smart weather summary
  static String generateWeatherSummary(Map<String, dynamic> weatherData, String city) {
    final double temp = (weatherData['main']?['temp'] as num?)?.toDouble() ?? 0.0;
    final int humidity = (weatherData['main']?['humidity'] as num?)?.toInt() ?? 0;
    final String condition = (weatherData['weather']?[0]?['main'] as String?) ?? "Unknown";
    final String desc = (weatherData['weather']?[0]?['description'] as String?) ?? "No data";
    final double wind = (weatherData['wind']?['speed'] as num?)?.toDouble() ?? 0.0;

    String base = "आज $city में $desc है "
        "(${temp.toStringAsFixed(0)}°C, Humidity $humidity%, Wind ${wind.toStringAsFixed(1)} m/s). ";

    // Weather condition hints
    if (condition.toLowerCase().contains('thunder')) {
      base += "⛈️ गरज के साथ बारिश के संकेत हैं, बाहर जाते समय सावधानी रखें। ";
    } else if (condition.toLowerCase().contains('rain') ||
        condition.toLowerCase().contains('drizzle')) {
      base += "🌧️ छाता/रेनकोट साथ रखें, फिसलन हो सकती है। ";
    } else if (condition.toLowerCase().contains('snow')) {
      base += "❄️ बर्फबारी की स्थिति, गरम कपड़े पहनें। ";
    } else if (condition.toLowerCase().contains('clear')) {
      base += "☀️ आसमान साफ़ है, बाहर घूमने के लिए बढ़िया दिन। ";
    } else if (condition.toLowerCase().contains('cloud')) {
      base += "☁️ बादल छाए रहेंगे, तापमान आरामदायक रह सकता है। ";
    }

    // Wind condition
    if (wind >= 10) {
      base += "💨 हवा तेज़ चल रही है, बाहर निकलते समय ध्यान रखें। ";
    }

    // Temperature logic
    if (temp >= 38) {
      base += "🥵 बहुत तेज़ गर्मी है; पर्याप्त पानी पिएँ और धूप से बचें।";
    } else if (temp >= 30) {
      base += "🌡️ गर्मी है; हल्के कपड़े और हाइड्रेशन ज़रूरी।";
    } else if (temp <= 5) {
      base += "❄️ बेहद ठंड है; लेयरिंग और गरम कपड़े पहनें।";
    } else if (temp <= 12) {
      base += "🥶 ठंडक ज़्यादा है; जैकेट ज़रूरी।";
    } else {
      base += "🙂 तापमान सामान्य दायरे में है।";
    }
    return base;
  }

  /// Outfit suggestion
  static String suggestOutfit(double tempC, String condition) {
    final c = condition.toLowerCase();
    if (tempC >= 35) {
      return "🔥 गर्मी—हल्के cotton/linen कपड़े, कैप, sunglasses और पानी साथ रखें।";
    } else if (tempC <= 12) {
      return "🧥 ठंड—जैकेट, फुल-स्लीव कपड़े, मोज़े और गरम टोपी/स्कार्फ।";
    } else if (c.contains('rain') || c.contains('drizzle') || c.contains('thunder')) {
      return "🌧️ बारिश—रेनकोट/हूडेड जैकेट, वाटरप्रूफ जूते, छाता।";
    } else if (c.contains('snow')) {
      return "❄️ बर्फ—हेवी जैकेट, बूट्स, ग्लव्स और वॉटरप्रूफ लेयर्स।";
    } else {
      return "👕 कैज़ुअल—टी-शर्ट/शर्ट, जींस/चिनो और आरामदेह स्नीकर्स।";
    }
  }

  /// Activity suggestion
static String suggestActivity(double tempC, String condition, int humidity, double windMS) {
  final c = condition.toLowerCase();

  // 1. Dangerous weather first
  if (c.contains('thunder') || c.contains('storm')) {
    return "⚡ गरज/तूफ़ान—बाहर बिल्कुल मत जाएँ। Indoor activities (मूवी, गेम्स, जिम, पढ़ाई) ही करें।";
  }

  // 2. Rain conditions
  if (c.contains('rain') || c.contains('drizzle')) {
    return "🌧️ बारिश—कैफ़े/मॉल/इंडोर वर्कआउट या सीरीज़ बिंज बढ़िया रहेगा। भीगने से बचें।";
  }

  // 3. Snow conditions
  if (c.contains('snow')) {
    return "❄️ बर्फबारी—सर्दी से बचाव के साथ snow-walk, hot coffee, या घर में cozy मूवी टाइम।";
  }

  // 4. Extreme heat or humidity
  if (tempC >= 35) {
    return "🥵 बहुत गर्मी—सुबह/शाम की walk ठीक है लेकिन दोपहर का outdoor avoid करें। Indoor games या light yoga करें।";
  }
  if (humidity >= 80 && tempC > 28) {
    return "💧 बहुत उमस—indoor रहना बेहतर, हाइड्रेशन बनाए रखें। हल्की indoor activity करें।";
  }

  // 5. Perfect weather for outdoors
  if (tempC >= 18 && tempC <= 30 && windMS < 6 && c.contains('clear')) {
    return "☀️ परफेक्ट आउटडोर—cycling, पार्क walk, पिकनिक या evening जॉग।";
  }

  // 6. Cloudy but comfortable
  if (c.contains('cloud') && tempC >= 18 && tempC <= 30) {
    return "☁️ हल्के बादल—outdoor sports या casual walk अच्छा रहेगा।";
  }

  // 7. Cool weather
  if (tempC <= 12) {
    return "🥶 ठंडा मौसम—ज्यादा बाहर मत निकलें, indoor activities या गरम पेय का आनंद लें।";
  }

  // 8. Default fallback
  return "🙂 सामान्य दिन—daily routine आराम से करें, हल्की outdoor activity भी ठीक है।";
}
}




/// -----------------------------
/// App Root
/// -----------------------------
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Adv Weather App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        brightness: Brightness.light,
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        primarySwatch: Colors.blue,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      themeMode: ThemeMode.system,
      home: const WeatherScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen>
    with TickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  String city = "Dehri";
  Map<String, dynamic>? weatherData;
  List<Map<String, dynamic>>? forecastData;
  bool isLoading = false;
  String? errorMessage;
  bool isCelsius = true;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    fetchWeather(city);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> fetchWeather(String cityName) async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      const apiKey =
          "022a77092135428a49b3356165e4170c"; // TODO: move to dotenv for security

      // Current weather
      final currentWeatherUrl = Uri.parse(
          "https://api.openweathermap.org/data/2.5/weather?q=$cityName&appid=$apiKey&units=metric");

      // 5-day forecast (3-hour step)
      final forecastUrl = Uri.parse(
          "https://api.openweathermap.org/data/2.5/forecast?q=$cityName&appid=$apiKey&units=metric");

      final responses = await Future.wait([
        http.get(currentWeatherUrl),
        http.get(forecastUrl),
      ]);

      // ✅ FIX: check both responses[0] & responses[1]
      if (responses[0].statusCode == 200 && responses[1].statusCode == 200) {
        final currentData = json.decode(responses[0].body);
        final forecast = json.decode(responses[1].body);

        setState(() {
          weatherData = Map<String, dynamic>.from(currentData);
          final list = List<Map<String, dynamic>>.from(forecast['list']);
          forecastData = list;
          city = currentData['name'] ?? cityName;
        });
        _animationController.forward();
      } else {
        setState(() {
          errorMessage = "City not found. Please try again!";
        });
      }
    } catch (e) {
      setState(() {
        errorMessage =
            "Something went wrong. Check your internet connection! (${e.runtimeType})";
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> getCurrentLocation() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          errorMessage =
              "Location services disabled. Please enable GPS/location services.";
          isLoading = false;
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        setState(() {
          errorMessage = "Location permission denied";
          isLoading = false;
        });
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        setState(() {
          errorMessage =
              "Location permanently denied. Enable it from device settings.";
          isLoading = false;
        });
        return;
      }

      Position position = await Geolocator.getCurrentPosition();

      const apiKey = "022a77092135428a49b3356165e4170c";
      final url = Uri.parse(
          "https://api.openweathermap.org/data/2.5/weather?lat=${position.latitude}&lon=${position.longitude}&appid=$apiKey&units=metric");

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          weatherData = Map<String, dynamic>.from(data);
          city = data['name'] ?? city;
        });
        _animationController.forward();

        // Also fetch forecast for detected city
        await fetchWeather(city);
      } else {
        setState(() {
          errorMessage = "Failed to fetch weather from location.";
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = "Failed to get location. Please try manual search.";
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  IconData getWeatherIcon(String condition) {
    switch (condition.toLowerCase()) {
      case 'clear':
        return Icons.wb_sunny;
      case 'clouds':
        return Icons.cloud;
      case 'rain':
      case 'drizzle':
        return Icons.grain;
      case 'thunderstorm':
        return Icons.flash_on;
      case 'snow':
        return Icons.ac_unit;
      case 'mist':
      case 'fog':
      case 'haze':
        return Icons.blur_on;
      default:
        return Icons.wb_cloudy;
    }
  }

  Color getWeatherColor(String condition) {
    switch (condition.toLowerCase()) {
      case 'clear':
        return Colors.orange;
      case 'clouds':
        return Colors.grey;
      case 'rain':
      case 'drizzle':
        return Colors.blue;
      case 'thunderstorm':
        return Colors.purple;
      case 'snow':
        return Colors.lightBlue;
      default:
        return Colors.blueGrey;
    }
  }

  double convertTemperature(double tempCelsius) {
    return isCelsius ? tempCelsius : (tempCelsius * 9 / 5) + 32;
  }

  String getTemperatureUnit() {
    return isCelsius ? '°C' : '°F';
  }

  Widget buildForecastCard(Map<String, dynamic> forecast) {
    final DateTime date =
        DateTime.fromMillisecondsSinceEpoch((forecast['dt'] as int) * 1000);
    final String dayName = DateFormat('EEE').format(date);
    final double tempC = (forecast['main']['temp'] as num).toDouble();
    final double temp = convertTemperature(tempC);
    final String condition = forecast['weather'][0]['main'];

    return Container(
      width: 80,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            dayName,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Icon(
            getWeatherIcon(condition),
            color: getWeatherColor(condition),
            size: 24,
          ),
          const SizedBox(height: 8),
          Text(
            '${temp.round()}${getTemperatureUnit()}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Prepare AI strings safely
    final String aiSummary = (weatherData != null)
        ? AIService.generateWeatherSummary(weatherData!, city)
        : "";
    final double tempCForAI = (weatherData != null)
        ? (weatherData!["main"]["temp"] as num).toDouble()
        : 0.0;
    final String condForAI =
        (weatherData != null) ? (weatherData!["weather"][0]["main"] as String) : "";
    final int humidityForAI = (weatherData != null)
        ? (weatherData!["main"]["humidity"] as num).toInt()
        : 0;
    final double windForAI = (weatherData != null)
        ? (weatherData!["wind"]["speed"] as num).toDouble()
        : 0.0;

    final String aiOutfit =
        (weatherData != null) ? AIService.suggestOutfit(tempCForAI, condForAI) : "";
    final String aiActivity = (weatherData != null)
        ? AIService.suggestActivity(tempCForAI, condForAI, humidityForAI, windForAI)
        : "";

    return Scaffold(
      appBar: AppBar(
        title: const Text("🌤 Weather App"),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: getCurrentLocation,
            icon: const Icon(Icons.my_location),
            tooltip: 'Use current location',
          ),
          IconButton(
            onPressed: () {
              setState(() {
                isCelsius = !isCelsius;
              });
            },
            icon: Text(
              isCelsius ? '°F' : '°C',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            tooltip: 'Toggle temperature unit',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => fetchWeather(city),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Search Bar
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: "Enter city name",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: Theme.of(context).cardColor,
                          prefixIcon: const Icon(Icons.location_city),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        onSubmitted: (value) {
                          if (value.trim().isNotEmpty) {
                            fetchWeather(value.trim());
                            _controller.clear();
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: () {
                        if (_controller.text.trim().isNotEmpty) {
                          fetchWeather(_controller.text.trim());
                          _controller.clear();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                      child: const Text("Search"),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Loading/Error/Weather Display
              if (isLoading)
                const Padding(
                  padding: EdgeInsets.all(50),
                  child: CircularProgressIndicator(),
                )
              else if (errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red.shade700),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          errorMessage!,
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else if (weatherData != null)
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: Column(
                    children: [
                      // Main Weather Card
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              getWeatherColor(weatherData!["weather"][0]["main"])
                                  .withOpacity(0.8),
                              getWeatherColor(weatherData!["weather"][0]["main"])
                                  .withOpacity(0.6),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        city,
                                        style: const TextStyle(
                                          fontSize: 28,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      Text(
                                        DateFormat('EEEE, MMM d')
                                            .format(DateTime.now()),
                                        style: const TextStyle(
                                          fontSize: 16,
                                          color: Colors.white70,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Icon(
                                    getWeatherIcon(
                                        weatherData!["weather"][0]["main"]),
                                    size: 80,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "${convertTemperature((weatherData!["main"]["temp"] as num).toDouble()).round()}",
                                    style: const TextStyle(
                                      fontSize: 64,
                                      fontWeight: FontWeight.w300,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    getTemperatureUnit(),
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w300,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                (weatherData!["weather"][0]["description"]
                                        as String)
                                    .split(' ')
                                    .map((w) =>
                                        w.isNotEmpty ? (w[0].toUpperCase() + w.substring(1)) : w)
                                    .join(' '),
                                style: const TextStyle(
                                  fontSize: 18,
                                  color: Colors.white70,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Weather Details Grid
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.5,
                        children: [
                          _buildInfoCard(
                            "Feels Like",
                            "${convertTemperature((weatherData!["main"]["feels_like"] as num).toDouble()).round()}${getTemperatureUnit()}",
                            Icons.thermostat,
                            Colors.red,
                          ),
                          _buildInfoCard(
                            "Humidity",
                            "${weatherData!["main"]["humidity"]}%",
                            Icons.water_drop,
                            Colors.blue,
                          ),
                          _buildInfoCard(
                            "Wind Speed",
                            "${weatherData!["wind"]["speed"]} m/s",
                            Icons.air,
                            Colors.green,
                          ),
                          _buildInfoCard(
                            "Pressure",
                            "${weatherData!["main"]["pressure"]} hPa",
                            Icons.compress,
                            Colors.orange,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Sunrise/Sunset Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildSunCard(
                              "Sunrise",
                              DateFormat.Hm().format(
                                DateTime.fromMillisecondsSinceEpoch(
                                  (weatherData!["sys"]["sunrise"] as int) *
                                      1000,
                                ),
                              ),
                              Icons.wb_sunny_outlined,
                              Colors.orange,
                            ),
                            Container(
                              width: 1,
                              height: 50,
                              color: Colors.grey.shade300,
                            ),
                            _buildSunCard(
                              "Sunset",
                              DateFormat.Hm().format(
                                DateTime.fromMillisecondsSinceEpoch(
                                  (weatherData!["sys"]["sunset"] as int) *
                                      1000,
                                ),
                              ),
                              Icons.nights_stay,
                              Colors.indigo,
                            ),
                          ],
                        ),
                      ),

                      // -----------------------------
                      // 🤖 AI Section (Summary/Outfit/Activity)
                      // -----------------------------
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 6,
                            )
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("🌤 AI Weather Summary",
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            Text(aiSummary, style: const TextStyle(fontSize: 14)),

                            const SizedBox(height: 16),
                            Text("👕 Outfit Suggestion",
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            Text(aiOutfit),

                            const SizedBox(height: 16),
                            Text("🎯 Activity Recommendation",
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            Text(aiActivity),
                          ],
                        ),
                      ),

                      // 5-Day Forecast
                      if (forecastData != null && forecastData!.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            "5-Day Forecast",
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 120,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            // ✅ Safety: take min available days
                            itemCount:
                                (forecastData!.length ~/ 8).clamp(0, 5), // up to 5 days
                            itemBuilder: (context, index) {
                              final idx = index * 8;
                              if (idx < forecastData!.length) {
                                final forecast = forecastData![idx];
                                return buildForecastCard(forecast);
                              } else {
                                return const SizedBox.shrink();
                              }
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSunCard(String title, String time, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          time,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
