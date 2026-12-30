import 'package:flutter_test/flutter_test.dart';
import 'package:hodi_app/screens/mwenyenyumba/models/mwenyenyumba_page.dart';

void main() {
  test('decodes typed page and next page metadata', () {
    final page = MwenyenyumbaPage<int>.fromJson({'data': [{'id': 7}], 'meta': {'current_page': 1, 'per_page': 1, 'total': 2, 'last_page': 2}}, (row) => row['id'] as int);
    expect(page.items, [7]);
    expect(page.hasNext, isTrue);
  });
  test('rejects malformed response', () {
    expect(() => MwenyenyumbaPage<int>.fromJson({'data': []}, (row) => 1), throwsFormatException);
  });
}
