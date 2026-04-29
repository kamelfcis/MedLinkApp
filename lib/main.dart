import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/supabase_config.dart';
import 'core/providers/app_bootstrap_provider.dart';
import 'core/storage/app_local_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final bundled = await rootBundle.loadString('assets/env/app.env.example');
    dotenv.loadFromString(envString: bundled, isOptional: true);
  } catch (e, st) {
    debugPrint('dotenv load: $e\n$st');
  }

  if (!SupabaseConfig.isConfigured) {
    throw FlutterError.fromParts([
      ErrorSummary('Supabase is not configured'),
      ErrorDescription(
        'Set SUPABASE_URL and SUPABASE_ANON_KEY via '
        'flutter run --dart-define-from-file=.env (see repo .env.example), '
        'or replace placeholders in assets/env/app.env.example and rebuild.',
      ),
    ]);
  }

  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  final localStorage = await AppLocalStorage.create();
  await localStorage.setOnboardingCompleted(false);

  runApp(
    ProviderScope(
      overrides: [appLocalStorageProvider.overrideWithValue(localStorage)],
      child: const MedLinkApp(),
    ),
  );
}
