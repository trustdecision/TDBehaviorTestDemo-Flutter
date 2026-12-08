import 'package:flutter/material.dart';
import 'package:tdbehavior/tdbehavior.dart';

import 'pages/login_page.dart';
import 'pages/performance_lab_page.dart';
import 'theme.dart';

class TDBehaviorTestDemo extends StatelessWidget {
  const TDBehaviorTestDemo({super.key});

  static const _performanceAutorun = bool.fromEnvironment('TD_PERF_AUTORUN');

  @override
  Widget build(BuildContext context) {
    return TDBehaviorWidget(
      key: const Key('root_layout'),
      child: MaterialApp(
        title: 'TDBehavior Test Demo',
        debugShowCheckedModeBanner: false,
        theme: buildDemoTheme(),
        navigatorObservers: [TDBehaviorWidget.getRouteObserver()],
        home: _performanceAutorun
            ? const PerformanceLabPage()
            : const LoginPage(),
      ),
    );
  }
}
