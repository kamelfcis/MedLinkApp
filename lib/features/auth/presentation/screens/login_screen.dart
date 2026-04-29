import 'dart:async';

import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.initialEmail});

  final String? initialEmail;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialEmail != null && widget.initialEmail!.trim().isNotEmpty) {
      _emailController.text = widget.initialEmail!.trim();
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      await ref
          .read(authControllerProvider.notifier)
          .signIn(
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
          );
      if (!mounted) return;
      await _showSuccessAlert(
        title: 'Login Successful',
        description: 'Welcome back to MedLink.',
      );
      if (!mounted) return;
      if (Supabase.instance.client.auth.currentSession == null) {
        context.go(AppRoutes.login);
        return;
      }
      context.go(AppRoutes.roleResolver);
    } catch (error) {
      final message = error is AppFailure ? error.message : 'Login failed.';
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _showSuccessAlert({
    required String title,
    required String description,
  }) {
    final completer = Completer<void>();
    AwesomeDialog(
      context: context,
      dialogType: DialogType.success,
      animType: AnimType.scale,
      title: title,
      desc: description,
      dismissOnTouchOutside: false,
      btnOkText: 'Continue',
      btnOkOnPress: () {},
      onDismissCallback: (_) {
        if (!completer.isCompleted) completer.complete();
      },
    ).show();
    return completer.future;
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
      backgroundIntensity: MedicalBackgroundIntensity.subtle,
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
                                'MED LINK',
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
                                'Secure login to your MedLink account.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: Colors.white70),
                              )
                              .animate(delay: 120.ms)
                              .fadeIn(duration: 350.ms)
                              .slideY(begin: 0.2, end: 0),
                          SizedBox(
                            height: Responsive.isCompact(context) ? 20 : 28,
                          ),
                          GlassCard(
                                child: Column(
                                  children: [
                                    MedLinkTextField(
                                          controller: _emailController,
                                          label: 'Email',
                                          keyboardType:
                                              TextInputType.emailAddress,
                                          prefixIcon: const Icon(
                                            Icons.email_outlined,
                                            color: Colors.white70,
                                          ),
                                          suffixIcon: const Icon(
                                            Icons.check_circle_outline,
                                            color: Colors.white54,
                                            size: 19,
                                          ),
                                          validator: (value) =>
                                              (value == null ||
                                                  !value.contains('@'))
                                              ? 'Enter a valid email'
                                              : null,
                                        )
                                        .animate(delay: 200.ms)
                                        .fadeIn(duration: 320.ms)
                                        .slideY(begin: 0.18, end: 0),
                                    const SizedBox(height: 14),
                                    MedLinkTextField(
                                          controller: _passwordController,
                                          label: 'Password',
                                          obscureText: _obscurePassword,
                                          prefixIcon: const Icon(
                                            Icons.lock_outline_rounded,
                                            color: Colors.white70,
                                          ),
                                          suffixIcon: IconButton(
                                            onPressed: () {
                                              setState(() {
                                                _obscurePassword =
                                                    !_obscurePassword;
                                              });
                                            },
                                            icon: Icon(
                                              _obscurePassword
                                                  ? Icons.visibility_off_rounded
                                                  : Icons.visibility_rounded,
                                              color: Colors.white70,
                                            ),
                                          ),
                                          validator: (value) =>
                                              (value == null ||
                                                  value.length < 6)
                                              ? 'Minimum 6 characters'
                                              : null,
                                        )
                                        .animate(delay: 280.ms)
                                        .fadeIn(duration: 320.ms)
                                        .slideY(begin: 0.18, end: 0),
                                    const SizedBox(height: 18),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: () => context.go(
                                          AppRoutes.forgotPassword,
                                        ),
                                        child: const Text(
                                          'Forgot password?',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    MedLinkButton(
                                          label: 'Login',
                                          icon: Icons.login_rounded,
                                          isLoading: isLoading,
                                          onPressed: _submit,
                                        )
                                        .animate(delay: 360.ms)
                                        .fadeIn(duration: 320.ms),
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
                            onPressed: () =>
                                context.go(AppRoutes.roleSelection),
                            child: const Text(
                              'Create a new account',
                              style: TextStyle(color: Colors.white),
                            ),
                          ).animate(delay: 420.ms).fadeIn(duration: 300.ms),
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
