import 'dart:async';
import 'dart:typed_data';

import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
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
import '../../domain/entities/sign_up_payload.dart';
import '../../domain/entities/specialization_option.dart';
import '../../domain/entities/user_role.dart';
import '../providers/auth_providers.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({required this.initialRole, super.key});

  final UserRole initialRole;

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nationalIdController = TextEditingController();
  final _licenseController = TextEditingController();
  bool _obscurePassword = true;
  String? _phoneNumber;
  bool _slideFromRight = true;
  String? _selectedSpecializationId;
  Uint8List? _mohLicenseFileBytes;
  String? _mohLicenseFileName;
  String? _mohLicenseMimeType;
  String? _mohLicenseFilePath;
  Uint8List? _profileImageFileBytes;
  String? _profileImageFileName;
  String? _profileImageMimeType;
  String? _profileImageFilePath;
  Uint8List? _insuranceCardFileBytes;
  String? _insuranceCardFileName;
  String? _insuranceCardMimeType;
  String? _insuranceCardFilePath;
  final _imagePicker = ImagePicker();

  late UserRole _role;

  @override
  void initState() {
    super.initState();
    _role = widget.initialRole;
    ref.read(selectedRoleProvider.notifier).state = _role;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _nationalIdController.dispose();
    _licenseController.dispose();
    super.dispose();
  }

  Future<void> _pickLicenseFile() async {
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF0D1F40).withValues(alpha: 0.96),
                const Color(0xFF14325E).withValues(alpha: 0.96),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            boxShadow: [
              BoxShadow(
                color: Colors.cyanAccent.withValues(alpha: 0.1),
                blurRadius: 24,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Upload MOH License',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Choose a source for your license image.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 14),
              _LicenseSourceTile(
                icon: Icons.photo_camera_rounded,
                title: 'Camera',
                subtitle: 'Capture a clear photo now',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickLicenseFromSource(ImageSource.camera);
                },
              ),
              const SizedBox(height: 10),
              _LicenseSourceTile(
                icon: Icons.photo_library_rounded,
                title: 'Gallery',
                subtitle: 'Select an existing image',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickLicenseFromSource(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickProfileImageFile() async {
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF0D1F40).withValues(alpha: 0.96),
                const Color(0xFF14325E).withValues(alpha: 0.96),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            boxShadow: [
              BoxShadow(
                color: Colors.cyanAccent.withValues(alpha: 0.1),
                blurRadius: 24,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Upload Profile Image',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Choose a source for your profile image.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 14),
              _LicenseSourceTile(
                icon: Icons.photo_camera_rounded,
                title: 'Camera',
                subtitle: 'Capture a clear profile photo now',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickProfileImageFromSource(ImageSource.camera);
                },
              ),
              const SizedBox(height: 10),
              _LicenseSourceTile(
                icon: Icons.photo_library_rounded,
                title: 'Gallery',
                subtitle: 'Select an existing profile image',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickProfileImageFromSource(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickProfileImageFromSource(ImageSource source) async {
    final picked = await _imagePicker.pickImage(
      source: source,
      imageQuality: 90,
      maxWidth: 2200,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not read selected image.')),
      );
      return;
    }

    final extension = picked.name.contains('.')
        ? picked.name.split('.').last
        : 'jpg';

    if (!mounted) return;
    setState(() {
      _profileImageFileBytes = bytes;
      _profileImageFileName = picked.name.isEmpty
          ? 'profile_image_${DateTime.now().millisecondsSinceEpoch}.jpg'
          : picked.name;
      _profileImageMimeType = _detectMimeType(extension);
      _profileImageFilePath = picked.path;
    });
  }

  Future<void> _pickLicenseFromSource(ImageSource source) async {
    final picked = await _imagePicker.pickImage(
      source: source,
      imageQuality: 90,
      maxWidth: 2200,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not read selected image.')),
      );
      return;
    }

    final extension = picked.name.contains('.')
        ? picked.name.split('.').last
        : 'jpg';

    if (!mounted) return;
    setState(() {
      _mohLicenseFileBytes = bytes;
      _mohLicenseFileName = picked.name.isEmpty
          ? 'moh_license_${DateTime.now().millisecondsSinceEpoch}.jpg'
          : picked.name;
      _mohLicenseMimeType = _detectMimeType(extension);
      _mohLicenseFilePath = picked.path;
    });
  }

  Future<void> _pickInsuranceCardFile() async {
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final media = MediaQuery.of(sheetContext);
        final bottomInset = media.viewPadding.bottom + 10;
        final compact = media.size.width <= 400;
        return Container(
          margin: EdgeInsets.fromLTRB(
            compact ? 10 : 14,
            12,
            compact ? 10 : 14,
            bottomInset + 6,
          ),
          padding: EdgeInsets.fromLTRB(
            compact ? 14 : 16,
            compact ? 14 : 16,
            compact ? 14 : 16,
            compact ? 16 : 20,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF0D1F40).withValues(alpha: 0.96),
                const Color(0xFF14325E).withValues(alpha: 0.96),
              ],
            ),
            borderRadius: BorderRadius.circular(compact ? 20 : 24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Upload Insurance Card',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Choose a source for your insurance card image.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 14),
              _LicenseSourceTile(
                icon: Icons.photo_camera_rounded,
                title: 'Camera',
                subtitle: 'Capture card image now',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickInsuranceCardFromSource(ImageSource.camera);
                },
              ),
              const SizedBox(height: 10),
              _LicenseSourceTile(
                icon: Icons.photo_library_rounded,
                title: 'Gallery',
                subtitle: 'Select card image from gallery',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickInsuranceCardFromSource(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickInsuranceCardFromSource(ImageSource source) async {
    final picked = await _imagePicker.pickImage(
      source: source,
      imageQuality: 90,
      maxWidth: 2200,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not read selected image.')),
      );
      return;
    }

    final extension = picked.name.contains('.')
        ? picked.name.split('.').last
        : 'jpg';

    if (!mounted) return;
    setState(() {
      _insuranceCardFileBytes = bytes;
      _insuranceCardFileName = picked.name.isEmpty
          ? 'insurance_card_${DateTime.now().millisecondsSinceEpoch}.jpg'
          : picked.name;
      _insuranceCardMimeType = _detectMimeType(extension);
      _insuranceCardFilePath = picked.path;
    });
  }

  String _detectMimeType(String? extension) {
    final ext = (extension ?? '').toLowerCase();
    if (ext == 'pdf') return 'application/pdf';
    if (ext == 'png') return 'image/png';
    if (ext == 'jpg' || ext == 'jpeg') return 'image/jpeg';
    return 'application/octet-stream';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_profileImageFileBytes == null || _profileImageFileName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload profile image.')),
      );
      return;
    }

    if (_role == UserRole.doctor) {
      if (_selectedSpecializationId == null ||
          _selectedSpecializationId!.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select your specialization.')),
        );
        return;
      }

      if (_mohLicenseFileBytes == null || _mohLicenseFileName == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please upload MOH license file.')),
        );
        return;
      }
    } else {
      if (_insuranceCardFileBytes == null || _insuranceCardFileName == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please upload insurance card image.')),
        );
        return;
      }
    }

    final payload = SignUpPayload(
      fullName: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text.trim(),
      phoneNumber: _phoneNumber?.trim() ?? '',
      role: _role,
      nationalId: _role == UserRole.patient
          ? _nationalIdController.text.trim()
          : null,
      mohLicenseNumber: _role == UserRole.doctor
          ? _licenseController.text.trim()
          : null,
      specializationId: _role == UserRole.doctor
          ? _selectedSpecializationId
          : null,
      mohLicenseFileBytes: _role == UserRole.doctor
          ? _mohLicenseFileBytes
          : null,
      mohLicenseFileName: _role == UserRole.doctor ? _mohLicenseFileName : null,
      mohLicenseMimeType: _role == UserRole.doctor ? _mohLicenseMimeType : null,
      mohLicenseFilePath: _role == UserRole.doctor ? _mohLicenseFilePath : null,
      profileImageFileBytes: _profileImageFileBytes,
      profileImageFileName: _profileImageFileName,
      profileImageMimeType: _profileImageMimeType,
      profileImageFilePath: _profileImageFilePath,
      insuranceCardFileBytes: _role == UserRole.patient
          ? _insuranceCardFileBytes
          : null,
      insuranceCardFileName: _role == UserRole.patient
          ? _insuranceCardFileName
          : null,
      insuranceCardMimeType: _role == UserRole.patient
          ? _insuranceCardMimeType
          : null,
      insuranceCardFilePath: _role == UserRole.patient
          ? _insuranceCardFilePath
          : null,
    );

    try {
      await ref.read(authControllerProvider.notifier).signUp(payload);
      if (!mounted) return;
      await _showSuccessAlert(
        title: 'Registration Successful',
        description: 'Your MedLink account has been created.',
      );
      if (!mounted) return;
      if (Supabase.instance.client.auth.currentSession == null) {
        final email = Uri.encodeQueryComponent(_emailController.text.trim());
        context.go('${AppRoutes.login}?email=$email');
        return;
      }
      context.go(AppRoutes.roleResolver);
    } catch (error) {
      final message = error is AppFailure ? error.message : 'Signup failed.';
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
    final specializationsAsync = ref.watch(specializationsProvider);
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
                20,
                horizontalPadding,
                16 + viewInsetsBottom,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 24,
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: Responsive.authCardMaxWidth(context),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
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
                          const SizedBox(height: 10),
                          Text(
                                'Create Account',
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
                          const SizedBox(height: 10),
                          SegmentedButton<UserRole>(
                            segments: const [
                              ButtonSegment(
                                value: UserRole.patient,
                                icon: Icon(Icons.person_rounded),
                                label: Text('Patient'),
                              ),
                              ButtonSegment(
                                value: UserRole.doctor,
                                icon: Icon(Icons.medical_services_rounded),
                                label: Text('Doctor'),
                              ),
                            ],
                            selected: {_role},
                            style: ButtonStyle(
                              foregroundColor: WidgetStateProperty.all(
                                Colors.white,
                              ),
                              backgroundColor: WidgetStateProperty.all(
                                Colors.white.withValues(alpha: 0.12),
                              ),
                            ),
                            onSelectionChanged: (value) {
                              final newRole = value.first;
                              setState(() {
                                _slideFromRight = newRole == UserRole.doctor;
                                _role = newRole;
                                if (_role == UserRole.patient) {
                                  _selectedSpecializationId = null;
                                  _mohLicenseFileBytes = null;
                                  _mohLicenseFileName = null;
                                  _mohLicenseMimeType = null;
                                }
                              });
                              ref.read(selectedRoleProvider.notifier).state =
                                  _role;
                            },
                          ).animate(delay: 120.ms).fadeIn(duration: 320.ms),
                          SizedBox(
                            height: Responsive.isCompact(context) ? 14 : 18,
                          ),
                          GlassCard(
                                child: Column(
                                  children: [
                                    MedLinkTextField(
                                          controller: _nameController,
                                          label: 'Full Name',
                                          prefixIcon: const Icon(
                                            Icons.person_outline_rounded,
                                            color: Colors.white70,
                                          ),
                                          suffixIcon: const Icon(
                                            Icons.badge_outlined,
                                            color: Colors.white54,
                                            size: 19,
                                          ),
                                          validator: (value) =>
                                              (value == null ||
                                                  value.trim().isEmpty)
                                              ? 'Full name is required'
                                              : null,
                                        )
                                        .animate(delay: 200.ms)
                                        .fadeIn(duration: 320.ms)
                                        .slideY(begin: 0.18, end: 0),
                                    const SizedBox(height: 12),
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
                                            Icons.alternate_email_rounded,
                                            color: Colors.white54,
                                            size: 19,
                                          ),
                                          validator: (value) =>
                                              (value == null ||
                                                  !value.contains('@'))
                                              ? 'Enter a valid email'
                                              : null,
                                        )
                                        .animate(delay: 280.ms)
                                        .fadeIn(duration: 320.ms)
                                        .slideY(begin: 0.18, end: 0),
                                    const SizedBox(height: 12),
                                    IntlPhoneField(
                                          initialCountryCode: 'EG',
                                          disableLengthCheck: false,
                                          style: const TextStyle(
                                            color: Colors.white,
                                          ),
                                          dropdownTextStyle: const TextStyle(
                                            color: Colors.white,
                                          ),
                                          dropdownIcon: const Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            color: Colors.white70,
                                          ),
                                          decoration: const InputDecoration(
                                            labelText: 'Phone Number',
                                            hintText: '10XXXXXXXX',
                                            labelStyle: TextStyle(
                                              color: Colors.white70,
                                            ),
                                            hintStyle: TextStyle(
                                              color: Colors.white60,
                                            ),
                                          ),
                                          onChanged: (phone) {
                                            _phoneNumber = phone.completeNumber;
                                          },
                                          validator: (phone) {
                                            if (phone == null ||
                                                phone.completeNumber
                                                    .trim()
                                                    .isEmpty) {
                                              return 'Phone number is required';
                                            }
                                            return null;
                                          },
                                        )
                                        .animate(delay: 320.ms)
                                        .fadeIn(duration: 320.ms)
                                        .slideY(begin: 0.18, end: 0),
                                    const SizedBox(height: 12),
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
                                        .animate(delay: 360.ms)
                                        .fadeIn(duration: 320.ms)
                                        .slideY(begin: 0.18, end: 0),
                                    const SizedBox(height: 12),
                                    InkWell(
                                      onTap: _pickProfileImageFile,
                                      borderRadius: BorderRadius.circular(18),
                                      child: Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 14,
                                        ),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              Colors.white.withValues(
                                                alpha: 0.12,
                                              ),
                                              Colors.white.withValues(
                                                alpha: 0.06,
                                              ),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                          border: Border.all(
                                            color: Colors.white.withValues(
                                              alpha: 0.28,
                                            ),
                                          ),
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
                                                    'Upload Profile Image',
                                                style: TextStyle(
                                                  color: Colors.white.withValues(
                                                    alpha:
                                                        _profileImageFileName ==
                                                            null
                                                        ? 0.74
                                                        : 0.96,
                                                  ),
                                                  fontWeight:
                                                      _profileImageFileName ==
                                                          null
                                                      ? FontWeight.w500
                                                      : FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            if (_profileImageFileName != null)
                                              const Icon(
                                                Icons.check_circle_rounded,
                                                color: Colors.greenAccent,
                                                size: 20,
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 420,
                                      ),
                                      switchInCurve: Curves.easeOutCubic,
                                      switchOutCurve: Curves.easeInCubic,
                                      transitionBuilder: (child, animation) {
                                        final begin = Offset(
                                          _slideFromRight ? 0.3 : -0.3,
                                          0,
                                        );
                                        final slide = Tween<Offset>(
                                          begin: begin,
                                          end: Offset.zero,
                                        ).animate(animation);
                                        return FadeTransition(
                                          opacity: animation,
                                          child: SlideTransition(
                                            position: slide,
                                            child: child,
                                          ),
                                        );
                                      },
                                      child: _RoleSpecificField(
                                        key: ValueKey<UserRole>(_role),
                                        role: _role,
                                        specializationsAsync:
                                            specializationsAsync,
                                        selectedSpecializationId:
                                            _selectedSpecializationId,
                                        onSpecializationChanged: (value) {
                                          setState(() {
                                            _selectedSpecializationId = value;
                                          });
                                        },
                                        onPickLicenseFile: _pickLicenseFile,
                                        onPickInsuranceCardFile:
                                            _pickInsuranceCardFile,
                                        pickedLicenseName: _mohLicenseFileName,
                                        pickedInsuranceCardName:
                                            _insuranceCardFileName,
                                        nationalIdController:
                                            _nationalIdController,
                                        licenseController: _licenseController,
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    MedLinkButton(
                                          label: 'Sign Up',
                                          icon: Icons.verified_user_rounded,
                                          isLoading: isLoading,
                                          onPressed: _submit,
                                        )
                                        .animate(delay: 490.ms)
                                        .fadeIn(duration: 320.ms),
                                  ],
                                ),
                              )
                              .animate(delay: 180.ms)
                              .fadeIn(duration: 360.ms)
                              .scale(
                                begin: const Offset(0.98, 0.98),
                                end: const Offset(1, 1),
                              ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: () => context.go(AppRoutes.login),
                            child: const Text(
                              'Already have an account? Login',
                              style: TextStyle(color: Colors.white),
                            ),
                          ).animate(delay: 560.ms).fadeIn(duration: 300.ms),
                          const SizedBox(height: 28),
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

class _RoleSpecificField extends StatelessWidget {
  const _RoleSpecificField({
    super.key,
    required this.role,
    required this.specializationsAsync,
    required this.selectedSpecializationId,
    required this.onSpecializationChanged,
    required this.onPickLicenseFile,
    required this.onPickInsuranceCardFile,
    required this.pickedLicenseName,
    required this.pickedInsuranceCardName,
    required this.nationalIdController,
    required this.licenseController,
  });

  final UserRole role;
  final AsyncValue<List<SpecializationOption>> specializationsAsync;
  final String? selectedSpecializationId;
  final ValueChanged<String?> onSpecializationChanged;
  final Future<void> Function() onPickLicenseFile;
  final Future<void> Function() onPickInsuranceCardFile;
  final String? pickedLicenseName;
  final String? pickedInsuranceCardName;
  final TextEditingController nationalIdController;
  final TextEditingController licenseController;

  @override
  Widget build(BuildContext context) {
    if (role == UserRole.patient) {
      return Column(
        children: [
          MedLinkTextField(
            controller: nationalIdController,
            label: 'National ID',
            prefixIcon: const Icon(
              Icons.credit_card_rounded,
              color: Colors.white70,
            ),
            suffixIcon: const Icon(
              Icons.qr_code_scanner_rounded,
              color: Colors.white54,
              size: 19,
            ),
            validator: (value) => (value == null || value.trim().isEmpty)
                ? 'National ID is required'
                : null,
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: onPickInsuranceCardFile,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.12),
                    Colors.white.withValues(alpha: 0.06),
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.upload_file_rounded, color: Colors.white70),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      pickedInsuranceCardName ?? 'Upload Insurance Card',
                      style: TextStyle(
                        color: Colors.white.withValues(
                          alpha: pickedInsuranceCardName == null ? 0.74 : 0.96,
                        ),
                        fontWeight: pickedInsuranceCardName == null
                            ? FontWeight.w500
                            : FontWeight.w700,
                      ),
                    ),
                  ),
                  if (pickedInsuranceCardName != null)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Colors.greenAccent,
                      size: 20,
                    ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        MedLinkTextField(
          controller: licenseController,
          label: 'MOH License Number',
          prefixIcon: const Icon(
            Icons.verified_user_outlined,
            color: Colors.white70,
          ),
          suffixIcon: const Icon(
            Icons.assignment_turned_in_outlined,
            color: Colors.white54,
            size: 19,
          ),
          validator: (value) => (value == null || value.trim().isEmpty)
              ? 'License number is required'
              : null,
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Specialization',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.86),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 8),
        specializationsAsync.when(
          loading: () => const LinearProgressIndicator(minHeight: 2),
          error: (error, stackTrace) => const Text(
            'Could not load specializations right now.',
            style: TextStyle(color: Colors.white70),
          ),
          data: (specializations) => SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: specializations.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final item = specializations[index];
                final isSelected = selectedSpecializationId == item.id;
                return ChoiceChip(
                  avatar: item.imageUrl != null && item.imageUrl!.trim().isNotEmpty
                      ? CircleAvatar(
                          radius: 11,
                          backgroundColor: Colors.white,
                          child: ClipOval(
                            child: Image.network(
                              item.imageUrl!,
                              width: 22,
                              height: 22,
                              fit: BoxFit.cover,
                              errorBuilder: (_, error, stackTrace) =>
                                  const Icon(
                                    Icons.medical_services_rounded,
                                    size: 14,
                                    color: Color(0xFF2B3E57),
                                  ),
                            ),
                          ),
                        )
                      : const CircleAvatar(
                          radius: 11,
                          backgroundColor: Colors.white,
                          child: Icon(
                            Icons.medical_services_rounded,
                            size: 14,
                            color: Color(0xFF2B3E57),
                          ),
                        ),
                  label: Text(item.name),
                  selected: isSelected,
                  showCheckmark: true,
                  checkmarkColor: const Color(0xFF062A11),
                  labelStyle: TextStyle(
                    color: isSelected
                        ? const Color(0xFF062A11)
                        : const Color(0xFF1B2B3A),
                    fontWeight: FontWeight.w700,
                  ),
                  side: BorderSide(
                    color: isSelected
                        ? Colors.greenAccent.withValues(alpha: 0.95)
                        : const Color(0xFFBFD7EC),
                  ),
                  backgroundColor: const Color(0xFFEAF5FF),
                  selectedColor: Colors.greenAccent.withValues(alpha: 0.92),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  onSelected: (_) => onSpecializationChanged(item.id),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: onPickLicenseFile,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.12),
                  Colors.white.withValues(alpha: 0.06),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
              boxShadow: [
                BoxShadow(
                  color: Colors.tealAccent.withValues(alpha: 0.08),
                  blurRadius: 14,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(Icons.upload_file_rounded, color: Colors.white70),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    pickedLicenseName ?? 'Upload MOH License (Camera/Gallery)',
                    style: TextStyle(
                      color: Colors.white.withValues(
                        alpha: pickedLicenseName == null ? 0.74 : 0.96,
                      ),
                      fontWeight: pickedLicenseName == null
                          ? FontWeight.w500
                          : FontWeight.w700,
                    ),
                  ),
                ),
                if (pickedLicenseName != null)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Colors.greenAccent,
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LicenseSourceTile extends StatelessWidget {
  const _LicenseSourceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: Colors.cyanAccent),
              ),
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
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.white70,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
