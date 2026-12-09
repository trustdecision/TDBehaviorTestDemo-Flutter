import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:tdbehavior/tdbehavior.dart';
import 'package:trustdevice_pro_plugin/trustdevice_pro_plugin.dart';

import 'demo_config.dart';

class SdkClient extends ChangeNotifier {
  SdkClient._();

  static final instance = SdkClient._();

  final TrustdeviceProPlugin _plugin = TrustdeviceProPlugin(TDBehavior());
  bool _initialized = false;
  bool _busy = false;
  String? _initializationError;
  String _version = 'loading';

  bool get busy => _busy;
  String get sdkStatus {
    final behaviorVersion = 'Behavior SDK ${TDBehavior.internalVersion}';
    return _initializationError == null
        ? '$behaviorVersion · MobRisk $_version'
        : '$behaviorVersion\nSDK initialization failed: $_initializationError';
  }

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await _plugin.initWithOptions({
        'partner': DemoConfig.partner,
        'appKey': DemoConfig.appKey,
        // MobRisk 5.x uses a lowercase country code to select its service host.
        // Pass both names for compatibility with old and new plugin versions.
        'country': DemoConfig.countryCode,
        'dataCenter': DemoConfig.countryCode,
        'language': 'en',
        'showReadyPage': false,
        'showSuccessResultPage': false,
        'showFailResultPage': false,
        'behaviorHttpTimeOut': DemoConfig.behaviorHttpTimeout,
        'behaviorCollectTimeOut': DemoConfig.behaviorCollectTimeout,
        'behaviorKeepNaviInfo': DemoConfig.behaviorKeepNaviInfo,
      });
      _version = await _plugin.getSDKVersion();
      _initialized = true;
      _initializationError = null;
    } catch (error) {
      _initializationError = error.toString();
    }
    notifyListeners();
  }

  void start() {
    if (_initialized) _plugin.start();
  }

  Future<String> collectAndQuery() => _runExclusive(() async {
    if (!_initialized) {
      throw StateError(_initializationError ?? 'The SDK is not initialized.');
    }
    final collected = await _plugin.collect();
    if (collected['code'] != 0) {
      throw StateError(
        'Collection failed (${collected['code']}): ${collected['msg']}',
      );
    }
    final behavior = collected['payload']?.toString();
    if (behavior == null || behavior.isEmpty) {
      throw StateError('The collection result does not contain behavior data.');
    }
    final blackBox = await _plugin.getBlackBox();
    if (blackBox.isEmpty) {
      throw StateError('The SDK returned an empty black box.');
    }
    final response = await http
        .post(
          Uri.parse(DemoConfig.riskUrl).replace(
            queryParameters: {
              'partner_code': DemoConfig.partner,
              'partner_key': DemoConfig.partnerKey,
            },
          ),
          headers: const {
            'Content-Type': 'application/json; charset=UTF-8',
            'Accept': 'application/json',
          },
          body: jsonEncode({'black_box': blackBox, 'behavior': behavior}),
        )
        .timeout(DemoConfig.httpTimeout);
    return _validatedJson(response, 'Risk');
  });

  Future<Map<String, dynamic>> collectOnly() async {
    if (!_initialized) {
      throw StateError(_initializationError ?? 'The SDK is not initialized.');
    }
    return _plugin.collect();
  }

  Future<String> requestLivenessLicense() => _runExclusive(() async {
    final response = await http
        .post(
          Uri.parse(DemoConfig.livenessLicenseUrl).replace(
            queryParameters: {
              'partner_code': DemoConfig.partner,
              'partner_key': DemoConfig.partnerKey,
            },
          ),
          headers: const {
            'Content-Type': 'application/json; charset=UTF-8',
            'Accept': 'application/json',
          },
          body: jsonEncode({'session_duration': '86400'}),
        )
        .timeout(DemoConfig.httpTimeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'Liveness license service returned HTTP ${response.statusCode}.',
      );
    }
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final license = body['license']?.toString() ?? '';
    if (license.isEmpty) {
      throw StateError('The liveness server returned an empty license.');
    }
    return license;
  });

  Future<Map<dynamic, dynamic>> showLiveness(String license) {
    final result = Completer<Map<dynamic, dynamic>>();
    _plugin.showLiveness(
      license,
      TDLivenessCallback(
        onSuccess: result.complete,
        onFailed: (value) => result.completeError(
          StateError('Liveness failed: ${jsonEncode(value)}'),
        ),
      ),
    );
    return result.future;
  }

  void stop() {
    if (_initialized) _plugin.stop();
  }

  Future<T> _runExclusive<T>(Future<T> Function() operation) async {
    if (_busy) throw StateError('Another SDK request is in progress.');
    _busy = true;
    notifyListeners();
    try {
      return await operation();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  String _validatedJson(http.Response response, String service) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        '$service service returned HTTP ${response.statusCode}.\n${response.body}',
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is Map) {
      final code = decoded['code']?.toString();
      if (code != null && code != '200' && code != '000') {
        throw StateError(
          '$service query failed: ${decoded['message'] ?? 'Unknown error'}',
        );
      }
    }
    return const JsonEncoder.withIndent('  ').convert(decoded);
  }
}
