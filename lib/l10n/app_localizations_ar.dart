// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get profileTitle => 'الملف الشخصي';

  @override
  String get languageLabel => 'اللغة';

  @override
  String get englishLabel => 'الإنجليزية';

  @override
  String get arabicLabel => 'العربية';

  @override
  String get openProfile => 'فتح الملف الشخصي';

  @override
  String get emailLabel => 'البريد الإلكتروني';

  @override
  String get roleLabel => 'الدور';

  @override
  String get saveChanges => 'حفظ التغييرات';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get fullNameLabel => 'الاسم الكامل';

  @override
  String get phoneNumberLabel => 'رقم الهاتف';

  @override
  String get nationalIdLabel => 'الرقم القومي';

  @override
  String get insuranceProviderLabel => 'شركة التأمين';

  @override
  String get mohLicenseNumberLabel => 'رقم ترخيص وزارة الصحة';

  @override
  String get specializationLabel => 'التخصص';

  @override
  String get nationalIdRequired => 'الرقم القومي مطلوب.';

  @override
  String get mohLicenseRequired => 'رقم ترخيص وزارة الصحة مطلوب.';

  @override
  String get fullNameRequired => 'الاسم الكامل مطلوب.';

  @override
  String get invalidPhoneNumber => 'يرجى إدخال رقم هاتف صحيح.';

  @override
  String get profileUpdatedSuccess => 'تم تحديث الملف الشخصي بنجاح.';

  @override
  String get pushNotificationsLabel => 'إشعارات الهاتف';

  @override
  String get pushNotificationsSubtitle => 'استقبل تذكيرات المواعيد والتحديثات';

  @override
  String get emailNotificationsLabel => 'تحديثات البريد الإلكتروني';

  @override
  String get emailNotificationsSubtitle => 'استقبل تنبيهات الحساب والملف الطبي عبر البريد';

  @override
  String get biometricLoginLabel => 'تسجيل الدخول البيومتري';

  @override
  String get biometricLoginSubtitle => 'دخول سريع بالبصمة أو الوجه';

  @override
  String get privacyPolicyLabel => 'سياسة الخصوصية';

  @override
  String get privacyPolicySubtitle => 'تعرّف على كيفية حماية بياناتك الطبية';

  @override
  String get helpSupportLabel => 'المساعدة والدعم';

  @override
  String get helpSupportSubtitle => 'التواصل مع الدعم والأسئلة الشائعة';

  @override
  String get aboutAppLabel => 'حول MedLink';

  @override
  String get homeTab => 'الرئيسية';

  @override
  String get appointmentsTab => 'المواعيد';

  @override
  String get timelineTab => 'السجل';

  @override
  String get chatsTab => 'المحادثات';

  @override
  String welcomePatient(Object name) {
    return 'مرحبا، $name';
  }

  @override
  String welcomeDoctor(Object name) {
    return 'مرحبا دكتور $name';
  }

  @override
  String get patientSettingsTileTitle => 'الإعدادات';

  @override
  String get patientSettingsTileSubtitle => 'إدارة الملف الشخصي واللغة';

  @override
  String get doctorSettingsTileTitle => 'الإعدادات';

  @override
  String get doctorSettingsTileSubtitle => 'إدارة الحساب واللغة';
}
