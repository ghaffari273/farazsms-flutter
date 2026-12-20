import 'dart:convert';

import 'package:farazsms/farazsms.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

class Recorded {
  final http.BaseRequest request;
  final String body;
  Recorded(this.request, this.body);
  Map<String, dynamic> get json => jsonDecode(body) as Map<String, dynamic>;
  String? header(String name) {
    for (final e in request.headers.entries) {
      if (e.key.toLowerCase() == name.toLowerCase()) return e.value;
    }
    return null;
  }
}

MockClient mockClient(
  List<Recorded> log, {
  int status = 200,
  Object? body = const {
    'status': 'success',
    'data': {'id': 42},
    'message': ''
  },
}) {
  return MockClient((request) async {
    final text = request.body;
    log.add(Recorded(request, text));
    final payload = body is String ? body : jsonEncode(body);
    return http.Response.bytes(utf8.encode(payload), status,
        headers: {'content-type': 'application/json; charset=utf-8'});
  });
}

void main() {
  group('configuration', () {
    test('requires an api key', () {
      expect(() => FarazSmsClient(apiKey: '  '),
          throwsA(isA<FarazSmsConfigurationException>()));
    });

    test('default base url', () {
      expect(farazSmsDefaultBaseUrl, 'https://api.iranpayamak.com');
      expect(
          FarazSmsClient(apiKey: 'k').baseUrl, 'https://api.iranpayamak.com');
    });
  });

  group('sendSimple', () {
    test('posts JSON with Api-Key header', () async {
      final log = <Recorded>[];
      final sms = FarazSmsClient(
          apiKey: 'test-key',
          lineNumber: '90008361',
          httpClient: mockClient(log));
      final res = await sms
          .sendSimple(text: 'سلام', recipients: ['09120000000', '09120000002']);

      expect(log, hasLength(1));
      final r = log.single;
      expect(r.request.method, 'POST');
      expect(r.request.url.toString(),
          'https://api.iranpayamak.com/ws/v1/sms/simple');
      expect(r.header('Api-Key'), 'test-key');
      expect(r.header('Content-Type'), contains('application/json'));
      expect(r.header('Accept'), 'application/json');
      expect(r.json, {
        'text': 'سلام',
        'recipients': ['09120000000', '09120000002'],
        'line_number': '90008361',
        'number_format': 'english',
      });
      expect(res.isSuccess, isTrue);
      expect(res.data?.id, 42);
    });

    test('phonebooks, schedule, overrides and idempotency key', () async {
      final log = <Recorded>[];
      final sms = FarazSmsClient(
          apiKey: 'k', lineNumber: '90008361', httpClient: mockClient(log));
      await sms.sendSimple(
        text: 'x',
        selectedPhoneBooks: const [
          PhoneBookSelection(id: 1, offset: 0, limit: 10)
        ],
        lineNumber: '3000505',
        numberFormat: NumberFormat.persian,
        schedule: '2026-03-20T10:00:00Z',
        idempotencyKey: 'abc-123',
      );
      expect(log.single.json, {
        'text': 'x',
        'selectedPhoneBooks': [
          {'id': 1, 'offset': 0, 'limit': 10}
        ],
        'line_number': '3000505',
        'number_format': 'persian',
        'schedule': '2026-03-20T10:00:00Z',
      });
      expect(log.single.header('Idempotency-Key'), 'abc-123');
    });

    test('validates input', () {
      final sms = FarazSmsClient(
          apiKey: 'k', lineNumber: '90008361', httpClient: mockClient([]));
      expect(() => sms.sendSimple(text: '', recipients: ['09120000000']),
          throwsA(isA<FarazSmsConfigurationException>()));
      expect(() => sms.sendSimple(text: 'x'),
          throwsA(isA<FarazSmsConfigurationException>()));
    });

    test('requires a line number', () {
      final sms = FarazSmsClient(apiKey: 'k', httpClient: mockClient([]));
      expect(() => sms.sendSimple(text: 'x', recipients: ['09120000000']),
          throwsA(isA<FarazSmsConfigurationException>()));
    });
  });

  group('sendPattern', () {
    test('posts pattern body with string attributes', () async {
      final log = <Recorded>[];
      final sms = FarazSmsClient(
          apiKey: 'k',
          lineNumber: '50002178584000',
          httpClient: mockClient(log));
      await sms.sendPattern(
          code: 'SJ3FgPrE0C',
          recipient: '09120000000',
          attributes: {'var1': 1, 'var2': '2'});
      expect(log.single.request.url.toString(),
          'https://api.iranpayamak.com/ws/v1/sms/pattern');
      expect(log.single.json, {
        'code': 'SJ3FgPrE0C',
        'recipient': '09120000000',
        'attributes': {'var1': '1', 'var2': '2'},
        'line_number': '50002178584000',
        'number_format': 'english',
      });
    });

    test('parses optional warnings', () async {
      final sms = FarazSmsClient(
        apiKey: 'k',
        lineNumber: '90008361',
        httpClient: mockClient([], body: {
          'status': 'success',
          'data': {'id': 1},
          'message': '',
          'warnings': [
            {
              'code': 'service_pattern_on_non_service_line',
              'suggested_lines': ['3000505', '90008361']
            }
          ],
        }),
      );
      final res = await sms.sendPattern(code: 'c', recipient: '09120000000');
      expect(res.warnings.single.code, 'service_pattern_on_non_service_line');
      expect(res.warnings.single.suggestedLines, ['3000505', '90008361']);
    });

    test('validates code and recipient', () {
      final sms = FarazSmsClient(
          apiKey: 'k', lineNumber: '90008361', httpClient: mockClient([]));
      expect(() => sms.sendPattern(code: '', recipient: '09120000000'),
          throwsA(isA<FarazSmsConfigurationException>()));
      expect(() => sms.sendPattern(code: 'c', recipient: ''),
          throwsA(isA<FarazSmsConfigurationException>()));
    });
  });

  group('getBalance / getLines', () {
    test('gets and parses balance', () async {
      final log = <Recorded>[];
      final sms = FarazSmsClient(
        apiKey: 'k',
        httpClient: mockClient(log, body: {
          'status': 'success',
          'message': null,
          'data': {
            'balanceAmount': 5000,
            'balanceCount': 25,
            'details': [
              {'count': 25, 'rate': 200, 'amount': 5000}
            ]
          }
        }),
      );
      final res = await sms.getBalance();
      expect(log.single.request.method, 'GET');
      expect(log.single.request.url.toString(),
          'https://api.iranpayamak.com/ws/v1/account/balance');
      expect(log.single.header('Content-Type'), isNull);
      expect(res.data?.balanceAmount, 5000);
      expect(res.data?.balanceCount, 25);
      expect(res.data?.details.single.rate, 200);
    });

    test('gets lines with filters', () async {
      final log = <Recorded>[];
      final sms = FarazSmsClient(
          apiKey: 'k',
          httpClient: mockClient(log, body: {'status': 'success', 'data': []}));
      await sms.getLines();
      await sms.getLines(search: '021 000', isDedicated: true);
      expect(log[0].request.url.toString(),
          'https://api.iranpayamak.com/ws/v1/lines/accessible');
      expect(log[1].request.url.toString(),
          'https://api.iranpayamak.com/ws/v1/lines/accessible?search=021+000&is_dedicated=1');
    });

    test('custom base url with trailing slash', () async {
      final log = <Recorded>[];
      final sms = FarazSmsClient(
          apiKey: 'k',
          baseUrl: 'https://example.test/',
          httpClient: mockClient(log));
      await sms.getBalance();
      expect(log.single.request.url.toString(),
          'https://example.test/ws/v1/account/balance');
    });
  });

  group('errors', () {
    test('HTTP 401 throws FarazSmsApiException', () async {
      final sms = FarazSmsClient(
          apiKey: 'bad',
          httpClient: mockClient([],
              status: 401,
              body: {
                'status': 'error',
                'data': null,
                'message': 'Unauthorized'
              }));
      try {
        await sms.getBalance();
        fail('should throw');
      } on FarazSmsApiException catch (e) {
        expect(e.statusCode, 401);
        expect(e.message, 'Unauthorized');
      }
    });

    test('status error on HTTP 200 throws', () async {
      final sms = FarazSmsClient(
          apiKey: 'k',
          lineNumber: '1',
          httpClient: mockClient([], body: {
            'status': 'error',
            'data': null,
            'message': 'Invalid line'
          }));
      expect(sms.sendSimple(text: 'x', recipients: ['09120000000']),
          throwsA(isA<FarazSmsApiException>()));
    });

    test('non-JSON error uses fallback message', () async {
      final sms = FarazSmsClient(
          apiKey: 'k',
          httpClient: mockClient([], status: 502, body: 'Bad Gateway'));
      expect(
          sms.getBalance(),
          throwsA(isA<FarazSmsApiException>()
              .having((e) => e.message, 'message', contains('HTTP 502'))));
    });

    test('network failure throws FarazSmsNetworkException', () async {
      final sms = FarazSmsClient(
          apiKey: 'k',
          httpClient:
              MockClient((_) async => throw http.ClientException('offline')));
      expect(sms.getBalance(), throwsA(isA<FarazSmsNetworkException>()));
    });

    test('timeout throws FarazSmsNetworkException', () async {
      final sms = FarazSmsClient(
        apiKey: 'k',
        timeout: const Duration(milliseconds: 10),
        httpClient: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 200));
          return http.Response('{}', 200);
        }),
      );
      expect(
          sms.getBalance(),
          throwsA(isA<FarazSmsNetworkException>()
              .having((e) => e.message, 'message', contains('timed out'))));
    });
  });
}
