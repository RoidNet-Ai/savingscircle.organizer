/// Central app configuration. Nothing app-specific is hardcoded elsewhere.
class AppConfig {
  static const String appNameEn = 'Savings Circle & Jamiya';
  static const String appNameAr = 'جمعية - تنظيم الجمعيات المالية';
  static const String packageName = 'com.roidnet.savingscircle.organizer';

  static String get packageSuffix =>
      packageName.replaceFirst('com.roidnet.', '');

  // Feature flags
  static const bool supportsHuawei = false;
  static const bool isReligiousApp = false;
  static const String appStoreId = '6839987551';

  // Branding & contacts
  static String get roidnetUrl =>
      'https://roidnet.com/?utm_source=$packageSuffix';
  static const String supportEmail = 'info@roidnet.com';
  static const String developerName = 'RoidNet';
  static const String whatsappNumber = '+963933025098';
  static const String contactPhone = '+963 933 025 098';

  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get ourAppsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';
  static String get whatsappChannelUrl =>
      'https://roidnet.com/l/wa-channel/?utm_source=$packageSuffix';

  static String getWhatsappUrl(String languageCode) {
    final appName = languageCode == 'ar' ? appNameAr : appNameEn;
    final message = switch (languageCode) {
      'ar' =>
        'السلام عليكم، أنا قادم من تطبيق ($appName) وأرغب في الاستفسار عن خدمات تطوير التطبيقات مخصصة.',
      'fr' =>
        'Bonjour, je viens de l\'application ($appName) et je souhaite me renseigner sur le développement d\'applications sur mesure.',
      'es' =>
        'Hola, vengo de la app ($appName) y quiero información sobre el desarrollo de apps a medida.',
      _ =>
        'Hello, I am coming from ($appName) app and I want to inquire about custom app development services.',
    };
    return 'https://wa.me/${whatsappNumber.replaceAll('+', '').replaceAll(' ', '')}?text=${Uri.encodeComponent(message)}&utm_source=$packageSuffix';
  }

  static String get appStoreUrl => appStoreId.isEmpty
      ? playStoreUrl
      : 'https://apps.apple.com/app/id$appStoreId?utm_source=$packageSuffix';
  static String get playStoreUrl =>
      'https://play.google.com/store/apps/details?id=$packageName&utm_source=$packageSuffix';

  // Standard RoidNet settings/contact config (skills: roidnet-standards)
  static const String feedbackCollection = 'feedback';
  static String get iqraUrl =>
      'https://roidnet.com/links/iqra.html?utm_source=$packageSuffix';
}
