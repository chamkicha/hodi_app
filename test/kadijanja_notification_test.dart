import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hodi_app/core/components/app_notification.dart';

void main() {
  testWidgets('single overlay replaces notifications and dismisses after duration', (tester) async {
    late BuildContext page;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
      page = context;
      return const Scaffold(body: Text('Page'));
    })));
    AppNotification.show(page, message: 'Saved', type: AppNotificationType.success);
    AppNotification.show(page, message: 'Saved', type: AppNotificationType.success);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Saved'), findsOneWidget);
    AppNotification.show(page, message: 'Failed', type: AppNotificationType.error);
    await tester.pump();
    expect(find.text('Saved'), findsNothing);
    expect(find.text('Failed'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Failed'), findsNothing);
    AppNotification.dismiss();
  });

  testWidgets('loading remains visible and legacy messages can replace it', (tester) async {
    late BuildContext page;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
      page = context;
      return const Scaffold();
    })));
    AppNotification.show(page, message: 'Working', type: AppNotificationType.loading);
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Working'), findsOneWidget);
    AppNotification.of(page).showSnackBar(const SnackBar(content: Text('Saved successfully')));
    await tester.pump();
    expect(find.text('Working'), findsNothing);
    expect(find.text('Saved successfully'), findsOneWidget);
    AppNotification.dismiss();
    await tester.pump();
  });
}
