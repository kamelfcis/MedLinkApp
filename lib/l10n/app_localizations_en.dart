// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get settingsTitle => 'Settings';

  @override
  String get profileTitle => 'Profile';

  @override
  String get languageLabel => 'Language';

  @override
  String get englishLabel => 'English';

  @override
  String get arabicLabel => 'Arabic';

  @override
  String get openProfile => 'Open profile';

  @override
  String get emailLabel => 'Email';

  @override
  String get roleLabel => 'Role';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get signOut => 'Sign Out';

  @override
  String get fullNameLabel => 'Full name';

  @override
  String get phoneNumberLabel => 'Phone number';

  @override
  String get nationalIdLabel => 'National ID';

  @override
  String get insuranceProviderLabel => 'Insurance provider';

  @override
  String get mohLicenseNumberLabel => 'MOH license number';

  @override
  String get specializationLabel => 'Specialization';

  @override
  String get nationalIdRequired => 'National ID is required.';

  @override
  String get mohLicenseRequired => 'MOH license number is required.';

  @override
  String get fullNameRequired => 'Full name is required.';

  @override
  String get invalidPhoneNumber => 'Please enter a valid phone number.';

  @override
  String get profileUpdatedSuccess => 'Profile updated successfully.';

  @override
  String get pushNotificationsLabel => 'Push notifications';

  @override
  String get pushNotificationsSubtitle => 'Get reminders for appointments and updates';

  @override
  String get emailNotificationsLabel => 'Email updates';

  @override
  String get emailNotificationsSubtitle => 'Receive account and medical alerts by email';

  @override
  String get biometricLoginLabel => 'Biometric login';

  @override
  String get biometricLoginSubtitle => 'Unlock quickly with fingerprint/face ID';

  @override
  String get privacyPolicyLabel => 'Privacy policy';

  @override
  String get privacyPolicySubtitle => 'Learn how your health data is protected';

  @override
  String get helpSupportLabel => 'Help and support';

  @override
  String get helpSupportSubtitle => 'Contact support and FAQs';

  @override
  String get aboutAppLabel => 'About MedLink';

  @override
  String get homeTab => 'Home';

  @override
  String get appointmentsTab => 'Appointments';

  @override
  String get timelineTab => 'Timeline';

  @override
  String get chatsTab => 'Chats';

  @override
  String welcomePatient(Object name) {
    return 'Welcome, $name';
  }

  @override
  String welcomeDoctor(Object name) {
    return 'Welcome, Dr. $name';
  }

  @override
  String get patientSettingsTileTitle => 'Settings';

  @override
  String get patientSettingsTileSubtitle => 'Manage profile and language';

  @override
  String get doctorSettingsTileTitle => 'Settings';

  @override
  String get doctorSettingsTileSubtitle => 'Manage account and language';
}
