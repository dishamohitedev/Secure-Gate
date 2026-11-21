import 'package:flutter/foundation.dart';

class Env {
  static const String hostLanIp = '10.88.116.89';
  static const String _defaultAndroidBase = 'http://10.88.116.89:5000/api';
  static const String _defaultIosBase = 'http://10.88.116.89:5000/api';

  static String get defaultBaseUrl {
    const defined = String.fromEnvironment('API_BASE');
    if (defined.isNotEmpty) return defined;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return _defaultAndroidBase;
    }
    return _defaultIosBase;
  }
}
