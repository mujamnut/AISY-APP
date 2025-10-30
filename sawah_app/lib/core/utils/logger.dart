import 'package:flutter/foundation.dart';

/// Simple logger utility
class Logger {
  static const String _prefix = '[Sawah App]';

  /// Log debug message
  static void debug(String message, [Object? error, StackTrace? stackTrace]) {
    if (kDebugMode) {
      print('$_prefix [DEBUG] $message');
      if (error != null) {
        print('Error: $error');
      }
      if (stackTrace != null) {
        print('StackTrace: $stackTrace');
      }
    }
  }

  /// Log info message
  static void info(String message) {
    if (kDebugMode) {
      print('$_prefix [INFO] $message');
    }
  }

  /// Log warning message
  static void warning(String message, [Object? error]) {
    if (kDebugMode) {
      print('$_prefix [WARNING] $message');
      if (error != null) {
        print('Error: $error');
      }
    }
  }

  /// Log error message
  static void error(String message, [Object? error, StackTrace? stackTrace]) {
    print('$_prefix [ERROR] $message');
    if (error != null) {
      print('Error: $error');
    }
    if (stackTrace != null) {
      print('StackTrace: $stackTrace');
    }
  }

  /// Log success message
  static void success(String message) {
    if (kDebugMode) {
      print('$_prefix [SUCCESS] $message');
    }
  }
}
