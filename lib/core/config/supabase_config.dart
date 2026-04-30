import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Supabase settings: `--dart-define=...` overrides values from [assets/env/app.env].
class SupabaseConfig {
  const SupabaseConfig._();

  static String _dotenv(String key) {
    if (!dotenv.isInitialized) return '';
    return (dotenv.env[key] ?? '').trim();
  }

  static String get url {
    const fromDefine = String.fromEnvironment('SUPABASE_URL', defaultValue: '');
    if (fromDefine.trim().isNotEmpty) return fromDefine.trim();
    return _dotenv('SUPABASE_URL');
  }

  static String get anonKey {
    const fromDefine = String.fromEnvironment(
      'SUPABASE_ANON_KEY',
      defaultValue: '',
    );
    if (fromDefine.trim().isNotEmpty) return fromDefine.trim();
    return _dotenv('SUPABASE_ANON_KEY');
  }

  /// Custom deep-link target used by Supabase email confirmation links.
  static String get emailRedirectTo {
    const fromDefine = String.fromEnvironment(
      'SUPABASE_EMAIL_REDIRECT_TO',
      defaultValue: '',
    );
    if (fromDefine.trim().isNotEmpty) return fromDefine.trim();
    final fromDot = _dotenv('SUPABASE_EMAIL_REDIRECT_TO');
    if (fromDot.isNotEmpty) return fromDot;
    return 'medlink://login-callback/email-confirmed';
  }

  static bool get isConfigured {
    final u = url;
    final k = anonKey;
    if (u.isEmpty || k.isEmpty) return false;
    if (!(u.startsWith('https://') || u.startsWith('http://'))) return false;
    if (u.contains('YOUR_PROJECT_REF')) return false;
    if (k.contains('YOUR_SUPABASE_ANON_KEY')) return false;
    return true;
  }
}
