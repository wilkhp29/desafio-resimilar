import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_response_validator.dart';

class ApiFailure implements Exception {
  const ApiFailure(
    this.status,
    this.code,
    this.message, {
    this.retryAfter,
    this.details = const {},
  });
  final int status;
  final String code;
  final String message;
  final int? retryAfter;
  final Map<String, dynamic> details;

  bool get isOffline => status == 0 || (status == 502 && code.isEmpty);
  bool get isUnauthorized => status == 401;
  bool get updateRequired => status == 426;
}

class ApiClient {
  ApiClient({http.Client? client, this.retryDelay = const Duration(seconds: 2)})
    : _client = client ?? http.Client();
  final http.Client _client;
  final Duration retryDelay;
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://216.238.107.65',
  );
  static const candidateKey = String.fromEnvironment('CANDIDATE_KEY');
  static const appVersion = '1.0.0';

  Future<dynamic> get(
    String path, {
    String? bearer,
    Map<String, String>? headers,
  }) => _send('GET', path, bearer: bearer, headers: headers);

  Future<dynamic> post(String path, {String? bearer, Object? body}) =>
      _send('POST', path, bearer: bearer, body: body);

  Future<dynamic> put(String path, {String? bearer, Object? body}) =>
      _send('PUT', path, bearer: bearer, body: body);

  Future<dynamic> _send(
    String method,
    String path, {
    String? bearer,
    Object? body,
    Map<String, String>? headers,
    int retryCount = 0,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final requestHeaders = <String, String>{
      'X-Candidate-Key': candidateKey,
      'X-App-Version': appVersion,
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (bearer != null && bearer.isNotEmpty)
        'Authorization': 'Bearer $bearer',
      ...?headers,
    };
    try {
      final request = http.Request(method, uri)..headers.addAll(requestHeaders);
      if (body != null) request.body = jsonEncode(body);
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 20));
      final response = await http.Response.fromStream(
        streamed,
      ).timeout(const Duration(seconds: 20));
      if (response.statusCode == 204) return null;
      dynamic data;
      if (response.body.isNotEmpty) {
        try {
          data = jsonDecode(response.body);
        } on FormatException {
          throw ApiFailure(
            response.statusCode,
            response.statusCode == 502 ? '' : 'invalid_response',
            '',
          );
        }
      }
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final responseType = const ApiResponseValidator().forEndpoint(
          method,
          path,
        );
        if (responseType != null) {
          const ApiResponseValidator().validate(responseType, data);
        }
        return data;
      }
      final object = data is Map<String, dynamic> ? data : <String, dynamic>{};
      final retry =
          response.headers['retry-after'] ?? object['retry_after']?.toString();
      final retrySeconds = int.tryParse(retry ?? '');
      if (response.statusCode == 429 && retryCount == 0) {
        await Future<void>.delayed(
          retrySeconds == null ? retryDelay : Duration(seconds: retrySeconds),
        );
        return await _send(
          method,
          path,
          bearer: bearer,
          body: body,
          headers: headers,
          retryCount: 1,
        );
      }
      throw ApiFailure(
        response.statusCode,
        object['error']?.toString() ?? '',
        object['message']?.toString() ?? '',
        retryAfter: retrySeconds,
        details: object,
      );
    } on ApiFailure {
      rethrow;
    } on TimeoutException {
      throw const ApiFailure(0, 'timeout', '');
    } on FormatException {
      throw const ApiFailure(502, 'invalid_response', '');
    } catch (_) {
      throw const ApiFailure(0, 'network', '');
    }
  }
}
