import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medlink/l10n/app_localizations.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:path_provider/path_provider.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/config/public_profile_config.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';
import '../../../../shared/widgets/medlink_banner_slider.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../patient/presentation/providers/patient_providers.dart';
import '../../../patient/presentation/widgets/patient_bottom_nav_bar.dart';

class PatientDashboardScreen extends ConsumerWidget {
  const PatientDashboardScreen({super.key});

  String _publicProfileUrl(String? patientId) {
    final id = (patientId ?? '').trim().isEmpty
        ? 'unknown-patient'
        : patientId!.trim();
    return '${PublicProfileConfig.normalizedBaseUrl}/public/patient/$id';
  }

  Future<void> _openQrUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Invalid QR URL.')));
      return;
    }
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not open QR URL.')));
    }
  }

  Future<String?> _createSecureTokenUrl({required String patientId}) async {
    final response = await Supabase.instance.client.rpc(
      'create_patient_public_share_link',
      params: {
        'p_patient_id': patientId,
        'p_show_profile_basic': true,
        'p_show_medical_records': true,
        'p_show_prescriptions': true,
        'p_show_lab_tests': true,
        'p_show_scans': true,
        'p_show_allergies': true,
        'p_show_chronic_conditions': true,
        'p_lifetime_minutes': 15,
      },
    );
    final row = (response as List).isNotEmpty ? response.first : null;
    final token = (row?['token'] as String?)?.trim();
    if (token == null || token.isEmpty) return null;
    return '${PublicProfileConfig.normalizedBaseUrl}/public/patient/$token';
  }

  Future<void> _downloadQr(BuildContext context, String qrData) async {
    try {
      final painter = QrPainter(
        data: qrData,
        version: QrVersions.auto,
        eyeStyle: const QrEyeStyle(color: Color(0xFF0B1220)),
        dataModuleStyle: const QrDataModuleStyle(color: Color(0xFF0B1220)),
      );
      final pngData = await painter.toImageData(
        1200,
        format: ui.ImageByteFormat.png,
      );
      if (pngData == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to generate QR image.')),
          );
        }
        return;
      }

      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/medlink_patient_qr_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(pngData.buffer.asUint8List(), flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          title: 'MedLink Patient QR',
          text: 'MedLink patient public profile QR',
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not download QR right now.')),
        );
      }
    }
  }

  Future<void> _showFullScreenQr(
    BuildContext context, {
    required String qrData,
    required String title,
  }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        return Dialog(
          backgroundColor: const Color(0xFF071729),
          insetPadding: const EdgeInsets.all(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0x334DD7FF)),
              gradient: const LinearGradient(
                colors: [Color(0xFF0C2740), Color(0xFF091C33)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Show this QR for fast scanning',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.78)),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x5534D0FF),
                        blurRadius: 18,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(14),
                  child: QrImageView(
                    data: qrData,
                    size: 280,
                    backgroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 14),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Close'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _shareSecureQr(
    BuildContext context, {
    required String tokenUrl,
  }) async {
    try {
      final painter = QrPainter(
        data: tokenUrl,
        version: QrVersions.auto,
        eyeStyle: const QrEyeStyle(color: Color(0xFF0B1220)),
        dataModuleStyle: const QrDataModuleStyle(color: Color(0xFF0B1220)),
      );
      final pngData = await painter.toImageData(
        1200,
        format: ui.ImageByteFormat.png,
      );
      if (pngData == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to generate secure QR.')),
          );
        }
        return;
      }
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/medlink_secure_qr_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(pngData.buffer.asUint8List(), flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          title: 'MedLink Secure QR',
          text:
              'Secure MedLink profile link (expires in 15 minutes): $tokenUrl',
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not share secure QR right now.')),
        );
      }
    }
  }

  Future<void> _openShareSettingsDialog(
    BuildContext context, {
    required String patientId,
  }) async {
    final sectionState = <String, bool>{
      'profile': true,
      'records': true,
      'prescriptions': true,
      'lab': true,
      'scans': true,
      'allergies': true,
      'chronic': true,
    };

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0A1B2D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        var isSubmitting = false;
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> submit() async {
              if (!sectionState.values.any((v) => v)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Select at least one section to share.'),
                  ),
                );
                return;
              }
              setModalState(() => isSubmitting = true);
              try {
                final response = await Supabase.instance.client.rpc(
                  'create_patient_public_share_link',
                  params: {
                    'p_patient_id': patientId,
                    'p_show_profile_basic': sectionState['profile'],
                    'p_show_medical_records': sectionState['records'],
                    'p_show_prescriptions': sectionState['prescriptions'],
                    'p_show_lab_tests': sectionState['lab'],
                    'p_show_scans': sectionState['scans'],
                    'p_show_allergies': sectionState['allergies'],
                    'p_show_chronic_conditions': sectionState['chronic'],
                    'p_lifetime_minutes': 15,
                  },
                );
                final row = (response as List).isNotEmpty
                    ? response.first
                    : null;
                final token = row?['token'] as String?;
                if (token == null || token.trim().isEmpty) {
                  throw Exception('Could not create secure share link.');
                }
                final secureUrl =
                    '${PublicProfileConfig.normalizedBaseUrl}/public/patient/${token.trim()}';
                if (context.mounted) {
                  Navigator.of(context).maybePop();
                }
                if (!context.mounted) return;
                await _showFullScreenQr(
                  context,
                  qrData: secureUrl,
                  title: 'Secure Share QR (15 min)',
                );
                if (!context.mounted) return;
                await _shareSecureQr(context, tokenUrl: secureUrl);
              } catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Share failed: $error')),
                  );
                }
              } finally {
                if (context.mounted) {
                  setModalState(() => isSubmitting = false);
                }
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 18,
                right: 18,
                top: 14,
                bottom: MediaQuery.of(context).viewInsets.bottom + 14,
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Share QR Settings',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Select what public viewers can see. Link expires in 15 minutes.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...[
                      (
                        'profile',
                        'Basic profile (name, image, phone, insurance)',
                      ),
                      ('records', 'Medical records'),
                      ('prescriptions', 'Prescriptions'),
                      ('lab', 'Lab tests'),
                      ('scans', 'Scans'),
                      ('allergies', 'Allergies'),
                      ('chronic', 'Chronic conditions'),
                    ].map((entry) {
                      final key = entry.$1;
                      final label = entry.$2;
                      return CheckboxListTile(
                        value: sectionState[key],
                        onChanged: (v) => setModalState(() {
                          sectionState[key] = v ?? false;
                        }),
                        title: Text(
                          label,
                          style: const TextStyle(color: Colors.white),
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        activeColor: const Color(0xFF32D8FF),
                        checkColor: const Color(0xFF032238),
                      );
                    }),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: isSubmitting ? null : submit,
                        icon: const Icon(Icons.ios_share_rounded),
                        label: Text(
                          isSubmitting
                              ? 'Creating secure QR...'
                              : 'Share Secure QR (15 min)',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final profile = ref.watch(currentUserProfileProvider).valueOrNull;
    final publicProfileUrl = _publicProfileUrl(profile?.id);
    final specialtyShowcaseAsync = ref.watch(patientSpecialtyShowcaseProvider);
    final name = profile?.fullName ?? 'Patient';
    const fallbackBannerItems = <BannerSlideItem>[
      BannerSlideItem(
        title: 'Connected Healthcare',
        subtitle: 'Appointments, labs, and scans in one timeline.',
        assetPath: AppAssets.logo,
        gradientColors: [Color(0xFF0F4C81), Color(0xFF1E8BC3)],
      ),
      BannerSlideItem(
        title: 'Secure Medical Access',
        subtitle: 'Share your QR with approved doctors only.',
        assetPath: AppAssets.logo,
        gradientColors: [Color(0xFF0B3A5B), Color(0xFF2A7C8C)],
      ),
      BannerSlideItem(
        title: 'Care Team Messaging',
        subtitle: 'Talk to your doctor with real-time updates.',
        assetPath: AppAssets.logo,
        gradientColors: [Color(0xFF224C7A), Color(0xFF3AA7A3)],
      ),
    ];

    return GradientScaffold(
      bottomNavigationBar: const PatientBottomNavBar(currentIndex: 0),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.welcomePatient(name),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Specialties Spotlight',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const MedLinkBannerSlider(items: fallbackBannerItems),
            const SizedBox(height: 12),
            specialtyShowcaseAsync.when(
              loading: () => const SizedBox(
                height: 210,
                child: Center(
                  child: CircularProgressIndicator(color: Colors.white70),
                ),
              ),
              error: (_, _) => const SizedBox.shrink(),
              data: (items) {
                if (items.isEmpty) return const SizedBox.shrink();
                return GridView.builder(
                  itemCount: items.length.clamp(0, 6),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.15,
                  ),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _SpecialtyQuickCard(
                      name: item.name,
                      imageUrl: item.imageUrl,
                      onTap: () {
                        ref.read(patientHospitalSearchProvider.notifier).state =
                            '';
                        ref
                                .read(
                                  patientHospitalSpecializationFilterProvider
                                      .notifier,
                                )
                                .state =
                            item.id;
                        ref
                                .read(
                                  patientHospitalSpecializationNameProvider
                                      .notifier,
                                )
                                .state =
                            item.name;
                        context.go(AppRoutes.patientHospitals);
                      },
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 14),
            GlassCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your Medical QR',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Share securely with approved doctors.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.all(8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _showFullScreenQr(
                        context,
                        qrData: publicProfileUrl,
                        title: 'Patient QR',
                      ),
                      child: QrImageView(
                        data: publicProfileUrl,
                        size: 78,
                        backgroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: profile?.id == null
                          ? null
                          : () async {
                              try {
                                final tokenUrl = await _createSecureTokenUrl(
                                  patientId: profile!.id,
                                );
                                if (tokenUrl == null) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Could not create secure link for download.',
                                        ),
                                      ),
                                    );
                                  }
                                  return;
                                }
                                if (!context.mounted) return;
                                await _downloadQr(context, tokenUrl);
                              } catch (error) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Download failed: $error'),
                                    ),
                                  );
                                }
                              }
                            },
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('Download QR'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: profile?.id == null
                          ? null
                          : () async {
                              try {
                                final tokenUrl = await _createSecureTokenUrl(
                                  patientId: profile!.id,
                                );
                                if (tokenUrl == null) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Could not create secure link for opening URL.',
                                        ),
                                      ),
                                    );
                                  }
                                  return;
                                }
                                if (!context.mounted) return;
                                await _openQrUrl(context, tokenUrl);
                              } catch (error) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Open URL failed: $error'),
                                    ),
                                  );
                                }
                              }
                            },
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: const Text('Open QR URL'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: profile?.id == null
                          ? null
                          : () => _openShareSettingsDialog(
                              context,
                              patientId: profile!.id,
                            ),
                      icon: const Icon(Icons.ios_share_rounded),
                      label: const Text('Share QR (Choose Data + 15m)'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const GlassCard(
              child: _InfoTile(
                title: 'Medical Summary',
                content:
                    'No active diagnosis updates yet. Your doctor notes and records will appear here.',
                icon: Icons.favorite_rounded,
              ),
            ),
            const SizedBox(height: 14),
            const GlassCard(
              child: _InfoTile(
                title: 'Insurance',
                content: 'Provider: Not linked yet',
                icon: Icons.health_and_safety_rounded,
              ),
            ),
            const SizedBox(height: 20),
            GlassCard(
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.event_note_rounded,
                      color: Colors.white,
                    ),
                    title: const Text(
                      'Appointments',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'Track upcoming visits and statuses',
                      style: TextStyle(color: Colors.white70),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white70,
                    ),
                    onTap: () => context.go(AppRoutes.patientAppointments),
                  ),
                  const Divider(color: Colors.white24),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.local_hospital_rounded,
                      color: Colors.white,
                    ),
                    title: const Text(
                      'Hospitals & Doctors',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'Browse hospitals by specialty and book appointments',
                      style: TextStyle(color: Colors.white70),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white70,
                    ),
                    onTap: () => context.go(AppRoutes.patientHospitals),
                  ),
                  const Divider(color: Colors.white24),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.timeline_rounded,
                      color: Colors.white,
                    ),
                    title: const Text(
                      'Medical Timeline',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'View prescriptions, labs, scans and records',
                      style: TextStyle(color: Colors.white70),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white70,
                    ),
                    onTap: () => context.go(AppRoutes.patientTimeline),
                  ),
                  const Divider(color: Colors.white24),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.chat_rounded,
                      color: Colors.white,
                    ),
                    title: const Text(
                      'Conversations',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'Chat with your care team',
                      style: TextStyle(color: Colors.white70),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white70,
                    ),
                    onTap: () => context.go(AppRoutes.patientConversations),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            GlassCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.settings_rounded,
                  color: Colors.white,
                ),
                title: Text(
                  l10n.patientSettingsTileTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  l10n.patientSettingsTileSubtitle,
                  style: const TextStyle(color: Colors.white70),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white70,
                ),
                onTap: () => context.push(AppRoutes.settings),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.title,
    required this.content,
    required this.icon,
  });

  final String title;
  final String content;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Colors.white),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                content,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.86)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SpecialtyQuickCard extends StatelessWidget {
  const _SpecialtyQuickCard({
    required this.name,
    required this.imageUrl,
    required this.onTap,
  });

  final String name;
  final String? imageUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            colors: [Color(0xFF0D3B72), Color(0xFF2196C5)],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.24),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (imageUrl != null && imageUrl!.trim().isNotEmpty)
                Image.network(
                  imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, error, stackTrace) =>
                      const SizedBox.shrink(),
                ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x22000000), Color(0xB3122C54)],
                  ),
                ),
              ),
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: Colors.white70,
                      size: 14,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
