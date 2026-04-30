import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Public patient profile / QR web base URL.
class PublicProfileConfig {
  const PublicProfileConfig._();

  static String get baseUrl {
    const fromDefine = String.fromEnvironment(
      'PUBLIC_PATIENT_PROFILE_BASE_URL',
      defaultValue: '',
    );
    if (fromDefine.trim().isNotEmpty) return fromDefine.trim();
    final fromDot = dotenv.isInitialized
        ? (dotenv.env['PUBLIC_PATIENT_PROFILE_BASE_URL'] ?? '').trim()
        : '';
    if (fromDot.isNotEmpty) return fromDot;
    return '';
  }

  static String get normalizedBaseUrl {
    final trimmed = baseUrl.trim();
    if (trimmed.isEmpty) return 'http://localhost:5173';
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }
}
