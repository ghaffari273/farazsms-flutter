/// Response models for the Faraz SMS web service.

/// Digit format used when rendering a message.
enum NumberFormat {
  english,
  persian;

  /// Value sent in the `number_format` field.
  String get value => name;
}

/// A phonebook selection for simple sends (`selectedPhoneBooks`).
class PhoneBookSelection {
  /// Phonebook id.
  final int id;

  /// Optional offset.
  final int? offset;

  /// Optional limit.
  final int? limit;

  const PhoneBookSelection({required this.id, this.offset, this.limit});

  Map<String, dynamic> toJson() => {
        'id': id,
        if (offset != null) 'offset': offset,
        if (limit != null) 'limit': limit,
      };
}

/// A warning optionally returned by pattern sends.
class FarazSmsWarning {
  final String code;
  final String? message;
  final String? remedy;
  final List<String> suggestedLines;

  const FarazSmsWarning({
    required this.code,
    this.message,
    this.remedy,
    this.suggestedLines = const [],
  });

  factory FarazSmsWarning.fromJson(Map<String, dynamic> json) {
    final lines = json['suggested_lines'];
    return FarazSmsWarning(
      code: json['code']?.toString() ?? '',
      message: json['message']?.toString(),
      remedy: json['remedy']?.toString(),
      suggestedLines:
          lines is List ? lines.map((e) => e.toString()).toList() : const [],
    );
  }
}

/// Standard API envelope: `{status, data, message}`.
class FarazSmsResponse<T> {
  /// `"success"` or `"error"`.
  final String status;

  /// Response payload.
  final T? data;

  /// Server message (usually empty).
  final String? message;

  /// Optional warnings (absent when there is nothing to warn about).
  final List<FarazSmsWarning> warnings;

  /// The full decoded JSON body.
  final Map<String, dynamic> raw;

  const FarazSmsResponse({
    required this.status,
    required this.data,
    required this.message,
    required this.warnings,
    required this.raw,
  });

  bool get isSuccess => status == 'success';

  factory FarazSmsResponse.fromJson(
    Map<String, dynamic> json,
    T? Function(dynamic data) parseData,
  ) {
    final warnings = json['warnings'];
    return FarazSmsResponse<T>(
      status: json['status']?.toString() ?? '',
      data: parseData(json['data']),
      message: json['message']?.toString(),
      warnings: warnings is List
          ? warnings
              .whereType<Map>()
              .map(
                  (e) => FarazSmsWarning.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      raw: json,
    );
  }
}

/// Result of a send request (`data` of `ApiResultNumber`).
class SendResult {
  /// Send request id.
  final int? id;
  final String? type;
  final String? status;
  final Map<String, dynamic>? metadata;
  final String? schedule;

  /// The raw `data` value.
  final dynamic raw;

  const SendResult({
    this.id,
    this.type,
    this.status,
    this.metadata,
    this.schedule,
    this.raw,
  });

  factory SendResult.fromJson(dynamic data) {
    if (data is Map) {
      final json = Map<String, dynamic>.from(data);
      final meta = json['metadata'];
      return SendResult(
        id: _toInt(json['id']),
        type: json['type']?.toString(),
        status: json['status']?.toString(),
        metadata: meta is Map ? Map<String, dynamic>.from(meta) : null,
        schedule: json['schedule']?.toString(),
        raw: data,
      );
    }
    return SendResult(id: _toInt(data), raw: data);
  }
}

/// Per-tariff balance detail.
class BalanceDetail {
  final int? count;
  final int? rate;
  final int? amount;

  const BalanceDetail({this.count, this.rate, this.amount});

  factory BalanceDetail.fromJson(Map<String, dynamic> json) => BalanceDetail(
        count: _toInt(json['count']),
        rate: _toInt(json['rate']),
        amount: _toInt(json['amount']),
      );
}

/// Account balance (`data` of `GET /ws/v1/account/balance`). Amounts are in Toman.
class BalanceData {
  final num? balanceAmount;
  final num? balanceCount;
  final List<BalanceDetail> details;
  final dynamic raw;

  const BalanceData({
    this.balanceAmount,
    this.balanceCount,
    this.details = const [],
    this.raw,
  });

  factory BalanceData.fromJson(dynamic data) {
    if (data is Map) {
      final json = Map<String, dynamic>.from(data);
      final details = json['details'];
      return BalanceData(
        balanceAmount: _toNum(json['balanceAmount'] ?? json['balance']),
        balanceCount: _toNum(json['balanceCount']),
        details: details is List
            ? details
                .whereType<Map>()
                .map(
                    (e) => BalanceDetail.fromJson(Map<String, dynamic>.from(e)))
                .toList()
            : const [],
        raw: data,
      );
    }
    return BalanceData(balanceAmount: _toNum(data), raw: data);
  }
}

int? _toInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

num? _toNum(dynamic v) {
  if (v is num) return v;
  if (v is String) return num.tryParse(v);
  return null;
}

typedef SendResponse = FarazSmsResponse<SendResult>;
typedef BalanceResponse = FarazSmsResponse<BalanceData>;
typedef LinesResponse = FarazSmsResponse<dynamic>;
