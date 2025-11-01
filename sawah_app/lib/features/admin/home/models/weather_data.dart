import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

class WeatherData {
  final String temperature;
  final String condition;
  final String location;
  final IconData icon;
  final bool isLoading;
  final String? error;

  WeatherData({
    required this.temperature,
    required this.condition,
    required this.location,
    required this.icon,
    this.isLoading = false,
    this.error,
  });

  WeatherData.loading()
      : temperature = '',
        condition = '',
        location = '',
        icon = HugeIcons.strokeRoundedTask01,
        isLoading = true,
        error = null;

  WeatherData.error(String error)
      : temperature = '',
        condition = '',
        location = '',
        icon = HugeIcons.strokeRoundedTask01,
        isLoading = false,
        error = error;
}
