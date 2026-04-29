import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';

import '../storage/app_local_storage.dart';

final appLocalStorageProvider = Provider<AppLocalStorage>((ref) {
  throw UnimplementedError('AppLocalStorage must be overridden in main.dart');
});

class OnboardingStateNotifier extends StateNotifier<bool> {
  OnboardingStateNotifier(this._storage) : super(_storage.onboardingCompleted);

  final AppLocalStorage _storage;

  Future<void> completeOnboarding() async {
    state = true;
    await _storage.setOnboardingCompleted(true);
  }
}

final onboardingCompletedProvider =
    StateNotifierProvider<OnboardingStateNotifier, bool>((ref) {
      final storage = ref.watch(appLocalStorageProvider);
      return OnboardingStateNotifier(storage);
    });

class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier(this._storage) : super(Locale(_storage.localeCode));

  final AppLocalStorage _storage;

  Future<void> setLocaleCode(String code) async {
    state = Locale(code);
    await _storage.setLocaleCode(code);
  }
}

final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>((ref) {
  final storage = ref.watch(appLocalStorageProvider);
  return LocaleNotifier(storage);
});
