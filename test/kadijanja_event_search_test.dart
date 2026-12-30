import 'package:flutter_test/flutter_test.dart';
import 'package:hodi_app/screens/kadijanja/models/event_model.dart';

void main() {
  test('Event search checks name, code, venue and date case-insensitively', () {
    final event = EventModel(id: 10, name: 'Harusi ya Neema', code: 'KJ01',
      venue: 'Mlimani City', date: '2027-01-03');
    expect(event.matches(' neema '), isTrue);
    expect(event.matches('kj01'), isTrue);
    expect(event.matches('MLIMANI'), isTrue);
    expect(event.matches('2027-01'), isTrue);
    expect(event.matches('Arusha'), isFalse);
    expect(event.matches(''), isTrue);
  });
  test('Management permission defaults to false and is supplied by the API', () {
    final row = {'id':'7','event_name':'Event','event_code':'X'};
    expect(EventModel.fromJson(row).canManage, isFalse);
    expect(EventModel.fromJson({...row,'can_manage':true}).canManage, isTrue);
    expect(EventModel.fromJson(row).id, 7);
  });
}
