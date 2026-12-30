import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:hodi_app/providers/auth_provider.dart';
import 'package:hodi_app/core/config/release_features.dart';
import 'package:hodi_app/core/components/locked_feature_badge.dart';
import 'package:hodi_app/screens/profile/profile_view.dart';
import 'package:hodi_app/screens/kadijanja/scan/scan_view.dart';
import 'package:hodi_app/screens/super_app_landing_view.dart';
import 'package:hodi_app/screens/kadijanja/kadijanja_landing.dart';
import 'package:hodi_app/screens/kadijanja/kadijanja_module.dart';
import 'package:hodi_app/screens/kadijanja/reminders/reminders_view.dart';
import 'package:hodi_app/screens/kadijanja/recharge/recharge_view.dart';
import 'package:hodi_app/screens/mwenyenyumba/landing.dart';
import 'package:hodi_app/screens/mwenyenyumba/property_module.dart';
import 'package:hodi_app/screens/mwenyenyumba/widgets/mwenyenyumba_design.dart';
import 'package:hodi_app/screens/login/login_view.dart';

void main() {
  Future<void> mount(WidgetTester tester, AuthProvider auth, Widget home) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: auth,
      child: MaterialApp(home: home),
    ));
    await tester.pump(const Duration(seconds: 2));
  }

  Future<void> finish(WidgetTester tester, AuthProvider auth) async {
    await tester.pumpWidget(const SizedBox.shrink());
    auth.dispose();
  }

  testWidgets('Super App has no global authentication entry gate', (tester) async {
    final auth = AuthProvider();
    await mount(tester, auth, const SuperAppLandingView());
    expect(find.byType(SuperAppLandingView), findsOneWidget);
    expect(find.byKey(const Key('hodi-entry-login')), findsNothing);
    expect(find.byKey(const Key('hodi-entry-guest')), findsNothing);
    expect(find.byType(LoginView), findsNothing);
    await finish(tester, auth);
  });

  test('Only implemented services and Kadijanja tabs are enabled', () {
    expect(ServiceType.hodi.isAvailable, isTrue);
    expect(ServiceType.kadijanja.isAvailable, isTrue);
    expect(ServiceType.hamanamimi.isAvailable, isFalse);
    expect(ServiceType.marketplace.isAvailable, isFalse);
    expect(ReleaseFeatures.discover, isFalse);
    expect(ReleaseFeatures.homeNotifications, isFalse);
    expect(ReleaseFeatures.kadijanjaHowItWorks, isFalse);
    expect(ReleaseFeatures.profileSecurity, isFalse);
    expect(ReleaseFeatures.profileNotifications, isFalse);
    expect(ReleaseFeatures.profileSupport, isFalse);
    expect(ProfileApi.changePassword, isNull);
    for (final i in [0, 1, 2, 3, 6]) {
      expect(ReleaseFeatures.isKadijanjaTabAvailable(i), isTrue);
    }
    for (final i in [-1, 4, 5, 7]) {
      expect(ReleaseFeatures.isKadijanjaTabAvailable(i), isFalse);
    }
  });

  testWidgets('Home keeps planned services visible but disables navigation', (tester) async {
    final auth = AuthProvider();
    await mount(tester, auth, const SuperAppLandingView());
    expect(find.byKey(const Key('service-shortcut-Mwenye Nyumba')), findsOneWidget);
    expect(find.byKey(const Key('service-shortcut-Kadijanja')), findsOneWidget);
    expect(tester.widget<PageView>(find.byType(PageView)).childrenDelegate.estimatedChildCount, ReleaseFeatures.showPlanned ? 4 : 2);
    for (final name in ['Tickets', 'Jikoni', 'Vitu Used', 'Dalali', 'Hamanamimi', 'Jikoni-2']) {
      final shortcut = find.byKey(Key('service-shortcut-$name'));
      expect(shortcut, ReleaseFeatures.showPlanned ? findsOneWidget : findsNothing);
      if (ReleaseFeatures.showPlanned) {
        final ink = find.descendant(of: shortcut, matching: find.byType(InkWell));
        expect(tester.widget<InkWell>(ink).onTap, isNull);
        expect(find.descendant(of: shortcut, matching: find.byType(LockedFeatureBadge)), findsOneWidget);
      }
    }
    expect(find.text('Moro Fest 2026'), findsNothing);
    expect(find.text('PLANNED'), findsNothing);
    if (ReleaseFeatures.showPlanned) {
      final topRow = ['Mwenye Nyumba', 'Kadijanja', 'Tickets', 'Jikoni'];
      final bottomRow = ['Vitu Used', 'Dalali', 'Hamanamimi', 'Jikoni-2'];
      final top = topRow.map((name) => tester.getTopLeft(find.byKey(Key('service-shortcut-$name')))).toList();
      final bottom = bottomRow.map((name) => tester.getTopLeft(find.byKey(Key('service-shortcut-$name')))).toList();
      for (var i = 0; i < 4; i++) {
        expect(top[i].dy, closeTo(top.first.dy, .5));
        expect(bottom[i].dy, closeTo(bottom.first.dy, .5));
        expect(top[i].dx, closeTo(bottom[i].dx, .5));
      }
      expect(bottom.first.dy, greaterThan(top.first.dy));
      final notification = tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.notifications_none_rounded));
      expect(notification.onPressed, isNull);
      final explore = tester.widget<TextButton>(find.widgetWithText(TextButton, 'Explore more'));
      expect(explore.onPressed, isNull);
    }
    if (ReleaseFeatures.showPlanned) {
      final target = find.byKey(const Key('service-shortcut-Tickets'));
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
      expect(find.byType(SuperAppLandingView), findsOneWidget);
      expect(find.byType(LoginView), findsNothing);
    }
    await finish(tester, auth);
  });

  testWidgets('Locked banner retains action label and cannot be tapped', (tester) async {
    if (!ReleaseFeatures.showPlanned) return;
    final auth = AuthProvider();
    await mount(tester, auth, const SuperAppLandingView());
    final carousel = tester.widget<PageView>(find.byType(PageView));
    carousel.controller!.jumpToPage(2);
    await tester.pump(const Duration(milliseconds: 200));
    final button = find.byKey(const Key('service-banner-Hamanamimi'));
    expect(tester.widget<ElevatedButton>(button).onPressed, isNull);
    expect(find.descendant(of: button, matching: find.byType(LockedFeatureBadge)), findsOneWidget);
    expect(find.descendant(of: button, matching: find.text('Book')), findsOneWidget);
    await finish(tester, auth);
  });

  testWidgets('Service search keeps planned results noninteractive', (tester) async {
    final auth = AuthProvider();
    await mount(tester, auth, const SuperAppLandingView());
    await tester.tap(find.byTooltip('Search'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(TextField), 'Jikoni');
    await tester.pump();
    final shortcut = find.byKey(const Key('service-shortcut-Jikoni'));
    expect(shortcut, ReleaseFeatures.showPlanned ? findsOneWidget : findsNothing);
    if (ReleaseFeatures.showPlanned) {
      expect(tester.widget<InkWell>(find.descendant(of: shortcut, matching: find.byType(InkWell))).onTap, isNull);
    }
    await tester.enterText(find.byType(TextField), 'Kadijanja');
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('service-shortcut-Kadijanja')), findsOneWidget);
    expect(find.byKey(const Key('service-shortcut-Mwenye Nyumba')), findsNothing);
    await finish(tester, auth);
  });

  testWidgets('Mwenyenyumba record cards and tables use the same real record actions', (tester) async {
    var action = 0;
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: MwCollection(
      emptyMessage: 'No properties', columns: const ['Units'],
      records: [MwRecord(title: 'Test property', subtitle: 'Test only', icon: Icons.home_work_outlined,
        fields: const {'Units':'4'}, actions: [MwAction('View', Icons.visibility, () => action++)])],
    )))));
    expect(find.text('Test property'), findsOneWidget);
    await tester.tap(find.text('View'));
    expect(action, 1);
    await tester.tap(find.byTooltip('Table'));
    await tester.pump();
    expect(find.byType(DataTable), findsOneWidget);
    expect(find.text('Test property'), findsOneWidget);
    await tester.tap(find.byTooltip('Cards'));
    await tester.pump();
    expect(find.byType(DataTable), findsNothing);
  });

  testWidgets('Planned screens do not show fake guests or point balances if launched directly', (tester) async {
    const reminders = RemindersView(
      eventId: 1,
      eventName: 'Test Event',
    );
    expect(reminders.eventId, 1);
    expect(reminders.eventName, 'Test Event');
    await tester.pumpWidget(const MaterialApp(home: RechargeView()));
    expect(find.text('Wallet · Planned'), findsOneWidget);
    expect(find.text('1,250 Points'), findsNothing);
  });

  testWidgets('Filter panel opens and invokes reset', (tester) async {
    var resets = 0;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: MwFilterPanel(
      active: 1, onReset: () => resets++,
      filters: const [Text('Filter options')],
    ))));
    expect(find.text('1 active'), findsOneWidget);
    await tester.tap(find.text('Filters & sort'));
    await tester.pumpAndSettle();
    expect(find.text('Filter options'), findsOneWidget);
    await tester.tap(find.text('Reset filters'));
    expect(resets, 1);
  });

  testWidgets('Public scanner shortcut requires shared login', (tester) async {
    final auth = AuthProvider();
    await mount(tester, auth, const SuperAppLandingView());
    await tester.tap(find.byKey(const Key('home-kadijanja-scanner')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byType(LoginView), findsOneWidget);
    expect(find.byType(ScanView), findsNothing);
    await finish(tester, auth);
  });

  testWidgets('Kadijanja landing keeps planned help link disabled', (tester) async {
    final auth = AuthProvider();
    await mount(tester, auth, const KadijanjaLandingPage());
    final help = find.widgetWithText(TextButton, 'How it works?');
    expect(help, ReleaseFeatures.showPlanned ? findsOneWidget : findsNothing);
    if (ReleaseFeatures.showPlanned) expect(tester.widget<TextButton>(help).onPressed, isNull);
    expect(find.byKey(const Key('kadijanja-entry-login')), findsOneWidget);
    await finish(tester, auth);
  });

  for (final service in ['kadijanja', 'mwenyenyumba']) {
    final landing = service == 'kadijanja'
        ? const KadijanjaLandingPage()
        : const HodiLandingPage();
    testWidgets('$service Login opens original password form', (tester) async {
      final auth = AuthProvider();
      await mount(tester, auth, landing);
      expect(find.text('Login'), findsOneWidget);
      expect(find.text('Continue as guest'), findsOneWidget);
      final login = find.byKey(Key('$service-entry-login'));
      await tester.ensureVisible(login);
      await tester.tap(login);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byType(LoginView), findsOneWidget);
      expect(find.byType(GuestOtpLoginView), findsNothing);
      expect(find.byKey(const Key('hodi-password-register')), findsOneWidget);
      final guest = find.byKey(const Key('hodi-password-guest'));
      await tester.ensureVisible(guest);
      await tester.tap(guest);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byType(GuestOtpLoginView), findsOneWidget);
      expect(auth.isAuthenticated, isFalse);
      await finish(tester, auth);
    });

    testWidgets('$service guest opens OTP directly with Login and Register links', (tester) async {
      final auth = AuthProvider();
      await mount(tester, auth, landing);
      final guest = find.byKey(Key('$service-entry-guest'));
      await tester.ensureVisible(guest);
      await tester.tap(guest);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byType(GuestOtpLoginView), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Login'), findsOneWidget);
      final register = find.byKey(const Key('hodi-login-register'));
      await tester.ensureVisible(register);
      await tester.tap(register);
      await tester.pump();
      expect(find.text('Continue as guest'), findsOneWidget);
      expect(find.byType(KadijanjaModule), findsNothing);
      expect(find.byType(HodiPropertyModule), findsNothing);
      expect(auth.isAuthenticated, isFalse);
      await finish(tester, auth);
    });
  }
}
