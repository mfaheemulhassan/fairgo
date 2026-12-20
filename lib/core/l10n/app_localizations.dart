import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

/// Lightweight English + Urdu localization with full RTL support.
class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('en'));
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('ur'),
  ];

  bool get isUrdu => locale.languageCode == 'ur';

  String _t(String en, String ur) => isUrdu ? ur : en;

  // Brand & common
  String get appName => 'FairGo';
  String get tagline => _t('Your ride. Your fair price.', 'آپ کی سواری، آپ کی مناسب قیمت');
  String get next => _t('Next', 'آگے');
  String get skip => _t('Skip', 'چھوڑیں');
  String get getStarted => _t('Get Started', 'شروع کریں');
  String get cancel => _t('Cancel', 'منسوخ کریں');
  String get confirm => _t('Confirm', 'تصدیق کریں');
  String get retry => _t('Retry', 'دوبارہ کوشش کریں');
  String get save => _t('Save', 'محفوظ کریں');
  String get done => _t('Done', 'مکمل');
  String get back => _t('Back', 'واپس');
  String get loading => _t('Loading...', 'لوڈ ہو رہا ہے...');
  String get signOut => _t('Sign Out', 'سائن آؤٹ');
  String get currency => 'PKR';

  // Onboarding
  String get onboard1Title => _t('Name Your Fair Price', 'اپنی مناسب قیمت خود طے کریں');
  String get onboard1Body => _t(
        'Propose a fare based on real distance & ETA. Nearby drivers accept or counter-offer in seconds.',
        'فاصلے اور وقت کی بنیاد پر اپنا کرایہ تجویز کریں۔ قریبی ڈرائیورز فوراً قبول یا جوابی پیشکش کرتے ہیں۔',
      );
  String get onboard2Title => _t('Verified Drivers, Safer Rides', 'تصدیق شدہ ڈرائیورز، محفوظ سفر');
  String get onboard2Body => _t(
        'Only verified, online drivers can send offers. Track live location, share trip details, and access SOS anytime.',
        'صرف تصدیق شدہ ڈرائیورز ہی پیشکش بھیج سکتے ہیں۔ لائیو لوکیشن ٹریک کریں اور ہنگامی SOS استعمال کریں۔',
      );
  String get onboard3Title => _t('Zero Hidden Fees', 'کوئی چھپے ہوئے چارجز نہیں');
  String get onboard3Body => _t(
        'See exact route, transparent pricing breakdown, and driver ratings before you accept any offer.',
        'کسی بھی پیشکش کو قبول کرنے سے پہلے مکمل راستہ، کرایے کی تفصیل اور ڈرائیور کی ریٹنگ دیکھیں۔',
      );

  // Auth
  String get welcomeBack => _t('Welcome back', 'خوش آمدید');
  String get createAccount => _t('Create account', 'اکاؤنٹ بنائیں');
  String get signIn => _t('Sign In', 'سائن ان');
  String get signUp => _t('Sign Up', 'سائن اپ');
  String get email => _t('Email', 'ای میل');
  String get password => _t('Password', 'پاس ورڈ');
  String get fullName => _t('Full Name', 'پورا نام');
  String get phoneNumber => _t('Phone Number', 'فون نمبر');
  String get continueWithGoogle => _t('Continue with Google', 'گوگل کے ساتھ جاری رکھیں');
  String get continueDemo => _t('Try Demo Mode', 'ڈیمو موڈ آزمائیں');
  String get noAccount => _t("Don't have an account?", 'اکاؤنٹ نہیں ہے؟');
  String get haveAccount => _t('Already have an account?', 'پہلے سے اکاؤنٹ ہے؟');
  String get orDivider => _t('OR', 'یا');

  // Roles
  String get chooseRole => _t('How will you use FairGo?', 'آپ FairGo کیسے استعمال کریں گے؟');
  String get roleSubtitle => _t(
        'You can update your profile anytime.',
        'آپ کسی بھی وقت اپنا پروفائل تبدیل کر سکتے ہیں۔',
      );
  String get passenger => _t('Passenger', 'مسافر');
  String get passengerDesc => _t(
        'Book rides at your fair price & track drivers live.',
        'اپنی مناسب قیمت پر سواری بک کریں اور ڈرائیور کو لائیو ٹریک کریں۔',
      );
  String get driver => _t('Driver', 'ڈرائیور');
  String get driverDesc => _t(
        'Receive ride requests, send offers & earn transparently.',
        'سواری کی درخواستیں وصول کریں اور شفاف آمدنی کمائیں۔',
      );

  // Profile
  String get profile => _t('Profile', 'پروفائل');
  String get editProfile => _t('Edit Profile', 'پروفائل میں ترمیم');
  String get darkMode => _t('Dark Mode', 'ڈارک موڈ');
  String get language => _t('Language', 'زبان');
  String get demoDataTools => _t('Demo Data & Debug Tools', 'ڈیمو ڈیٹا اور ڈیبگ ٹولز');

  // Ride flow
  String get whereTo => _t('Where are you going?', 'آپ کہاں جانا چاہتے ہیں؟');
  String get pickupLocation => _t('Pickup location', 'پک اپ مقام');
  String get dropoffLocation => _t('Search destination...', 'منزل تلاش کریں...');
  String get suggestedFairPrice => _t('Suggested fair price', 'تجویز کردہ مناسب کرایہ');
  String get yourOffer => _t('Your offer', 'آپ کی پیشکش');
  String get requestRide => _t('Request Ride', 'سواری کی درخواست کریں');
  String get findingDrivers => _t('Waiting for driver offers...', 'ڈرائیورز کی پیشکشوں کا انتظار ہے...');
  String get incomingOffers => _t('Driver Offers', 'ڈرائیورز کی پیشکشیں');
  String get accept => _t('Accept', 'قبول کریں');
  String get decline => _t('Decline', 'رد کریں');
  String get cancelRide => _t('Cancel Ride', 'سواری منسوخ کریں');
  String get paymentMethod => _t('Payment', 'ادائیگی');
  String get cash => _t('Cash', 'نقد');
  String get walletSoon => _t('Wallet (Soon)', 'والٹ (جلد)');
  String get driverArriving => _t('Driver is on the way', 'ڈرائیور آ رہا ہے');
  String get rideInProgress => _t('Ride in progress', 'سفر جاری ہے');
  String get rideCompleted => _t('Ride completed', 'سفر مکمل ہو گیا');
  String get rideCancelled => _t('Ride cancelled', 'سفر منسوخ ہو گیا');
  String get sos => _t('SOS', 'SOS');
  String get noOffersYet => _t(
        'Nearby verified drivers are reviewing your fare.',
        'قریبی تصدیق شدہ ڈرائیورز آپ کا کرایہ دیکھ رہے ہیں۔',
      );
  String get simulateOffer => _t('Simulate Driver Offer', 'ڈیمو پیشکش بھیجیں');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'en' || locale.languageCode == 'ur';

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(AppLocalizations(locale));
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
