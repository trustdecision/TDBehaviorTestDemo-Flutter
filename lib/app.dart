import 'package:flutter/material.dart';
import 'package:tdbehavior/tdbehavior.dart';

import 'pages/login_page.dart';
import 'theme.dart';

class TDBehaviorTestDemo extends StatelessWidget {
  const TDBehaviorTestDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return TDBehaviorWidget(
      key: const Key('root_layout'),
      child: MaterialApp(
        title: 'TDBehavior Test Demo',
        debugShowCheckedModeBanner: false,
        theme: buildDemoTheme(),
        navigatorObservers: [TDBehaviorWidget.getRouteObserver()],
        home: const LoginPage(),
      ),
    );
  }
}
