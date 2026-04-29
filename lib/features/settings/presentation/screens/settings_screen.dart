import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medlink/l10n/app_localizations.dart';

import '../../../../core/providers/app_bootstrap_provider.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/storage/app_local_storage.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';
import '../../../../shared/widgets/medlink_button.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../../doctor/presentation/widgets/doctor_bottom_nav_bar.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final AppLocalStorage _storage;
  late bool _pushNotifications;
  late bool _emailNotifications;
  late bool _biometricLogin;

  @override
  void initState() {
    super.initState();
    _storage = ref.read(appLocalStorageProvider);
    _pushNotifications = _storage.pushNotificationsEnabled;
    _emailNotifications = _storage.emailNotificationsEnabled;
    _biometricLogin = _storage.biometricLoginEnabled;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = ref.watch(localeProvider);
    final profileAsync = ref.watch(currentUserProfileProvider);
    final isDoctorView = profileAsync.valueOrNull?.role == UserRole.doctor;
    final selectedCode = locale.languageCode == 'ar' ? 'ar' : 'en';

    return GradientScaffold(
      showPremiumBackground: true,
      bottomNavigationBar: isDoctorView
          ? const DoctorBottomNavBar(currentIndex: 3)
          : null,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.settingsTitle,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                GlassCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: profileAsync.when(
                      loading: () => const CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.white24,
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                      error: (_, _) => const CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.white24,
                        child: Icon(
                          Icons.person_outline_rounded,
                          color: Colors.white,
                        ),
                      ),
                      data: (profile) {
                        final imageUrl = profile?.profileImageUrl;
                        if (imageUrl != null && imageUrl.trim().isNotEmpty) {
                          return CircleAvatar(
                            radius: 20,
                            backgroundColor: Colors.white24,
                            backgroundImage: NetworkImage(imageUrl),
                            onBackgroundImageError: (_, _) {},
                          );
                        }
                        return const CircleAvatar(
                          radius: 20,
                          backgroundColor: Colors.white24,
                          child: Icon(
                            Icons.person_outline_rounded,
                            color: Colors.white,
                          ),
                        );
                      },
                    ),
                    title: Text(
                      l10n.profileTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      l10n.openProfile,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white70,
                    ),
                    onTap: () => context.push(AppRoutes.profile),
                  ),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.languageLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<String>(
                          showSelectedIcon: false,
                          expandedInsets: EdgeInsets.zero,
                          style: SegmentedButton.styleFrom(
                            foregroundColor: Colors.white,
                            selectedForegroundColor: Colors.black,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.1,
                            ),
                            selectedBackgroundColor: const Color(0xFF8EF2CC),
                          ),
                          segments: [
                            ButtonSegment<String>(
                              value: 'en',
                              label: Text(l10n.englishLabel),
                            ),
                            ButtonSegment<String>(
                              value: 'ar',
                              label: Text(l10n.arabicLabel),
                            ),
                          ],
                          selected: {selectedCode},
                          onSelectionChanged: (selection) {
                            final code = selection.first;
                            ref
                                .read(localeProvider.notifier)
                                .setLocaleCode(code);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  child: Column(
                    children: [
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l10n.pushNotificationsLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          l10n.pushNotificationsSubtitle,
                          style: const TextStyle(color: Colors.white70),
                        ),
                        value: _pushNotifications,
                        activeTrackColor: const Color(0xFF8EF2CC),
                        onChanged: (value) async {
                          setState(() => _pushNotifications = value);
                          await _storage.setPushNotificationsEnabled(value);
                        },
                      ),
                      const Divider(color: Colors.white24),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l10n.emailNotificationsLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          l10n.emailNotificationsSubtitle,
                          style: const TextStyle(color: Colors.white70),
                        ),
                        value: _emailNotifications,
                        activeTrackColor: const Color(0xFF8EF2CC),
                        onChanged: (value) async {
                          setState(() => _emailNotifications = value);
                          await _storage.setEmailNotificationsEnabled(value);
                        },
                      ),
                      const Divider(color: Colors.white24),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l10n.biometricLoginLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          l10n.biometricLoginSubtitle,
                          style: const TextStyle(color: Colors.white70),
                        ),
                        value: _biometricLogin,
                        activeTrackColor: const Color(0xFF8EF2CC),
                        onChanged: (value) async {
                          setState(() => _biometricLogin = value);
                          await _storage.setBiometricLoginEnabled(value);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.privacy_tip_rounded,
                          color: Colors.white,
                        ),
                        title: Text(
                          l10n.privacyPolicyLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          l10n.privacyPolicySubtitle,
                          style: const TextStyle(color: Colors.white70),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: Colors.white70,
                        ),
                        onTap: () => context.push(AppRoutes.privacy),
                      ),
                      const Divider(color: Colors.white24),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.help_outline_rounded,
                          color: Colors.white,
                        ),
                        title: Text(
                          l10n.helpSupportLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          l10n.helpSupportSubtitle,
                          style: const TextStyle(color: Colors.white70),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: Colors.white70,
                        ),
                        onTap: () => context.push(AppRoutes.help),
                      ),
                      const Divider(color: Colors.white24),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.info_outline_rounded,
                          color: Colors.white,
                        ),
                        title: Text(
                          l10n.aboutAppLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: const Text(
                          'MedLink v1.0.0',
                          style: TextStyle(color: Colors.white70),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: Colors.white70,
                        ),
                        onTap: () => context.push(AppRoutes.about),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                MedLinkButton(
                  label: l10n.signOut,
                  icon: Icons.logout_rounded,
                  onPressed: () =>
                      ref.read(authControllerProvider.notifier).signOut(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
