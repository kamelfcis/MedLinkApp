import 'package:flutter/material.dart';

class AppGradients {
  const AppGradients._();

  static const LinearGradient primary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0BAFB4), Color(0xFF0D5AB8), Color(0xFF10213F)],
  );

  static const LinearGradient button = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF18C7C2), Color(0xFF0C75CF)],
  );
}
