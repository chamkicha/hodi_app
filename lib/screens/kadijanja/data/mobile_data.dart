import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/api.dart';
import '../models/event_model.dart';

/// One pooled transport. Cache only lightweight reads, never check-in/billing state.
class MobileData {
  static final http.Client client = http.Client();
  static String? _scope;
  static int _generation = 0;
  static List<EventModel>? _events;
  static DateTime? _loadedAt;
  static Future<List<EventModel>>? _pending;

  static void clearSession() {
    _scope = null;
    invalidateEvents();
  }

  static void invalidateEvents() {
    _generation++;
    _events = null;
    _loadedAt = null;
    _pending = null;
  }

  static void _checkScope(String token) {
    if (_scope != token) {
      clearSession();
      _scope = token;
    }
  }

  static Map<String,String> headers(String token) => {
    'Authorization': 'Bearer $token', 'Accept':'application/json',
    'Content-Type':'application/json',
  };

  static Future<Map<String,dynamic>> request(
    String token, String path, {String method='GET',
    Map<String,String>? query, Map<String,dynamic>? body, Duration timeout=const Duration(seconds:25)}) async {
    if (token.isEmpty) throw StateError('Please sign in again.');
    final uri = Uri.parse('${Api.baseUrl}/mobile/$path').replace(queryParameters: query);
    final h = headers(token);
    final response = await (switch (method) {
      'POST' => client.post(uri,headers:h,body:jsonEncode(body)),
      'PATCH' => client.patch(uri,headers:h,body:jsonEncode(body)),
      'DELETE' => client.delete(uri,headers:h),
      _ => client.get(uri,headers:h),
    }).timeout(timeout);
    Map<String,dynamic> data = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String,dynamic>) data=decoded;
    } catch (_) {}
    if (response.statusCode<200 || response.statusCode>=300) {
      throw Exception(data['message']?.toString() ?? 'Request failed (HTTP ${response.statusCode}).');
    }
    if (data['statusCode'] != 200) throw Exception(data['message'] ?? 'Invalid mobile API response.');
    return data;
  }

  static Future<List<EventModel>> events(String token, {bool force=false}) async {
    _checkScope(token);
    if (force) invalidateEvents();
    if (_events != null && _loadedAt != null &&
        DateTime.now().difference(_loadedAt!) < const Duration(seconds:30)) {
      return List<EventModel>.of(_events!);
    }
    if (_pending != null) return List<EventModel>.of(await _pending!);
    final generation = _generation;
    final future = request(token,'events').then((data) {
      final result = (data['data'] as List).map((e)=>EventModel.fromJson(Map<String,dynamic>.from(e))).toList();
      if (_scope != token || generation != _generation) throw StateError('Event request superseded.');
      _events=result;
      _loadedAt=DateTime.now();
      return result;
    });
    _pending=future;
    try { return List<EventModel>.of(await future); }
    finally { if (identical(_pending,future)) _pending=null; }
  }

  // Public reference data only; no user, contacts, token, card or payment information on disk.
  static Future<List<List<dynamic>>> metadata(String token) async {
    final prefs = await SharedPreferences.getInstance();
    final key=Api.sessionKey('kj_reference_metadata_v1');
    try {
      final data=jsonDecode(prefs.getString(key) ?? '{}') as Map;
      final stamp=DateTime.tryParse(data['at']?.toString() ?? '');
      if (stamp != null && DateTime.now().difference(stamp).abs()<const Duration(hours:24)) {
        final types=List<dynamic>.from(data['types'] as List);
        final regions=List<dynamic>.from(data['regions'] as List);
        if(types.isNotEmpty && regions.isNotEmpty) return [types,regions];
      }
    } catch (_) {}
    final replies=await Future.wait(['event-types','regions'].map((path)=>
      client.post(Uri.parse('${Api.baseUrl}/$path'),headers:headers(token))
        .timeout(const Duration(seconds:15))));
    final result=replies.map((r) {
      if(r.statusCode!=200) throw StateError('Unable to load event options.');
      return List<dynamic>.from(jsonDecode(r.body)['data'] as List);
    }).toList();
    if(result.any((x)=>x.isEmpty)) throw StateError('No event options.');
    await prefs.setString(key,jsonEncode({'at':DateTime.now().toIso8601String(),'types':result[0],'regions':result[1]}));
    return result;
  }
}
