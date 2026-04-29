import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../shared/widgets/animated_medical_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';
import '../../../../shared/widgets/medlink_button.dart';

class EmailConfirmedScreen extends StatelessWidget {
  const EmailConfirmedScreen({super.key, this.email});

  final String? email;

  @override
  Widget build(BuildContext context) {
    final hasSession = Supabase.instance.client.auth.currentSession != null;
    final horizontalPadding = Responsive.horizontalPadding(context);

    return GradientScaffold(
      safeArea: false,
      padding: EdgeInsets.zero,
      showPremiumBackground: true,
      backgroundIntensity: MedicalBackgroundIntensity.medium,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 24,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: Responsive.authCardMaxWidth(context),
              ),
              child: GlassCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                          width: 126,
                          height: 126,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                Colors.white.withValues(alpha: 0.34),
                                Colors.white.withValues(alpha: 0.08),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.cyanAccent.withValues(alpha: 0.2),
                                blurRadius: 24,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(14),
                          child: Image.asset(
                            AppAssets.logo,
                            fit: BoxFit.contain,
                          ),
                        )
                        .animate(
                          onPlay: (controller) =>
                              controller.repeat(reverse: true),
                        )
                        .fadeIn(duration: 280.ms)
                        .scale(
                          duration: 2200.ms,
                          begin: const Offset(0.96, 0.96),
                          end: const Offset(1.04, 1.04),
                          curve: Curves.easeInOutCubic,
                        ),
                    const SizedBox(height: 18),
                    const Icon(
                      Icons.verified_rounded,
                      color: Colors.greenAccent,
                      size: 40,
                    ).animate().scale(duration: 260.ms),
                    const SizedBox(height: 14),
                    Text(
                          'Email Confirmed Successfully',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                        )
                        .animate()
                        .fadeIn(duration: 320.ms)
                        .slideY(begin: 0.2, end: 0),
                    const SizedBox(height: 10),
                    Text(
                      email == null || email!.trim().isEmpty
                          ? 'Your MedLink account is now verified. Continue to start using the app.'
                          : 'Your MedLink account for $email is now verified. Continue to start using the app.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white70,
                        height: 1.45,
                      ),
                    ).animate(delay: 120.ms).fadeIn(duration: 320.ms),
                    const SizedBox(height: 22),
                    MedLinkButton(
                      label: hasSession
                          ? 'Continue to Dashboard'
                          : 'Go to Login',
                      icon: hasSession
                          ? Icons.rocket_launch_rounded
                          : Icons.login_rounded,
                      onPressed: () {
                        if (hasSession) {
                          context.go(AppRoutes.roleResolver);
                          return;
                        }
                        final queryEmail = email?.trim();
                        if (queryEmail != null && queryEmail.isNotEmpty) {
                          final encoded = Uri.encodeQueryComponent(queryEmail);
                          context.go('${AppRoutes.login}?email=$encoded');
                          return;
                        }
                        context.go(AppRoutes.login);
                      },
                    ).animate(delay: 180.ms).fadeIn(duration: 300.ms),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
