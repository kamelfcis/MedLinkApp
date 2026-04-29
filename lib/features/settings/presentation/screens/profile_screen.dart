import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:medlink/l10n/app_localizations.dart';

import '../../../../core/utils/responsive.dart';
import '../../../../shared/widgets/app_loading_indicator.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';
import '../../../../shared/widgets/medlink_button.dart';
import '../../../../shared/widgets/medlink_text_field.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _roleController = TextEditingController();
  final _nationalIdController = TextEditingController();
  final _insuranceController = TextEditingController();
  final _licenseController = TextEditingController();
  String? _selectedSpecializationId;
  List<int>? _profileImageBytes;
  String? _profileImageFileName;
  String? _profileImageMimeType;
  List<int>? _mohLicenseBytes;
  String? _mohLicenseFileName;
  String? _mohLicenseMimeType;
  List<int>? _insuranceCardBytes;
  String? _insuranceCardFileName;
  String? _insuranceCardMimeType;
  bool _initialized = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _roleController.dispose();
    _nationalIdController.dispose();
    _insuranceController.dispose();
    _licenseController.dispose();
    super.dispose();
  }

  String _detectMimeType(String? extension) {
    final ext = (extension ?? '').toLowerCase();
    if (ext == 'png') return 'image/png';
    if (ext == 'jpg' || ext == 'jpeg') return 'image/jpeg';
    return 'application/octet-stream';
  }

  Future<void> _pickDoctorLicense() async {
    if (!mounted) return;
    final picker = ImagePicker();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final media = MediaQuery.of(sheetContext);
        final compact = media.size.width <= 400;
        final bottomInset = media.viewPadding.bottom + 10;
        return Container(
          margin: EdgeInsets.fromLTRB(
            compact ? 10 : 14,
            12,
            compact ? 10 : 14,
            bottomInset + 6,
          ),
          padding: EdgeInsets.all(compact ? 14 : 16),
          decoration: BoxDecoration(
            color: const Color(0xFF102345),
            borderRadius: BorderRadius.circular(compact ? 18 : 20),
            border: Border.all(color: Colors.white24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  Icons.photo_camera_rounded,
                  color: Colors.white,
                ),
                title: const Text(
                  'Camera',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  final image = await picker.pickImage(
                    source: ImageSource.camera,
                    imageQuality: 90,
                  );
                  if (image == null || !mounted) return;
                  final bytes = await image.readAsBytes();
                  final ext = image.name.contains('.')
                      ? image.name.split('.').last
                      : 'jpg';
                  setState(() {
                    _mohLicenseBytes = bytes;
                    _mohLicenseFileName = image.name;
                    _mohLicenseMimeType = _detectMimeType(ext);
                  });
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_rounded,
                  color: Colors.white,
                ),
                title: const Text(
                  'Gallery',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  final image = await picker.pickImage(
                    source: ImageSource.gallery,
                    imageQuality: 90,
                  );
                  if (image == null || !mounted) return;
                  final bytes = await image.readAsBytes();
                  final ext = image.name.contains('.')
                      ? image.name.split('.').last
                      : 'jpg';
                  setState(() {
                    _mohLicenseBytes = bytes;
                    _mohLicenseFileName = image.name;
                    _mohLicenseMimeType = _detectMimeType(ext);
                  });
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickProfileImage() async {
    await _pickImageWithSheet(
      title: 'Upload Profile Image',
      onPicked: (bytes, fileName, mimeType) {
        setState(() {
          _profileImageBytes = bytes;
          _profileImageFileName = fileName;
          _profileImageMimeType = mimeType;
        });
      },
    );
  }

  Future<void> _pickInsuranceCardImage() async {
    await _pickImageWithSheet(
      title: 'Upload Insurance Card',
      onPicked: (bytes, fileName, mimeType) {
        setState(() {
          _insuranceCardBytes = bytes;
          _insuranceCardFileName = fileName;
          _insuranceCardMimeType = mimeType;
        });
      },
    );
  }

  Future<void> _pickImageWithSheet({
    required String title,
    required void Function(List<int> bytes, String fileName, String mimeType)
    onPicked,
  }) async {
    if (!mounted) return;
    final picker = ImagePicker();
    Future<void> pick(ImageSource source) async {
      final image = await picker.pickImage(source: source, imageQuality: 90);
      if (image == null || !mounted) return;
      final bytes = await image.readAsBytes();
      final ext = image.name.contains('.') ? image.name.split('.').last : 'jpg';
      onPicked(bytes, image.name, _detectMimeType(ext));
    }

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF102345),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(
                  Icons.photo_camera_rounded,
                  color: Colors.white,
                ),
                title: const Text(
                  'Camera',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  await pick(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_rounded,
                  color: Colors.white,
                ),
                title: const Text(
                  'Gallery',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  await pick(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMediaPreview({
    required String title,
    List<int>? localBytes,
    String? remoteUrl,
    IconData fallbackIcon = Icons.image_outlined,
  }) {
    final hasLocal = localBytes != null && localBytes.isNotEmpty;
    final hasRemote = remoteUrl != null && remoteUrl.trim().isNotEmpty;
    if (!hasLocal && !hasRemote) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: double.infinity,
              height: 160,
              child: hasLocal
                  ? Image.memory(
                      Uint8List.fromList(localBytes),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _mediaFallback(fallbackIcon),
                    )
                  : Image.network(
                      remoteUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _mediaFallback(fallbackIcon),
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mediaFallback(IconData icon) {
    return Container(
      color: Colors.white.withValues(alpha: 0.05),
      alignment: Alignment.center,
      child: Icon(icon, color: Colors.white54, size: 42),
    );
  }

  /// Custom pill — avoids Material 3 [ChoiceChip] surface (often white) on dark UI.
  static const Color _specSelectedFill = Color(0xFF8EF2CC);
  static const Color _specSelectedFg = Color(0xFF062A11);

  Widget _buildSpecializationPill({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        splashColor: Colors.white24,
        highlightColor: Colors.white12,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            // Unselected: fully transparent — only border + text; no white fill.
            color: isSelected ? _specSelectedFill : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isSelected
                  ? _specSelectedFill
                  : Colors.white.withValues(alpha: 0.45),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSelected) ...[
                const Icon(
                  Icons.check_rounded,
                  size: 18,
                  color: _specSelectedFg,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  color: isSelected
                      ? _specSelectedFg
                      : Colors.white.withValues(alpha: 0.88),
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final asyncProfile = ref.watch(currentUserProfileProvider);
    final loading = ref.watch(authControllerProvider).isLoading;
    final specializationsAsync = ref.watch(specializationsProvider);
    final horizontalPadding = Responsive.horizontalPadding(context);
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;

    return GradientScaffold(
      safeArea: false,
      padding: EdgeInsets.zero,
      showPremiumBackground: true,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return asyncProfile.when(
              loading: () => const AppLoadingIndicator(),
              error: (error, stack) => Center(
                child: Text(
                  '$error',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              data: (profile) {
                if (!_initialized && profile != null) {
                  _initialized = true;
                  _fullNameController.text = profile.fullName;
                  _phoneController.text = profile.phoneNumber ?? '';
                  _emailController.text = profile.email ?? '';
                  _roleController.text = profile.role.label;
                  _nationalIdController.text = profile.nationalId ?? '';
                  _insuranceController.text = profile.insuranceProvider ?? '';
                  _licenseController.text = profile.mohLicenseNumber ?? '';
                  _selectedSpecializationId = profile.specializationId;
                }

                final role = profile?.role ?? UserRole.patient;

                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    16,
                    horizontalPadding,
                    16 + viewInsetsBottom,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 24,
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.profileTitle,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 14),
                          GlassCard(
                            child: Column(
                              children: [
                                if ((profile?.email ?? '').isNotEmpty)
                                  MedLinkTextField(
                                    controller: _emailController,
                                    label: l10n.emailLabel,
                                    readOnly: true,
                                    suffixIcon: const Icon(
                                      Icons.email_outlined,
                                      color: Colors.white70,
                                    ),
                                  ),
                                if ((profile?.email ?? '').isNotEmpty)
                                  const SizedBox(height: 12),
                                MedLinkTextField(
                                  controller: _fullNameController,
                                  label: l10n.fullNameLabel,
                                  suffixIcon: const Icon(
                                    Icons.person_outline_rounded,
                                    color: Colors.white70,
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return l10n.fullNameRequired;
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 12),
                                MedLinkTextField(
                                  controller: _roleController,
                                  label: l10n.roleLabel,
                                  readOnly: true,
                                  suffixIcon: const Icon(
                                    Icons.badge_outlined,
                                    color: Colors.white70,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                MedLinkTextField(
                                  controller: _phoneController,
                                  label: l10n.phoneNumberLabel,
                                  keyboardType: TextInputType.phone,
                                  suffixIcon: const Icon(
                                    Icons.phone_outlined,
                                    color: Colors.white70,
                                  ),
                                  validator: (value) {
                                    final trimmed = value?.trim() ?? '';
                                    if (trimmed.isEmpty) return null;
                                    final isValid = RegExp(
                                      r'^\+?[0-9]{7,15}$',
                                    ).hasMatch(trimmed);
                                    if (!isValid) {
                                      return l10n.invalidPhoneNumber;
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 12),
                                InkWell(
                                  onTap: _pickProfileImage,
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.08,
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: Colors.white24),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.account_circle_rounded,
                                          color: Colors.white70,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            _profileImageFileName ??
                                                'Upload profile image',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        if (_profileImageFileName != null)
                                          const Icon(
                                            Icons.check_circle_rounded,
                                            color: Colors.greenAccent,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                if ((_profileImageBytes != null &&
                                        _profileImageBytes!.isNotEmpty) ||
                                    (profile?.profileImageUrl ?? '')
                                        .isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  _buildMediaPreview(
                                    title: 'Profile Image Preview',
                                    localBytes: _profileImageBytes,
                                    remoteUrl: profile?.profileImageUrl,
                                    fallbackIcon: Icons.account_circle_outlined,
                                  ),
                                ],
                                if (role == UserRole.patient) ...[
                                  const SizedBox(height: 12),
                                  MedLinkTextField(
                                    controller: _nationalIdController,
                                    label: l10n.nationalIdLabel,
                                    suffixIcon: const Icon(
                                      Icons.credit_card_rounded,
                                      color: Colors.white70,
                                    ),
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return l10n.nationalIdRequired;
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  MedLinkTextField(
                                    controller: _insuranceController,
                                    label: l10n.insuranceProviderLabel,
                                    suffixIcon: const Icon(
                                      Icons.health_and_safety_outlined,
                                      color: Colors.white70,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  InkWell(
                                    onTap: _pickInsuranceCardImage,
                                    borderRadius: BorderRadius.circular(16),
                                    child: Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.08,
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: Colors.white24,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.badge_rounded,
                                            color: Colors.white70,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              _insuranceCardFileName ??
                                                  'Upload insurance card image',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          if (_insuranceCardFileName != null)
                                            const Icon(
                                              Icons.check_circle_rounded,
                                              color: Colors.greenAccent,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if ((_insuranceCardBytes != null &&
                                          _insuranceCardBytes!.isNotEmpty) ||
                                      (profile?.insuranceCardUrl ?? '')
                                          .isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    _buildMediaPreview(
                                      title: 'Insurance Card Preview',
                                      localBytes: _insuranceCardBytes,
                                      remoteUrl: profile?.insuranceCardUrl,
                                      fallbackIcon: Icons.badge_outlined,
                                    ),
                                  ],
                                ] else ...[
                                  const SizedBox(height: 12),
                                  MedLinkTextField(
                                    controller: _licenseController,
                                    label: l10n.mohLicenseNumberLabel,
                                    suffixIcon: const Icon(
                                      Icons.verified_user_outlined,
                                      color: Colors.white70,
                                    ),
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return l10n.mohLicenseRequired;
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      l10n.specializationLabel,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  specializationsAsync.when(
                                    loading: () =>
                                        const LinearProgressIndicator(
                                          minHeight: 2,
                                        ),
                                    error: (error, stack) => const Text(
                                      'Could not load specializations.',
                                      style: TextStyle(color: Colors.white70),
                                    ),
                                    data: (items) => SizedBox(
                                      height: 44,
                                      child: ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: items.length,
                                        separatorBuilder: (_, _) =>
                                            const SizedBox(width: 8),
                                        itemBuilder: (context, index) {
                                          final item = items[index];
                                          final isSelected =
                                              _selectedSpecializationId ==
                                              item.id;
                                          return _buildSpecializationPill(
                                            label: item.name,
                                            isSelected: isSelected,
                                            onTap: () {
                                              setState(() {
                                                _selectedSpecializationId =
                                                    item.id;
                                              });
                                            },
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  InkWell(
                                    onTap: _pickDoctorLicense,
                                    borderRadius: BorderRadius.circular(16),
                                    child: Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.08,
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: Colors.white24,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.upload_file_rounded,
                                            color: Colors.white70,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              _mohLicenseFileName ??
                                                  'Re-upload doctor license image',
                                              style: TextStyle(
                                                color: Colors.white.withValues(
                                                  alpha: 0.9,
                                                ),
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          if (_mohLicenseFileName != null)
                                            const Icon(
                                              Icons.check_circle_rounded,
                                              color: Colors.greenAccent,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if ((profile?.mohLicenseUrl ?? '')
                                      .isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      'Current license URL:\n${profile!.mohLicenseUrl!}',
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.72,
                                        ),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          MedLinkButton(
                            label: l10n.saveChanges,
                            icon: Icons.save_rounded,
                            isLoading: loading,
                            onPressed: () async {
                              if (!_formKey.currentState!.validate()) return;
                              final messenger = ScaffoldMessenger.of(context);
                              try {
                                await ref
                                    .read(authControllerProvider.notifier)
                                    .updateProfile(
                                      fullName: _fullNameController.text.trim(),
                                      phoneNumber:
                                          _phoneController.text.trim().isEmpty
                                          ? null
                                          : _phoneController.text.trim(),
                                      nationalId: role == UserRole.patient
                                          ? _nationalIdController.text.trim()
                                          : null,
                                      insuranceProvider:
                                          role == UserRole.patient
                                          ? (_insuranceController.text
                                                    .trim()
                                                    .isEmpty
                                                ? null
                                                : _insuranceController.text
                                                      .trim())
                                          : null,
                                      mohLicenseNumber: role == UserRole.doctor
                                          ? _licenseController.text.trim()
                                          : null,
                                      specializationId: role == UserRole.doctor
                                          ? _selectedSpecializationId
                                          : null,
                                      mohLicenseFileBytes:
                                          role == UserRole.doctor
                                          ? _mohLicenseBytes
                                          : null,
                                      mohLicenseFileName:
                                          role == UserRole.doctor
                                          ? _mohLicenseFileName
                                          : null,
                                      mohLicenseMimeType:
                                          role == UserRole.doctor
                                          ? _mohLicenseMimeType
                                          : null,
                                      profileImageBytes: _profileImageBytes,
                                      profileImageFileName:
                                          _profileImageFileName,
                                      profileImageMimeType:
                                          _profileImageMimeType,
                                      insuranceCardFileBytes:
                                          role == UserRole.patient
                                          ? _insuranceCardBytes
                                          : null,
                                      insuranceCardFileName:
                                          role == UserRole.patient
                                          ? _insuranceCardFileName
                                          : null,
                                      insuranceCardMimeType:
                                          role == UserRole.patient
                                          ? _insuranceCardMimeType
                                          : null,
                                    );
                                if (!mounted) return;
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(l10n.profileUpdatedSuccess),
                                  ),
                                );
                              } catch (e) {
                                if (!mounted) return;
                                messenger.showSnackBar(
                                  SnackBar(content: Text('$e')),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
