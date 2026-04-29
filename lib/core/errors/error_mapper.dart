import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_failure.dart';

class ErrorMapper {
  const ErrorMapper._();

  static AppFailure map(Object error) {
    if (error is AppFailure) return error;

    if (error is AuthException) {
      return AppFailure(error.message, code: error.statusCode);
    }

    if (error is PostgrestException) {
      return AppFailure(error.message, code: error.code);
    }

    return AppFailure('Something went wrong. Please try again.');
  }
}
