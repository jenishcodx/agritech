import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/weather_model.dart';
import 'farmer_profile_repository.dart';

class WeatherRepository {
  WeatherRepository._internal() {
    weatherNotifier = ValueNotifier<WeatherModel>(WeatherModel.sampleData);
    isLoadingNotifier = ValueNotifier<bool>(false);
    errorNotifier = ValueNotifier<String?>(null);
    detectedLocationNotifier = ValueNotifier<String>('Anand, Gujarat');
  }

  static final WeatherRepository instance = WeatherRepository._internal();

  late final ValueNotifier<WeatherModel> weatherNotifier;
  late final ValueNotifier<bool> isLoadingNotifier;
  late final ValueNotifier<String?> errorNotifier;
  late final ValueNotifier<String> detectedLocationNotifier;

  WeatherModel get weather => weatherNotifier.value;
  bool get isLoading => isLoadingNotifier.value;
  String? get error => errorNotifier.value;
  String get detectedLocation => detectedLocationNotifier.value;

  /// Major Gujarat and Indian agricultural districts with coordinates
  static const Map<String, ({double lat, double lon, String state})>
      districtCoordinates = {
    'Anand': (lat: 22.5645, lon: 72.9289, state: 'Gujarat'),
    'Rajkot': (lat: 22.3039, lon: 70.8022, state: 'Gujarat'),
    'Ahmedabad': (lat: 23.0225, lon: 72.5714, state: 'Gujarat'),
    'Surat': (lat: 21.1702, lon: 72.8311, state: 'Gujarat'),
    'Vadodara': (lat: 22.3072, lon: 73.1812, state: 'Gujarat'),
    'Junagadh': (lat: 21.5222, lon: 70.4579, state: 'Gujarat'),
    'Mehsana': (lat: 23.5880, lon: 72.3693, state: 'Gujarat'),
    'Bhavnagar': (lat: 21.7645, lon: 72.1519, state: 'Gujarat'),
    'Kutch': (lat: 23.2420, lon: 69.6669, state: 'Gujarat'),
    'Jamnagar': (lat: 22.4707, lon: 70.0577, state: 'Gujarat'),
    'Gandhinagar': (lat: 23.2156, lon: 72.6369, state: 'Gujarat'),
    'Bharuch': (lat: 21.7051, lon: 72.9959, state: 'Gujarat'),
    'Navsari': (lat: 20.9467, lon: 72.9520, state: 'Gujarat'),
    'Valsad': (lat: 20.5992, lon: 72.9342, state: 'Gujarat'),
    'Amreli': (lat: 21.6032, lon: 71.2221, state: 'Gujarat'),
    'Banaskantha': (lat: 24.1724, lon: 72.4346, state: 'Gujarat'),
    'Sabarkantha': (lat: 23.5977, lon: 72.9698, state: 'Gujarat'),
    'Patan': (lat: 23.8493, lon: 72.1266, state: 'Gujarat'),
    'Surendranagar': (lat: 22.7278, lon: 71.6370, state: 'Gujarat'),
    'Morbi': (lat: 22.8120, lon: 70.8377, state: 'Gujarat'),
    'Dahod': (lat: 22.8378, lon: 74.2562, state: 'Gujarat'),
    'Panchmahal': (lat: 22.7758, lon: 73.6149, state: 'Gujarat'),
    'Kheda': (lat: 22.6916, lon: 72.8634, state: 'Gujarat'),
    'Porbandar': (lat: 21.6417, lon: 69.6293, state: 'Gujarat'),
    'Gir Somnath': (lat: 20.9077, lon: 70.3667, state: 'Gujarat'),
    'Botad': (lat: 22.1704, lon: 71.6663, state: 'Gujarat'),
    'Aravalli': (lat: 23.4632, lon: 73.3006, state: 'Gujarat'),
    'Mahisagar': (lat: 23.1360, lon: 73.6160, state: 'Gujarat'),
    'Narmada': (lat: 21.8700, lon: 73.5000, state: 'Gujarat'),
    'Tapi': (lat: 21.1147, lon: 73.3929, state: 'Gujarat'),
    'Dang': (lat: 20.7600, lon: 73.6800, state: 'Gujarat'),
    'Devbhumi Dwarka': (lat: 22.2035, lon: 69.6644, state: 'Gujarat'),
  };

  /// Auto-detects the farmer's current location via IP geolocation and fetches live weather.
  Future<bool> detectAndFetchWeather() async {
    isLoadingNotifier.value = true;
    errorNotifier.value = null;

    double? lat;
    double? lon;
    String locationName = 'Anand';
    String stateName = 'Gujarat';

    try {
      // 1. Try IP Geolocation API (HTTPS, free, CORS-enabled for Flutter Web & Mobile)
      final geoResponse = await http
          .get(Uri.parse('https://ipwho.is/'))
          .timeout(const Duration(seconds: 4));

      if (geoResponse.statusCode == 200) {
        final data = json.decode(geoResponse.body) as Map<String, dynamic>;
        if (data['success'] == true) {
          lat = (data['latitude'] as num?)?.toDouble();
          lon = (data['longitude'] as num?)?.toDouble();
          final city = data['city']?.toString();
          final region = data['region']?.toString();
          if (city != null && city.isNotEmpty) {
            locationName = city;
          }
          if (region != null && region.isNotEmpty) {
            stateName = region;
          }
        }
      }
    } catch (e) {
      debugPrint('Primary IP Geolocation exception: $e');
    }

    // 2. Secondary fallback IP Geolocation API if first one did not resolve
    if (lat == null || lon == null) {
      try {
        final geoResponse = await http
            .get(Uri.parse('https://freeipapi.com/api/json'))
            .timeout(const Duration(seconds: 3));
        if (geoResponse.statusCode == 200) {
          final data = json.decode(geoResponse.body) as Map<String, dynamic>;
          lat = (data['latitude'] as num?)?.toDouble();
          lon = (data['longitude'] as num?)?.toDouble();
          final city = data['cityName']?.toString();
          final region = data['regionName']?.toString();
          if (city != null && city.isNotEmpty) {
            locationName = city;
          }
          if (region != null && region.isNotEmpty) {
            stateName = region;
          }
        }
      } catch (e) {
        debugPrint('Secondary IP Geolocation exception: $e');
      }
    }

    // 3. Fallback to profile district coordinates if IP lookup is blocked/offline
    if (lat == null || lon == null) {
      final profileDistrict =
          FarmerProfileRepository.instance.profile.district;
      final match = districtCoordinates[profileDistrict] ??
          districtCoordinates['Anand']!;
      lat = match.lat;
      lon = match.lon;
      locationName = profileDistrict.isNotEmpty ? profileDistrict : 'Anand';
      stateName = match.state;
    }

    detectedLocationNotifier.value = '$locationName, $stateName';

    // Fetch live weather using coordinates
    return await fetchWeatherForCoordinates(lat, lon, locationName, stateName);
  }

  /// Fetches live weather for a specific district name from the list.
  Future<bool> fetchWeatherForDistrict(String districtName) async {
    isLoadingNotifier.value = true;
    errorNotifier.value = null;

    final coords = districtCoordinates[districtName] ??
        districtCoordinates['Anand']!;

    return await fetchWeatherForCoordinates(
      coords.lat,
      coords.lon,
      districtName,
      coords.state,
    );
  }

  /// Queries the Open-Meteo Global Meteorological API for real-time telemetry.
  Future<bool> fetchWeatherForCoordinates(
    double lat,
    double lon,
    String locationName,
    String stateName,
  ) async {
    isLoadingNotifier.value = true;
    errorNotifier.value = null;

    try {
      final uri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?'
        'latitude=$lat&longitude=$lon&'
        'current=temperature_2m,relative_humidity_2m,apparent_temperature,precipitation,weather_code,wind_speed_10m,wind_direction_10m&'
        'hourly=temperature_2m,precipitation_probability,weather_code&'
        'daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max&'
        'timezone=auto',
      );

      final response = await http.get(uri).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final current = data['current'] as Map<String, dynamic>;
        final hourly = data['hourly'] as Map<String, dynamic>;
        final daily = data['daily'] as Map<String, dynamic>;

        // Parse current metrics
        final int currentTemp = (current['temperature_2m'] as num).round();
        final int feelsLike = (current['apparent_temperature'] as num).round();
        final int humidity = (current['relative_humidity_2m'] as num).round();
        final int windSpeed = (current['wind_speed_10m'] as num).round();
        final int windDirectionDeg =
            (current['wind_direction_10m'] as num).round();
        final double precipitationMm =
            (current['precipitation'] as num).toDouble();
        final int weatherCode = (current['weather_code'] as num).round();

        final (condition, icon) = mapWeatherCode(weatherCode);
        final windDirection = mapWindDirection(windDirectionDeg);

        // Parse hourly forecast (next 12 hours)
        final List<HourlyWeather> parsedHourly = [];
        final hourlyTimes = (hourly['time'] as List).cast<String>();
        final hourlyTemps = (hourly['temperature_2m'] as List);
        final hourlyRain = (hourly['precipitation_probability'] as List);
        final hourlyCodes = (hourly['weather_code'] as List);

        final now = DateTime.now();
        int count = 0;
        for (int i = 0; i < hourlyTimes.length && count < 12; i++) {
          final dt = DateTime.tryParse(hourlyTimes[i]) ?? now;
          if (dt.isBefore(now.subtract(const Duration(hours: 1)))) continue;

          final timeLabel = count == 0 ? 'Now' : _formatHour(dt);
          final hTemp = (hourlyTemps[i] as num).round();
          final hRain = (hourlyRain[i] as num?)?.round() ?? 0;
          final hCode = (hourlyCodes[i] as num).round();
          final (hCondition, hIcon) = mapWeatherCode(hCode);

          final isSpraySuitable =
              windSpeed < 15 && hRain < 25 && hTemp < 34;

          parsedHourly.add(
            HourlyWeather(
              time: timeLabel,
              temp: hTemp,
              condition: hCondition,
              icon: hIcon,
              rainChance: hRain,
              isSpraySuitable: isSpraySuitable,
            ),
          );
          count++;
        }

        // Parse 7-day daily forecast
        final List<DailyWeatherForecast> parsedDaily = [];
        final dailyDates = (daily['time'] as List).cast<String>();
        final dailyCodes = (daily['weather_code'] as List);
        final dailyMaxTemps = (daily['temperature_2m_max'] as List);
        final dailyMinTemps = (daily['temperature_2m_min'] as List);
        final dailyRainMax = (daily['precipitation_probability_max'] as List);

        for (int i = 0; i < dailyDates.length && i < 7; i++) {
          final dt = DateTime.tryParse(dailyDates[i]) ?? now.add(Duration(days: i));
          final dayLabel = i == 0 ? 'Today' : _dayName(dt.weekday);
          final dateLabel = '${dt.day} ${_monthName(dt.month)}';
          final dCode = (dailyCodes[i] as num).round();
          final (dCondition, dIcon) = mapWeatherCode(dCode);
          final maxT = (dailyMaxTemps[i] as num).round();
          final minT = (dailyMinTemps[i] as num).round();
          final rainP = (dailyRainMax[i] as num?)?.round() ?? 0;

          parsedDaily.add(
            DailyWeatherForecast(
              day: dayLabel,
              date: dateLabel,
              condition: dCondition,
              icon: dIcon,
              minTemp: minT,
              maxTemp: maxT,
              rainProbability: rainP,
              humidity: humidity,
              farmingAdvisory: _generateDailyAdvisory(rainP, maxT, windSpeed),
            ),
          );
        }

        // Generate Agricultural Advisories
        final advisories = _generateAgriAdvisories(
          windSpeed: windSpeed,
          rainProbability: parsedDaily.isNotEmpty
              ? parsedDaily.first.rainProbability
              : 15,
          currentTemp: currentTemp,
          humidity: humidity,
          precipitationMm: precipitationMm,
        );

        final newWeather = WeatherModel(
          location: locationName,
          state: stateName,
          currentTemp: currentTemp,
          feelsLike: feelsLike,
          condition: condition,
          humidity: humidity,
          windSpeed: windSpeed,
          windDirection: windDirection,
          rainProbability: parsedDaily.isNotEmpty
              ? parsedDaily.first.rainProbability
              : 15,
          precipitationMm: precipitationMm,
          uvIndex: currentTemp > 32 ? 'High (7)' : 'Moderate (5)',
          airQuality: 'Good (45 AQI)',
          hourlyForecast: parsedHourly.isNotEmpty
              ? parsedHourly
              : WeatherModel.sampleData.hourlyForecast,
          dailyForecast: parsedDaily.isNotEmpty
              ? parsedDaily
              : WeatherModel.sampleData.dailyForecast,
          advisories: advisories,
          isLiveApi: true,
          lastUpdated: DateTime.now(),
        );

        weatherNotifier.value = newWeather;
        isLoadingNotifier.value = false;
        return true;
      } else {
        errorNotifier.value =
            'Weather server returned HTTP ${response.statusCode}';
      }
    } catch (e) {
      debugPrint('Open-Meteo API fetch exception: $e');
      errorNotifier.value = 'Failed to connect to weather radar: $e';
    }

    isLoadingNotifier.value = false;
    return false;
  }

  /// Generates real actionable farmer recommendations based on real weather readings.
  static List<AgriWeatherAdvisory> _generateAgriAdvisories({
    required int windSpeed,
    required int rainProbability,
    required int currentTemp,
    required int humidity,
    required double precipitationMm,
  }) {
    final List<AgriWeatherAdvisory> list = [];

    // 1. Pesticide / Foliar Spray Window
    if (windSpeed <= 15 && rainProbability <= 25) {
      list.add(
        AgriWeatherAdvisory(
          title: 'Optimal Pesticide Spray Window',
          description:
              'Low wind velocity ($windSpeed km/h) and minimal rain risk ($rainProbability%). Safe to spray BT Cotton, Groundnut & Vegetables before 10 AM or after 4 PM.',
          category: 'Spray',
          icon: Icons.check_circle_rounded,
          color: const Color(0xFF166534),
        ),
      );
    } else {
      list.add(
        AgriWeatherAdvisory(
          title: 'Hold Foliar Spray Operations',
          description: windSpeed > 15
              ? 'Wind is $windSpeed km/h (> 15 km/h limit). High chemical drift hazard to neighboring fields.'
              : 'Rain probability is $rainProbability%. Rain may wash active pesticide droplets off leaves.',
          category: 'Spray Alert',
          icon: Icons.warning_amber_rounded,
          color: const Color(0xFFDC2626),
          isAlert: true,
        ),
      );
    }

    // 2. Irrigation Management
    if (rainProbability >= 45 || precipitationMm > 1.5) {
      list.add(
        const AgriWeatherAdvisory(
          title: 'Postpone Canal & Borewell Irrigation',
          description:
              'Incoming rainfall expected. Postpone irrigation to avoid standing waterlogging and root fungal diseases.',
          category: 'Irrigation',
          icon: Icons.water_drop_rounded,
          color: Color(0xFF0284C7),
        ),
      );
    } else if (currentTemp >= 34) {
      list.add(
        AgriWeatherAdvisory(
          title: 'Evening Irrigation Recommended',
          description:
              'Afternoon temperature reaches $currentTemp°C. Irrigate fields during evening hours to reduce evaporative water loss.',
          category: 'Irrigation',
          icon: Icons.water_drop_outlined,
          color: const Color(0xFFD97706),
        ),
      );
    } else {
      list.add(
        AgriWeatherAdvisory(
          title: 'Regular Field Irrigation',
          description:
              'Normal moisture condition. Ambient humidity is $humidity%. Maintain standard drip / furrow cycles.',
          category: 'Irrigation',
          icon: Icons.water_drop_outlined,
          color: const Color(0xFF0F766E),
        ),
      );
    }

    // 3. Pest & Fungal Scouting
    if (humidity >= 70) {
      list.add(
        AgriWeatherAdvisory(
          title: 'High Humidity Pest Alert',
          description:
              'Relative humidity ($humidity%) creates favorable breeding conditions for whiteflies, aphids, and foliar blight.',
          category: 'Pest Vigil',
          icon: Icons.bug_report_rounded,
          color: const Color(0xFFB45309),
        ),
      );
    } else {
      list.add(
        AgriWeatherAdvisory(
          title: 'Comfortable Crop Canopy Weather',
          description:
              'Moderate humidity ($humidity%) and warm sunlight foster healthy vegetative tillering and blooming.',
          category: 'Crop Health',
          icon: Icons.spa_rounded,
          color: const Color(0xFF15803D),
        ),
      );
    }

    return list;
  }

  static String _generateDailyAdvisory(int rainP, int maxT, int windSpeed) {
    if (rainP >= 50) return 'Rain forecasted • No chemical spray';
    if (windSpeed > 15) return 'Windy conditions • Delay foliar application';
    if (maxT >= 35) return 'Hot sun • Early irrigation advised';
    return 'Favorable crop growth weather';
  }

  static (String, IconData) mapWeatherCode(int code) {
    switch (code) {
      case 0:
        return ('Clear Sky', Icons.wb_sunny_rounded);
      case 1:
        return ('Mainly Clear', Icons.wb_sunny_outlined);
      case 2:
        return ('Partly Cloudy', Icons.wb_cloudy_rounded);
      case 3:
        return ('Overcast', Icons.cloud_rounded);
      case 45:
      case 48:
        return ('Foggy', Icons.cloudy_snowing);
      case 51:
      case 53:
      case 55:
        return ('Light Drizzle', Icons.grain_rounded);
      case 61:
      case 63:
        return ('Rain Showers', Icons.water_drop_rounded);
      case 65:
        return ('Heavy Rain', Icons.thunderstorm_rounded);
      case 80:
      case 81:
      case 82:
        return ('Rain Showers', Icons.shower_rounded);
      case 95:
      case 96:
      case 99:
        return ('Thunderstorm', Icons.flash_on_rounded);
      default:
        return ('Partly Cloudy', Icons.wb_cloudy_rounded);
    }
  }

  static String mapWindDirection(int degrees) {
    const directions = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    final idx = ((degrees + 22.5) ~/ 45) % 8;
    return directions[idx];
  }

  static String _formatHour(DateTime dt) {
    final hour = dt.hour;
    if (hour == 0) return '12 AM';
    if (hour == 12) return '12 PM';
    if (hour > 12) return '${hour - 12} PM';
    return '$hour AM';
  }

  static String _dayName(int weekday) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[(weekday - 1) % 7];
  }

  static String _monthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[(month - 1) % 12];
  }
}
