import 'package:flutter/widgets.dart';

import 'app.dart';
import 'sdk_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SdkClient.instance.initializeAndStart();
  runApp(const TDBehaviorTestDemo());
}
