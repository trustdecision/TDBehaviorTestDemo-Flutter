import 'package:flutter_test/flutter_test.dart';
import 'package:tdbehavior_test_demo_flutter/demo_config.dart';

void main() {
  test('country-dependent endpoints use the normalized country code', () {
    expect(DemoConfig.countryCode, 'sg');
    expect(DemoConfig.riskUrl, 'https://sg.apitd.net/device/v3');
    expect(
      DemoConfig.livenessLicenseUrl,
      'https://sg-credit.apitd.net/verification/kyc/sdk/liveness/license/v1',
    );
  });
}
