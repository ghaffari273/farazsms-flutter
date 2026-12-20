// ignore_for_file: avoid_print
import 'dart:io';

import 'package:farazsms/farazsms.dart';

Future<void> main() async {
  // Read the key from the environment; never hard-code it in client apps.
  final apiKey = Platform.environment['FARAZSMS_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    stderr.writeln('Set FARAZSMS_API_KEY first.');
    exitCode = 1;
    return;
  }

  final sms = FarazSmsClient(
    apiKey: apiKey,
    lineNumber: Platform.environment['FARAZSMS_LINE_NUMBER'] ?? '90008361',
  );

  try {
    final balance = await sms.getBalance();
    print('Balance: ${balance.data?.balanceAmount} Toman');

    final simple = await sms.sendSimple(
      text: 'سلام از فراز اس ام اس',
      recipients: ['09120000000'],
    );
    print('Simple send id: ${simple.data?.id}');

    // Pattern sending is the fastest and most reliable method (e.g. OTP).
    final pattern = await sms.sendPattern(
      code: 'YOUR_PATTERN_CODE',
      recipient: '09120000000',
      attributes: {'code': '12345'},
    );
    print('Pattern send id: ${pattern.data?.id}');
    for (final w in pattern.warnings) {
      print('Warning: ${w.code} ${w.message ?? ''}');
    }
  } on FarazSmsApiException catch (e) {
    stderr.writeln('API error ${e.statusCode}: ${e.message}');
  } on FarazSmsException catch (e) {
    stderr.writeln(e);
  } finally {
    sms.close();
  }
}
