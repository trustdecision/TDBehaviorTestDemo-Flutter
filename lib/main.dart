import 'package:flutter/widgets.dart';

import 'app.dart';
import 'sdk_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const sdkEnabled = bool.fromEnvironment(
    'TD_PERF_SDK_ENABLED',
    defaultValue: true,
  );
  if (sdkEnabled) {
    await SdkClient.instance.initializeAndStart();
  }
  runApp(const TDBehaviorTestDemo());
}
