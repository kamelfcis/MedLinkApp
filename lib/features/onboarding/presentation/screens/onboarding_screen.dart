import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/providers/app_bootstrap_provider.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/animated_medical_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';
import '../../../../shared/widgets/medlink_button.dart';
import '../../domain/entities/onboarding_item.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _currentIndex = 0;

  late final List<OnboardingItem> _items = const [
    OnboardingItem(
      title: 'Your Health, Unified',
      subtitle:
          'Access your records, appointments, and care timeline from one premium medical hub.',
      animationAsset: AppAssets.lottieMedicine,
    ),
    OnboardingItem(
      title: 'Doctor Verified Experience',
      subtitle:
          'Secure doctor profiles and role-based journeys built for trusted healthcare delivery.',
      animationAsset: AppAssets.lottieDoctor,
    ),
    OnboardingItem(
      title: 'Search Care Instantly',
      subtitle:
          'Find specialists and services faster with smart discovery and guided health pathways.',
      animationAsset: AppAssets.lottieSearch,
    ),
    OnboardingItem(
      title: 'QR Powered Medical Link',
      subtitle:
          'Share and retrieve critical patient context safely with QR-enabled workflows.',
      animationAsset: AppAssets.lottieQrScan,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(onboardingCompletedProvider.notifier).completeOnboarding();
    if (!mounted) return;
    context.go(AppRoutes.roleSelection);
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentIndex == _items.length - 1;

    return GradientScaffold(
      showPremiumBackground: true,
      backgroundIntensity: MedicalBackgroundIntensity.medium,
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _finish,
              child: const Text(
                'Skip',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: _items.length,
              onPageChanged: (value) => setState(() => _currentIndex = value),
              itemBuilder: (_, index) {
                final item = _items[index];
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                          height: 280,
                          child: Lottie.asset(
                            item.animationAsset,
                            fit: BoxFit.contain,
                          ),
                        )
                        .animate()
                        .fadeIn(duration: 500.ms)
                        .slideY(
                          begin: 0.15,
                          end: 0,
                          curve: Curves.easeOutCubic,
                        ),
                    const SizedBox(height: 20),
                    GlassCard(
                      child: Column(
                        children: [
                          Text(
                            item.title,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            item.subtitle,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.92),
                                  height: 1.35,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          AnimatedSmoothIndicator(
            activeIndex: _currentIndex,
            count: _items.length,
            effect: WormEffect(
              dotHeight: 8,
              dotWidth: 8,
              spacing: 8,
              dotColor: Colors.white.withValues(alpha: 0.35),
              activeDotColor: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          MedLinkButton(
            label: isLast ? 'Get Started' : 'Next',
            icon: isLast ? Icons.check_rounded : Icons.arrow_forward_rounded,
            onPressed: () {
              if (isLast) {
                _finish();
                return;
              }
              _pageController.nextPage(
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
              );
            },
          ),
        ],
      ),
    );
  }
}
