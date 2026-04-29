import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../shared/widgets/animated_medical_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';
import '../../../../shared/widgets/medlink_button.dart';
import '../../../../shared/widgets/medlink_text_field.dart';
import '../providers/auth_providers.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      await ref
          .read(authControllerProvider.notifier)
          .resetPassword(email: _emailController.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password reset link sent. Check your email inbox.'),
        ),
      );
      context.go(AppRoutes.login);
    } catch (error) {
      final message = error is AppFailure
          ? error.message
          : 'Could not send reset email.';
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;
    final horizontalPadding = Responsive.horizontalPadding(context);
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;

    return GradientScaffold(
      safeArea: false,
      padding: EdgeInsets.zero,
      showPremiumBackground: true,
      backgroundIntensity: MedicalBackgroundIntensity.medium,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                24,
                horizontalPadding,
                16 + viewInsetsBottom,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 40,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: Responsive.authCardMaxWidth(context),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                                width: 150,
                                height: 150,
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
                                      color: Colors.cyanAccent.withValues(
                                        alpha: 0.2,
                                      ),
                                      blurRadius: 26,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                padding: const EdgeInsets.all(16),
                                child: Image.asset(
                                  AppAssets.logo,
                                  fit: BoxFit.contain,
                                ),
                              )
                              .animate(
                                onPlay: (controller) =>
                                    controller.repeat(reverse: true),
                              )
                              .fadeIn(duration: 320.ms)
                              .scale(
                                duration: 2200.ms,
                                begin: const Offset(0.96, 0.96),
                                end: const Offset(1.04, 1.04),
                                curve: Curves.easeInOutCubic,
                              )
                              .shimmer(
                                duration: 1600.ms,
                                color: Colors.cyanAccent.withValues(
                                  alpha: 0.22,
                                ),
                              ),
                          const SizedBox(height: 12),
                          Text(
                                'Forgot Password',
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                    ),
                              )
                              .animate()
                              .fadeIn(duration: 350.ms)
                              .slideY(begin: 0.2, end: 0),
                          const SizedBox(height: 8),
                          Text(
                                'Enter your account email and we will send a reset link.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: Colors.white70),
                              )
                              .animate(delay: 120.ms)
                              .fadeIn(duration: 350.ms)
                              .slideY(begin: 0.2, end: 0),
                          const SizedBox(height: 26),
                          GlassCard(
                                child: Column(
                                  children: [
                                    MedLinkTextField(
                                      controller: _emailController,
                                      label: 'Email',
                                      keyboardType: TextInputType.emailAddress,
                                      prefixIcon: const Icon(
                                        Icons.email_outlined,
                                        color: Colors.white70,
                                      ),
                                      suffixIcon: const Icon(
                                        Icons.mark_email_read_outlined,
                                        color: Colors.white54,
                                        size: 19,
                                      ),
                                      validator: (value) =>
                                          (value == null ||
                                              !value.contains('@'))
                                          ? 'Enter a valid email'
                                          : null,
                                    ),
                                    const SizedBox(height: 18),
                                    MedLinkButton(
                                      label: 'Send Reset Link',
                                      icon: Icons.send_rounded,
                                      isLoading: isLoading,
                                      onPressed: _submit,
                                    ),
                                  ],
                                ),
                              )
                              .animate(delay: 160.ms)
                              .fadeIn(duration: 360.ms)
                              .scale(
                                begin: const Offset(0.98, 0.98),
                                end: const Offset(1, 1),
                              ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: () => context.go(AppRoutes.login),
                            child: const Text(
                              'Back to login',
                              style: TextStyle(color: Colors.white),
                            ),
                          ).animate(delay: 300.ms).fadeIn(duration: 300.ms),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
