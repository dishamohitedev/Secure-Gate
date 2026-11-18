import 'package:flutter/foundation.dart';

class Env {
  static const String _defaultAndroidBase = 'http://127.0.0.1:5000/api';
  static const String _defaultIosBase = 'http://127.0.0.1:5000/api';

  static String get defaultBaseUrl {
    const defined = String.fromEnvironment('API_BASE');
    if (defined.isNotEmpty) return defined;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return _defaultAndroidBase;
    }
    return _defaultIosBase;
  }
}
