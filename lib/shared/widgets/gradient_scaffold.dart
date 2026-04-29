import 'package:flutter/material.dart';

import '../../core/constants/app_gradients.dart';
import 'animated_medical_background.dart';

class GradientScaffold extends StatelessWidget {
  const GradientScaffold({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    this.safeArea = true,
    this.showPremiumBackground = false,
    this.backgroundIntensity = MedicalBackgroundIntensity.subtle,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool safeArea;
  final bool showPremiumBackground;
  final MedicalBackgroundIntensity backgroundIntensity;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;

  @override
  Widget build(BuildContext context) {
    final body = Container(
      decoration: const BoxDecoration(gradient: AppGradients.primary),
      child: Stack(
        children: [
          if (showPremiumBackground)
            Positioned.fill(
              child: AnimatedMedicalBackground(intensity: backgroundIntensity),
            ),
          Padding(padding: padding, child: child),
        ],
      ),
    );

    return Scaffold(
      body: safeArea ? SafeArea(child: body) : body,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
    );
  }
}
