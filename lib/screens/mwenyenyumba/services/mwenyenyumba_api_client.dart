import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../providers/auth_provider.dart';
import 'mwenyenyumba_access_service.dart';

/// Business requests only: constructing this client never makes a request.
class MwenyenyumbaApiClient {
  final AuthProvider auth;
  final http.Client? transport;
  const MwenyenyumbaApiClient(this.auth, {this.transport});

  Future<dynamic> request(String method, List<String> segments,
      {Map<String, String>? query, Map<String, dynamic>? body}) async {
    final token = auth.token;
    if (token == null || token.trim().isEmpty || RegExp(r'\s').hasMatch(token)) {
      throw const MwenyenyumbaAccessException(401, 'INVALID_TOKEN', 'Please sign in again.');
    }
    if (!const {'GET', 'POST', 'PUT', 'DELETE', 'PATCH'}.contains(method) ||
        segments.isEmpty || segments.any((s) => s.isEmpty || s == '.' || s == '..' || s.contains('/') || s.contains('\\'))) {
      throw ArgumentError('Invalid API route or method');
    }
    final sessionUri = MwenyenyumbaAccessService().sessionUri;
    final base = sessionUri.replace(pathSegments: sessionUri.pathSegments.take(sessionUri.pathSegments.length - 2));
    final uri = base.replace(pathSegments: [...base.pathSegments, ...segments], queryParameters: query);
    final client = transport ?? http.Client();
    try {
      final req = http.Request(method, uri)..followRedirects = false
        ..headers.addAll({'Authorization': 'Bearer $token', 'Accept': 'application/json'});
      if (body != null) {
        req.headers['Content-Type'] = 'application/json';
        req.body = jsonEncode(body);
      }
      final response = await client.send(req).then(http.Response.fromStream).timeout(const Duration(seconds: 20));
      if (auth.token != token) {
        throw const MwenyenyumbaAccessException(0, 'SESSION_CHANGED', 'Your session changed. Please retry.');
      }
      final status = response.statusCode;
      if (status == 401) {
        // Do not clear a shared SuperApp session based on a mini-app response.
        throw const MwenyenyumbaAccessException(401, 'INVALID_TOKEN', 'Your session expired. Please sign in again.');
      }
      if (status == 204) return null;
      dynamic data;
      try { data = jsonDecode(response.body); } on FormatException { /* Never expose raw server output. */ }
      if (status >= 200 && status < 300 && (data is Map || data is List) && !(data is Map && data['success'] == false)) return data;
      final message = switch (status) {
        403 => 'You do not have access to this action.',
        404 => 'The requested record was not found.',
        409 => 'The request conflicts with the current account or record.',
        422 => 'Please check the information entered.',
        429 => 'Too many requests. Please try again shortly.',
        >= 300 && < 400 => 'Unexpected server redirect.',
        _ => 'Unable to complete the request. Please retry.',
      };
      throw MwenyenyumbaAccessException(status, 'HTTP_$status', message);
    } on MwenyenyumbaAccessException { rethrow; }
    on TimeoutException { throw const MwenyenyumbaAccessException(0, 'TIMEOUT', 'The request timed out.'); }
    on http.ClientException { throw const MwenyenyumbaAccessException(0, 'NETWORK_ERROR', 'Check your connection and retry.'); }
    finally { if (transport == null) client.close(); }
  }
}
