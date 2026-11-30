import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agri_tech/services/weather_repository.dart';

void main() {
  test('WeatherRepository initialized with valid default data', () {
    final repo = WeatherRepository.instance;
    expect(repo.weather.location, 'Anand');
    expect(repo.weather.state, 'Gujarat');
    expect(repo.weather.currentTemp, 29);
    expect(repo.weather.hourlyForecast.isNotEmpty, true);
    expect(repo.weather.dailyForecast.isNotEmpty, true);
    expect(repo.weather.advisories.isNotEmpty, true);
  });

  test('WeatherRepository district coordinates mapping is comprehensive', () {
    expect(WeatherRepository.districtCoordinates.containsKey('Anand'), true);
    expect(WeatherRepository.districtCoordinates.containsKey('Ahmedabad'), true);
    expect(WeatherRepository.districtCoordinates.containsKey('Surat'), true);
    expect(WeatherRepository.districtCoordinates.containsKey('Rajkot'), true);
    expect(WeatherRepository.districtCoordinates.containsKey('Vadodara'), true);
  });

  test('WeatherRepository weather code mapping works properly', () {
    final (clearCondition, clearIcon) = WeatherRepository.mapWeatherCode(0);
    expect(clearCondition, 'Clear Sky');
    expect(clearIcon, Icons.wb_sunny_rounded);

    final (rainCondition, rainIcon) = WeatherRepository.mapWeatherCode(61);
    expect(rainCondition, 'Rain Showers');
    expect(rainIcon, Icons.water_drop_rounded);

    final (thunderCondition, thunderIcon) = WeatherRepository.mapWeatherCode(95);
    expect(thunderCondition, 'Thunderstorm');
    expect(thunderIcon, Icons.flash_on_rounded);
  });

  test('WeatherRepository wind direction calculation works properly', () {
    expect(WeatherRepository.mapWindDirection(0), 'N');
    expect(WeatherRepository.mapWindDirection(90), 'E');
    expect(WeatherRepository.mapWindDirection(180), 'S');
    expect(WeatherRepository.mapWindDirection(270), 'W');
  });
}
