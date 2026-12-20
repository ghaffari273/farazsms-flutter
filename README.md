# farazsms

Official **Dart / Flutter** client for the [Faraz SMS](https://farazsms.com) web service.

- `sendSimple`, `sendPattern` (OTP), `getBalance`, `getLines`
- Typed response models and exceptions
- Injectable `http.Client` for easy testing
- Pure Dart — works in Flutter (Android, iOS, desktop) and Dart server apps

The package talks to the official Faraz SMS REST API at `https://api.iranpayamak.com`
using the `Api-Key: <YOUR_API_KEY>` header and JSON bodies.

## Install

```yaml
dependencies:
  farazsms: ^1.0.0
```

## Get an API key

Sign in to your Faraz SMS panel and create a key under **«خدمات و وب‌سرویس» → «لیست کلیدهای دسترسی»**.

> **Security:** do not ship your API key inside a mobile or web app distributed to end users.
> Call your own backend, and let the backend use this client.

## Quickstart

```dart
import 'package:farazsms/farazsms.dart';

Future<void> main() async {
  final sms = FarazSmsClient(
    apiKey: 'YOUR_API_KEY',
    lineNumber: '90008361', // default sender line
  );

  // Simple SMS — POST /ws/v1/sms/simple
  final sent = await sms.sendSimple(
    text: 'سفارش شما ثبت شد',
    recipients: ['09120000000', '09120000002'],
  );
  print(sent.data?.id);

  // Pattern / OTP SMS — POST /ws/v1/sms/pattern (fastest and most reliable)
  final otp = await sms.sendPattern(
    code: 'YOUR_PATTERN_CODE',
    recipient: '09120000000',
    attributes: {'code': '12345'},
  );
  for (final w in otp.warnings) {
    print('Warning: ${w.code}');
  }

  // Balance — GET /ws/v1/account/balance
  final balance = await sms.getBalance();
  print(balance.data?.balanceAmount);

  // Lines — GET /ws/v1/lines/accessible
  final lines = await sms.getLines(isDedicated: true);
  print(lines.data);

  sms.close();
}
```

## Options

| Parameter | Default | Description |
| --- | --- | --- |
| `apiKey` | — | **Required.** Sent as the `Api-Key` header. |
| `lineNumber` | — | Default sender line when a call omits `lineNumber`. |
| `numberFormat` | `NumberFormat.english` | `english` or `persian`. |
| `baseUrl` | `https://api.iranpayamak.com` | Override the API base URL. |
| `timeout` | 30 seconds | Request timeout. |
| `httpClient` | new `http.Client()` | Custom client, e.g. `MockClient` in tests. |

## API

| Method | Endpoint |
| --- | --- |
| `sendSimple({text, recipients, selectedPhoneBooks, lineNumber, numberFormat, schedule, idempotencyKey})` | `POST /ws/v1/sms/simple` |
| `sendPattern({code, recipient, attributes, lineNumber, numberFormat, schedule, idempotencyKey})` | `POST /ws/v1/sms/pattern` |
| `getBalance()` | `GET /ws/v1/account/balance` |
| `getLines({search, isDedicated})` | `GET /ws/v1/lines/accessible` |
| `request(method, path, {body, idempotencyKey})` | any endpoint |

Send methods return `FarazSmsResponse<SendResult>`; `getBalance` returns
`FarazSmsResponse<BalanceData>`. The envelope is `{status, data, message}`; pattern
responses may also include an optional top-level `warnings` list.

## Errors

| Exception | When |
| --- | --- |
| `FarazSmsConfigurationException` | Missing API key, missing line number, invalid input. |
| `FarazSmsApiException` | Non-2xx HTTP response or `status: "error"`. Has `statusCode` and `response`. |
| `FarazSmsNetworkException` | Network failure or timeout. |

```dart
try {
  await sms.getBalance();
} on FarazSmsApiException catch (e) {
  print('${e.statusCode} ${e.message}');
} on FarazSmsException catch (e) {
  print(e);
}
```

## Testing your code

```dart
import 'package:http/testing.dart';

final sms = FarazSmsClient(
  apiKey: 'test',
  lineNumber: '90008361',
  httpClient: MockClient((req) async =>
      http.Response('{"status":"success","data":{"id":1},"message":""}', 200)),
);
```

## Links

- Website: <https://farazsms.com>
- Documentation: <https://docs.farazsms.com>
- Web service reference: <https://panel.iranpayamak.com/web-service/docs>

## License

MIT © Faraz SMS
