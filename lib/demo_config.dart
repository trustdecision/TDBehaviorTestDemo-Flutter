import 'dart:io';

class DemoConfig {
  DemoConfig._();

  static const partner = '';
  static const partnerKey = '';
  static const androidAppKey = '';
  static const iosAppKey = '';
  static const country = '';
  static String get countryCode => country.toLowerCase();

  static String get appKey {
    if (Platform.isAndroid) return androidAppKey;
    if (Platform.isIOS) return iosAppKey;
    throw UnsupportedError(
      'TDBehavior Test Demo only supports Android and iOS.',
    );
  }

  static const behaviorHttpTimeout = 15.0;
  static const behaviorCollectTimeout = 0.5;
  static const behaviorKeepNaviInfo = false;
  static const httpTimeout = Duration(seconds: 15);
  static const privacyPolicyUrl = 'https://trustdecision.com/privacy-policy';

  static String get riskUrl => 'https://$countryCode.apitd.net/device/v3';
  static String get livenessLicenseUrl =>
      'https://$countryCode-credit.apitd.net/verification/kyc/sdk/liveness/license/v1';
}
