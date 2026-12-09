import 'package:flutter/material.dart';
import 'package:tdbehavior/tdbehavior.dart';

import 'pages/login_page.dart';
import 'pages/performance_lab_page.dart';
import 'theme.dart';

class TDBehaviorTestDemo extends StatelessWidget {
  const TDBehaviorTestDemo({super.key});

  static const _performanceAutorun = bool.fromEnvironment('TD_PERF_AUTORUN');
  static const _sdkEnabled = bool.fromEnvironment(
    'TD_PERF_SDK_ENABLED',
    defaultValue: true,
  );

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: 'TDBehavior Test Demo',
      debugShowCheckedModeBanner: false,
      theme: buildDemoTheme(),
      navigatorObservers: _sdkEnabled
          ? [TDBehaviorWidget.getRouteObserver()]
          : const [],
      home: _performanceAutorun
          ? const PerformanceLabPage()
          : const LoginPage(),
    );
    if (!_sdkEnabled) return app;
    return TDBehaviorWidget(
      key: const Key('root_layout'),
      autoStart: false,
      autoRegisterNavigatorObserver: false,
      child: app,
    );
  }
}
