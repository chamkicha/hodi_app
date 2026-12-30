import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kDebugMode, debugPrint;
import '../models/mwenyenyumba_session.dart';
import '../../../core/constants/api.dart';

class MwenyenyumbaAccessException implements Exception {
  final int status;
  final String code;
  final String message;
  const MwenyenyumbaAccessException(this.status, this.code, this.message);

  @override
  String toString() => message;
}

/// Reuses AuthProvider.token; never persists, issues, or refreshes a token.
/// Redirects are refused so a Bearer token is not forwarded to a different host.
class MwenyenyumbaAccessService {
  static const defaultBaseUrl = String.fromEnvironment(
    'MWENYENYUMBA_API_URL',
    defaultValue: Api.localAuth
        ? Api.mwenyenyumbaLocalUrl
        : Api.mwenyenyumbaLiveUrl,
  );
  final String baseUrl;
  final http.Client? client;
  const MwenyenyumbaAccessService({this.baseUrl = defaultBaseUrl, this.client});

  Uri get sessionUri {
    final raw = Uri.tryParse(baseUrl.trim());
    final localDebugHttp = kDebugMode && raw != null &&
        raw.scheme == 'http' &&
        const {'127.0.0.1', 'localhost', '::1', '10.0.2.2'}.contains(raw.host) &&
        raw.port == 8001;
    if (raw == null || (raw.scheme != 'https' && !localDebugHttp) || raw.host.isEmpty ||
        raw.userInfo.isNotEmpty || raw.hasQuery || raw.hasFragment) {
      throw const MwenyenyumbaAccessException(0, 'INVALID_CONFIG',
          'Mwenyenyumba requires HTTPS, or a local debug server on port 8001.');
    }
    // Never send a local issuer's token to any other identity environment.
    if (Api.localAuth && raw.toString() != Api.mwenyenyumbaLocalUrl) {
      throw const MwenyenyumbaAccessException(0, 'INVALID_CONFIG',
          'Local HODI Auth requires the local Mwenyenyumba API on port 8001.');
    }
    return raw.replace(path: '${raw.path.replaceFirst(RegExp(r'/+$'), '')}/v1/session');
  }

  Future<MwenyenyumbaSession> initialize(String? sharedToken) async {
    final token = sharedToken?.trim();
    if (token == null || token.isEmpty || RegExp(r'\s').hasMatch(token)) {
      throw const MwenyenyumbaAccessException(401, 'INVALID_TOKEN', 'Sign in to your HODI account.');
    }
    final uri = sessionUri;
    if (kDebugMode) debugPrint('MWENYENYUMBA REQUEST: POST $uri');
    final transport = client ?? http.Client();
    try {
      final request = http.Request('POST', uri)
        ..followRedirects = false
        ..headers.addAll({'Authorization': 'Bearer $token', 'Accept': 'application/json',
          'Content-Type': 'application/json'})
        ..body = '{}';
      final streamed = await transport.send(request).timeout(const Duration(seconds: 20));
      final response = await http.Response.fromStream(streamed).timeout(const Duration(seconds: 20));
      if (kDebugMode) debugPrint('MWENYENYUMBA HTTP STATUS: ${response.statusCode}');
      if (response.statusCode == 200) {
        try {
          final json = jsonDecode(response.body);
          if (json is! Map<String, dynamic>) throw const FormatException('Invalid response.');
          return MwenyenyumbaSession.fromResponse(json);
        } on FormatException {
          throw const MwenyenyumbaAccessException(0, 'INVALID_RESPONSE',
              'Mwenyenyumba returned an unexpected response. Try again after checking the API deployment.');
        }
      }
      String code = 'ACCESS_ERROR';
      try {
        final json = jsonDecode(response.body);
        if (json is Map && json['code'] is String) code = json['code'] as String;
      } on FormatException {
        // Never display raw HTML, server exceptions or token-bearing responses.
      }
      final status = response.statusCode;
      final localRequest = kDebugMode && uri.scheme == 'http';
      final message = switch (status) {
        401 => localRequest
            ? 'HODI could not validate this token. Check that the local API uses the database of the selected HODI Auth server, then sign in again.'
            : 'Your HODI session has expired or is not valid. Sign in again through HODI.',
        403 => 'Your HODI account does not currently have Mwenyenyumba access. Contact your administrator.',
        409 => 'Your account needs attention from the Mwenyenyumba administrator.',
        429 => 'Too many requests. Please try again shortly.',
        503 => 'Mwenyenyumba is unable to verify your account right now. Please retry.',
        404 || 405 || 410 => 'The Mwenyenyumba session endpoint is not deployed at this address.',
        >= 300 && < 400 => 'The server redirected the request. Check the HTTPS API address.',
        _ => 'Unable to open Mwenyenyumba. Please try again.',
      };
      throw MwenyenyumbaAccessException(status, code, message);
    } on MwenyenyumbaAccessException {
      rethrow;
    } on TimeoutException {
      throw const MwenyenyumbaAccessException(0, 'TIMEOUT', 'The connection timed out. Try again.');
    } catch (_) {
      throw const MwenyenyumbaAccessException(0, 'NETWORK_ERROR', 'Could not connect to Mwenyenyumba. Check your connection and retry.');
    } finally {
      if (client == null) transport.close();
    }
  }
}
