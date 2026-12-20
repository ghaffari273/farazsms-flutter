import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'exceptions.dart';
import 'models.dart';

/// Default Faraz SMS API base URL.
const String farazSmsDefaultBaseUrl = 'https://api.iranpayamak.com';

/// Endpoint paths of the Faraz SMS web service.
class FarazSmsEndpoints {
  static const String simple = '/ws/v1/sms/simple';
  static const String pattern = '/ws/v1/sms/pattern';
  static const String balance = '/ws/v1/account/balance';
  static const String lines = '/ws/v1/lines/accessible';
}

/// Client for the official Faraz SMS REST API.
///
/// Every request is sent to `https://api.iranpayamak.com` with the
/// `Api-Key: <YOUR_API_KEY>` header and JSON bodies.
///
/// ```dart
/// final sms = FarazSmsClient(apiKey: 'YOUR_API_KEY', lineNumber: '90008361');
/// await sms.sendSimple(text: 'Hello', recipients: ['09120000000']);
/// sms.close();
/// ```
///
/// Security note: never embed an API key in a mobile/web app distributed to
/// end users; call your own backend, which then uses this client.
class FarazSmsClient {
  /// API key created in the panel.
  final String apiKey;

  /// Default sender line used when a call does not pass `lineNumber`.
  final String? lineNumber;

  /// Default digit format.
  final NumberFormat numberFormat;

  /// API base URL without a trailing slash.
  final String baseUrl;

  /// Request timeout.
  final Duration timeout;

  final http.Client _http;
  final bool _ownsClient;

  FarazSmsClient({
    required String apiKey,
    this.lineNumber,
    this.numberFormat = NumberFormat.english,
    String baseUrl = farazSmsDefaultBaseUrl,
    this.timeout = const Duration(seconds: 30),
    http.Client? httpClient,
  })  : apiKey = apiKey.trim(),
        baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), ''),
        _http = httpClient ?? http.Client(),
        _ownsClient = httpClient == null {
    if (this.apiKey.isEmpty) {
      throw const FarazSmsConfigurationException(
        'Faraz SMS API key is required. Create an API key in the Faraz SMS panel.',
      );
    }
  }

  /// Send a simple (plain text) SMS — `POST /ws/v1/sms/simple`.
  ///
  /// Provide exactly one of [recipients] or [selectedPhoneBooks].
  Future<SendResponse> sendSimple({
    required String text,
    List<String>? recipients,
    List<PhoneBookSelection>? selectedPhoneBooks,
    String? lineNumber,
    NumberFormat? numberFormat,
    String? schedule,
    String? idempotencyKey,
  }) {
    if (text.isEmpty) {
      throw const FarazSmsConfigurationException(
          'sendSimple: "text" is required.');
    }
    final hasRecipients = recipients != null && recipients.isNotEmpty;
    final hasPhoneBooks =
        selectedPhoneBooks != null && selectedPhoneBooks.isNotEmpty;
    if (!hasRecipients && !hasPhoneBooks) {
      throw const FarazSmsConfigurationException(
        'sendSimple: provide "recipients" or "selectedPhoneBooks".',
      );
    }
    final body = <String, dynamic>{
      'text': text,
      'line_number': _resolveLine(lineNumber, 'sendSimple'),
      'number_format': (numberFormat ?? this.numberFormat).value,
      if (hasRecipients) 'recipients': recipients,
      if (hasPhoneBooks)
        'selectedPhoneBooks':
            selectedPhoneBooks.map((e) => e.toJson()).toList(),
      if (schedule != null) 'schedule': schedule,
    };
    return _send(
      'POST',
      FarazSmsEndpoints.simple,
      body: body,
      idempotencyKey: idempotencyKey,
    ).then((json) => FarazSmsResponse.fromJson(json, SendResult.fromJson));
  }

  /// Send a pattern-based SMS (e.g. OTP) — `POST /ws/v1/sms/pattern`.
  ///
  /// Pattern sending is the fastest and most reliable method.
  Future<SendResponse> sendPattern({
    required String code,
    required String recipient,
    Map<String, Object?> attributes = const {},
    String? lineNumber,
    NumberFormat? numberFormat,
    String? schedule,
    String? idempotencyKey,
  }) {
    if (code.isEmpty) {
      throw const FarazSmsConfigurationException(
          'sendPattern: "code" is required.');
    }
    if (recipient.isEmpty) {
      throw const FarazSmsConfigurationException(
        'sendPattern: "recipient" is required.',
      );
    }
    final body = <String, dynamic>{
      'code': code,
      'recipient': recipient,
      'attributes': attributes.map((k, v) => MapEntry(k, v?.toString() ?? '')),
      'line_number': _resolveLine(lineNumber, 'sendPattern'),
      'number_format': (numberFormat ?? this.numberFormat).value,
      if (schedule != null) 'schedule': schedule,
    };
    return _send(
      'POST',
      FarazSmsEndpoints.pattern,
      body: body,
      idempotencyKey: idempotencyKey,
    ).then((json) => FarazSmsResponse.fromJson(json, SendResult.fromJson));
  }

  /// Get the account balance — `GET /ws/v1/account/balance`.
  Future<BalanceResponse> getBalance() =>
      _send('GET', FarazSmsEndpoints.balance).then(
          (json) => FarazSmsResponse.fromJson(json, BalanceData.fromJson));

  /// List accessible sender lines — `GET /ws/v1/lines/accessible`.
  Future<LinesResponse> getLines({String? search, bool? isDedicated}) {
    final query = <String, String>{
      if (search != null) 'search': search,
      if (isDedicated != null) 'is_dedicated': isDedicated ? '1' : '0',
    };
    final path = query.isEmpty
        ? FarazSmsEndpoints.lines
        : '${FarazSmsEndpoints.lines}?${Uri(queryParameters: query).query}';
    return _send('GET', path)
        .then((json) => FarazSmsResponse.fromJson(json, (d) => d));
  }

  /// Low-level request helper for any Faraz SMS endpoint.
  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Object? body,
    String? idempotencyKey,
  }) =>
      _send(method, path, body: body, idempotencyKey: idempotencyKey);

  /// Close the underlying HTTP client (only if it was created by this client).
  void close() {
    if (_ownsClient) _http.close();
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Object? body,
    String? idempotencyKey,
  }) async {
    final uri = Uri.parse('$baseUrl${path.startsWith('/') ? path : '/$path'}');
    final headers = <String, String>{
      'Api-Key': apiKey,
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (idempotencyKey != null) 'Idempotency-Key': idempotencyKey,
    };

    final request = http.Request(method.toUpperCase(), uri)
      ..headers.addAll(headers);
    if (body != null) {
      request.body = jsonEncode(body);
    }

    http.Response response;
    try {
      final streamed = await _http.send(request).timeout(timeout);
      response = await http.Response.fromStream(streamed).timeout(timeout);
    } on TimeoutException catch (e) {
      throw FarazSmsNetworkException(
        'Faraz SMS request timed out after ${timeout.inMilliseconds} ms',
        cause: e,
      );
    } catch (e) {
      throw FarazSmsNetworkException('Faraz SMS request failed: $e', cause: e);
    }

    final text = utf8.decode(response.bodyBytes, allowMalformed: true);
    dynamic parsed;
    if (text.trim().isNotEmpty) {
      try {
        parsed = jsonDecode(text);
      } on FormatException {
        parsed = text;
      }
    }

    final json = parsed is Map ? Map<String, dynamic>.from(parsed) : null;
    final ok = response.statusCode >= 200 && response.statusCode < 300;
    if (!ok || json?['status'] == 'error') {
      final msg = json?['message'];
      throw FarazSmsApiException(
        msg is String && msg.isNotEmpty
            ? msg
            : 'Faraz SMS API error (HTTP ${response.statusCode})',
        statusCode: response.statusCode,
        response: parsed,
      );
    }

    return json ?? <String, dynamic>{'status': 'success', 'data': parsed};
  }

  String _resolveLine(String? line, String method) {
    final resolved = (line != null && line.isNotEmpty) ? line : lineNumber;
    if (resolved == null || resolved.isEmpty) {
      throw FarazSmsConfigurationException(
        '$method: "lineNumber" is required (pass it per call or set it on FarazSmsClient).',
      );
    }
    return resolved;
  }
}
