class Validators {
  static String? required(String? val, [String fieldName = 'Field']) {
    if (val == null || val.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? phone(String? val) {
    if (val == null || val.trim().isEmpty) {
      return 'Phone number is required';
    }
    final digits = val.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 10) {
      return 'Phone number must be exactly 10 digits';
    }
    return null;
  }

  static String? otp(String? val, [int length = 6]) {
    if (val == null || val.trim().isEmpty) {
      return 'OTP is required';
    }
    final clean = val.trim();
    if (clean.length != length || !RegExp(r'^\d+$').hasMatch(clean)) {
      return 'OTP must be $length digits';
    }
    return null;
  }
}
