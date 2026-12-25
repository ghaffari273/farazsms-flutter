## Unreleased

- Point user-facing documentation links at https://docs.farazsms.com.
- Default REST API base URL is `https://api.farazsms.com`.

## 1.0.0

- Initial release of the official Faraz SMS Dart/Flutter client.
- `sendSimple` — `POST /ws/v1/sms/simple`
- `sendPattern` — `POST /ws/v1/sms/pattern` (including optional `warnings`)
- `getBalance` — `GET /ws/v1/account/balance`
- `getLines` — `GET /ws/v1/lines/accessible`
- Typed response models and exceptions; injectable `http.Client` for testing.
