import 'package:flutter_test/flutter_test.dart';
import 'package:tdbehavior/tdbehavior.dart';
import 'package:tdbehavior_test_demo_flutter/app.dart';

void main() {
  testWidgets('renders all Android demo entry points', (tester) async {
    await tester.pumpWidget(const TDBehaviorTestDemo());
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Ticket Rush Scene'), findsOneWidget);
    expect(find.text('Face Recognition Scene'), findsOneWidget);
    expect(find.text('Performance Lab'), findsOneWidget);
    expect(
      find.textContaining('Behavior SDK ${TDBehavior.internalVersion}'),
      findsOneWidget,
    );
  });
}
