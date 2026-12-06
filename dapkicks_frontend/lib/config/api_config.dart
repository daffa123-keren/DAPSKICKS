import 'package:flutter/foundation.dart';

class ApiConfig {
  const ApiConfig._();

  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: kIsWeb
        ? 'http://localhost:3000/api'
        : 'http://10.0.2.2:3000/api',
  );

  static const maxImageBytes = 5 * 1024 * 1024;
}
