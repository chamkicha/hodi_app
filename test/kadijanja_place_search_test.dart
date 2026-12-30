import 'package:flutter_test/flutter_test.dart';
import 'package:hodi_app/screens/kadijanja/events/place_search_field.dart';

void main() {
  test('map location is optional on event and church', () {
    expect(PlaceSearchField.validManualLink('', allowCoordinates: true), isTrue);
    expect(PlaceSearchField.validManualLink('', allowCoordinates: false), isTrue);
    expect(PlaceSearchField.validManualLink('Sinza mkuu', allowCoordinates: true), isFalse);
  });
  test('manual coordinates are bounded and only allowed for venue', () {
    expect(PlaceSearchField.validManualLink('-6.8, 39.2', allowCoordinates: true), isTrue);
    expect(PlaceSearchField.validManualLink('-6.8, 39.2', allowCoordinates: false), isFalse);
    expect(PlaceSearchField.validManualLink('91, 39.2', allowCoordinates: true), isFalse);
    expect(PlaceSearchField.validManualLink('6, 181', allowCoordinates: true), isFalse);
  });
  test('map links reject invalid schemes and credentials', () {
    expect(PlaceSearchField.validManualLink('https://maps.app.goo.gl/example', allowCoordinates: false), isTrue);
    expect(PlaceSearchField.validManualLink('http://maps.google.com/example', allowCoordinates: false), isFalse);
    expect(PlaceSearchField.validManualLink('https://user:password@maps.google.com/', allowCoordinates: true), isFalse);
    expect(PlaceSearchField.validManualLink('javascript:alert(1)', allowCoordinates: true), isFalse);
  });
  test('place selection preserves ID and encoded text', () {
    final url = PlaceSearchField.mapsUrl('test-place-id', 'Mlimani City & Hall')!;
    final parsed = Uri.parse(url);
    expect(parsed.host, 'www.google.com');
    expect(parsed.queryParameters['query_place_id'], 'test-place-id');
    expect(parsed.queryParameters['query'], 'Mlimani City & Hall');
    expect(parsed.queryParameters['api'], '1');
  });
  test('long descriptions retain a short URL fitted to the existing column', () {
    final url = PlaceSearchField.mapsUrl('test-place-id', List.filled(400, 'A').join())!;
    expect(url.length, lessThanOrEqualTo(255));
    expect(Uri.parse(url).queryParameters['query_place_id'], 'test-place-id');
    expect(PlaceSearchField.mapsUrl(List.filled(400, 'A').join(), 'venue'), isNull);
  });
}
