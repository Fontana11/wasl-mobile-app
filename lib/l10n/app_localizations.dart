/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/l10n/app_localizations.dart
 * Exact Purpose: Instant bilingual (Arabic RTL / English LTR) dictionary for
 *   every screen, alert, tier, and Egyptian emergency label in Wasl.
 * Connected Files & Dependencies: Consumed by AppStateProvider and all UI screens.
 * Key Classes: AppStrings.
 * =============================================================================
 */

class AppStrings {
  final bool isArabic;
  const AppStrings(this.isArabic);

  String get appName => isArabic ? 'وصل' : 'Wasl';
  String get tagline => isArabic
      ? 'الذكاء الاصطناعي الصوتي والاهتزازي للصم وضعاف السمع'
      : 'AI Acoustic-to-Haptic Companion';

  // Navigation
  String get navHome => isArabic ? 'الرئيسية' : 'Home';
  String get navBand => isArabic ? 'السوار' : 'Band';
  String get navSounds => isArabic ? 'الأصوات' : 'Sounds';
  String get navSos => isArabic ? 'طوارئ' : 'SOS';
  String get navTools => isArabic ? 'أدوات' : 'Tools';

  // Home Dashboard
  String get protectionActive => isArabic ? 'الحماية الذكية نشطة' : 'Smart Guard Active';
  String get protectionPaused => isArabic ? 'الحماية متوقفة' : 'Smart Guard Paused';
  String get bandConnected => isArabic ? 'السوار متصل' : 'Band Connected';
  String get bandDisconnected => isArabic ? 'السوار غير متصل' : 'Band Disconnected';
  String get phoneMicGuard => isArabic ? 'حماية مايك الهاتف' : 'Phone Mic Guard';
  String get wristbandStream => isArabic ? 'بث السوار الذكي' : 'Wristband Stream';
  String get focusMode => isArabic ? 'وضع التركيز / السينما' : 'Focus / Cinema Mode';
  String get focusModeDesc => isArabic
      ? 'كتم التنبيهات العادية مع إبقاء إنذار الخطر نشطاً'
      : 'Suppress Tier 2/3 alerts, keep Tier 1 Danger active';
  String get batteryLevel => isArabic ? 'بطارية السوار' : 'Band Battery';
  String get obstacleRadar => isArabic ? 'رادار العوائق' : 'Obstacle Radar';
  String get safeStreak => isArabic ? 'سلسلة الأمان' : 'Safety Streak';
  String get days => isArabic ? 'أيام' : 'Days';
  String get ambientDb => isArabic ? 'مستوى الضوضاء' : 'Ambient Noise';
  String get recentAlerts => isArabic ? 'أحدث التنبيهات' : 'Recent Detections';
  String get medicalIdBtn => isArabic ? 'الهوية الطبية' : 'Medical ID';
  String get bedsideBtn => isArabic ? 'الوضع الليلي' : 'Bedside';

  // Tiers
  String get tier1Title => isArabic ? 'صوت عادي (الفئة 1)' : 'Tier 1 — Normal';
  String get tier2Title => isArabic ? 'تنبيه متوسط (الفئة 2)' : 'Tier 2 — Attention';
  String get tier3Title => isArabic ? 'خطر حرج (الفئة 3)' : 'Tier 3 — Danger';
  String get tier0Title => isArabic ? 'صمت وهدوء' : 'Silence';

  // Device Pairing & Anti-Loss
  String get scanDevices => isArabic ? 'بحث عن سوار وصل' : 'Scan for Wasl Band';
  String get scanning => isArabic ? 'جاري البحث بالرادار...' : 'Scanning Radar...';
  String get pairConnect => isArabic ? 'اتصال' : 'Pair & Connect';
  String get disconnect => isArabic ? 'قطع الاتصال' : 'Disconnect';
  String get findMyBand => isArabic ? 'ابحث عن السوار (اهتزاز + إضاءة)' : 'Find My Wasl Band';
  String get outOfRangeTitle => isArabic ? 'تحذير: السوار خارج النطاق!' : 'Wasl Band Out of Range!';
  String get lastKnownGps => isArabic ? 'آخر موقع GPS مسجل' : 'Last-Known GPS Location';

  // Custom Sounds
  String get customSoundsTitle => isArabic ? 'الأصوات الشخصية المخصصة' : 'Custom Personal Sounds';
  String get recordSample => isArabic ? 'تسجيل عينة (2 ثانية)' : 'Record Sample (2s)';
  String get enrollSound => isArabic ? 'حفظ الصوت' : 'Enroll Sound';

  // Egyptian Emergency & SOS
  String get egyptEmergency => isArabic ? 'طوارئ مصر الرسمية' : 'Egypt Official Emergency';
  String get police122 => isArabic ? 'النجدة (122)' : 'Police (122)';
  String get ambulance123 => isArabic ? 'الإسعاف (123)' : 'Ambulance (123)';
  String get fire180 => isArabic ? 'المطافئ (180)' : 'Fire Dept (180)';
  String get guardiansTitle => isArabic ? 'جهات اتصال الطوارئ' : 'Emergency Guardians';
  String get addGuardian => isArabic ? 'إضافة رقم مصري' : 'Add Egyptian Number';
  String get autoSosTitle => isArabic ? 'النداء التلقائي للطوارئ (SOS)' : 'Auto-SOS Countdown';
  String get imSafeCancel => isArabic ? 'أنا بخير — إلغاء' : "I'M SAFE — CANCEL";

  // Tools
  String get hapticStudio => isArabic ? 'استوديو الاهتزاز' : 'Haptic DJ Studio';
  String get quickCards => isArabic ? 'بطاقات التواصل السريع' : 'Quick Street Cards';
  String get syncWebsite => isArabic ? 'مزامنة مع موقع وصل' : 'Sync with Wasl Website';
}
