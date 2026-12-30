import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hodi_app/screens/kadijanja/designer/card_creation_progress.dart';

void main() {
  testWidgets('Progress follows the current card form step', (tester) async {
    Future<void> show(int step) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(
        body: CardCreationProgress(step: step),
      )));
      await tester.pumpAndSettle();
    }
    await show(1);
    expect(find.text('Step 1 of 2'), findsOneWidget);
    expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, 0.5);
    await show(2);
    expect(find.text('Step 2 of 2'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, 1.0);
    await show(1);
    expect(find.byIcon(Icons.check_rounded), findsNothing);
    expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, 0.5);
  });
}
