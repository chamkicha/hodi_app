import 'package:flutter_test/flutter_test.dart';
import 'package:hodi_app/screens/kadijanja/models/event_send_policy.dart';

void main() {
  final now = DateTime.utc(2026, 12, 29, 21, 30); // Dec 30 in Tanzania
  String? check(String date, {bool admin = false, int type = 1}) =>
      EventSendPolicy.rejection(rawDate: date, isAdmin: admin,
          eventType: type, now: now);

  test('normal account cannot send expired event', () {
    expect(check('2026-12-29'), contains('Only administrators'));
  });
  test('administrator can generate or send expired event', () {
    expect(check('2026-12-29', admin: true), isNull);
  });
  test('same-day and future events remain available', () {
    expect(check('2026-12-30'), isNull);
    expect(check('2027-01-01'), isNull);
  });
  test('thank-you messages remain available', () {
    expect(check('2026-12-29', type: 5), isNull);
  });
  test('invalid or missing event date is rejected even for admins', () {
    expect(check('', admin: true), isNotNull);
    expect(check('2026-02-30', admin: true), isNotNull);
  });
  test('server permission flag fails closed', () {
    expect(EventSendPolicy.flag(null), isFalse);
    expect(EventSendPolicy.flag('0'), isFalse);
    expect(EventSendPolicy.flag(true), isTrue);
  });
}
