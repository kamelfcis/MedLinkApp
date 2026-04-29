import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/providers/app_bootstrap_provider.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/animated_medical_background.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    Future<void>.delayed(const Duration(milliseconds: 2500), _navigate);
  }

  Future<void> _navigate() async {
    final onboardingDone = ref.read(onboardingCompletedProvider);
    final session = Supabase.instance.client.auth.currentSession;

    if (!mounted) return;

    if (!onboardingDone) {
      context.go(AppRoutes.onboarding);
      return;
    }

    if (session == null) {
      context.go(AppRoutes.roleSelection);
      return;
    }

    context.go(AppRoutes.roleResolver);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      safeArea: false,
      showPremiumBackground: true,
      backgroundIntensity: MedicalBackgroundIntensity.hero,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final value = _controller.value;
                final pulse = 1 + (math.sin(value * math.pi * 2) * 0.02);
                return Transform.scale(
                  scale: pulse,
                  child: Container(
                    padding: const EdgeInsets.all(26),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.32),
                          Colors.white.withValues(alpha: 0.04),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.cyanAccent.withValues(alpha: 0.25),
                          blurRadius: 34,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: child,
                  ),
                );
              },
              child:
                  Image.asset(
                        AppAssets.logo,
                        width: 190,
                        height: 190,
                        fit: BoxFit.contain,
                      )
                      .animate()
                      .fadeIn(duration: 700.ms)
                      .scale(
                        begin: const Offset(0.84, 0.84),
                        end: const Offset(1, 1),
                      )
                      .shimmer(
                        duration: 1700.ms,
                        color: Colors.cyanAccent.withValues(alpha: 0.25),
                      ),
            ),
            const SizedBox(height: 24),
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: 'MED LINK'.length),
              duration: const Duration(milliseconds: 1400),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                final text = 'MED LINK'.substring(0, value.clamp(0, 8));
                return Text(
                  text,
                  style: GoogleFonts.orbitron(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 4,
                    shadows: [
                      Shadow(
                        color: Colors.cyanAccent.withValues(alpha: 0.5),
                        blurRadius: 16,
                      ),
                    ],
                  ),
                );
              },
            ).animate().fadeIn(delay: 300.ms, duration: 500.ms),
          ],
        ),
      ),
    );
  }
}
