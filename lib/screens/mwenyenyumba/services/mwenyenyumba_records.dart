import '../models/mwenyenyumba_page.dart';
import 'mwenyenyumba_api_client.dart';
import 'mwenyenyumba_access_service.dart';

enum MwenyenyumbaResource { properties, units, tenants, leases }

class MwenyenyumbaRecords {
  final MwenyenyumbaApiClient client;
  const MwenyenyumbaRecords(this.client);

  Future<MwenyenyumbaPage<T>> list<T>(MwenyenyumbaResource resource, T Function(Map<String, dynamic>) decode, {int page = 1, int perPage = 25, String search = ''}) async {
    final response = await client.request('GET', ['v1', 'records', resource.name], query: {'page': '$page', 'per_page': '$perPage', if (search.trim().isNotEmpty) 'search': search.trim()});
    try {
      return MwenyenyumbaPage<T>.fromJson(response, decode);
    } on FormatException {
      throw const MwenyenyumbaAccessException(0, 'INVALID_RESPONSE', 'Unexpected server response. Please retry.');
    } on TypeError {
      throw const MwenyenyumbaAccessException(0, 'INVALID_RESPONSE', 'Unexpected server response. Please retry.');
    }
  }
}
