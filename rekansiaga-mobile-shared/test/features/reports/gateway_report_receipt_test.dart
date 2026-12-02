import 'package:flutter_test/flutter_test.dart';
import 'package:rekansiaga/features/reports/data/gateway_report_receipt.dart';

void main() {
  final legacy = {
    'tracking_code': 'RS-0123456789ABCDEF',
    'access_token': 'a' * 64,
    'expires_in_days': 90,
  };

  test('accepts the deployed legacy code and token response', () {
    final receipt = GatewayReportReceipt.fromJson(legacy);

    expect(receipt.trackingCode, 'RS-0123456789ABCDEF');
    expect(receipt.accessToken, 'a' * 64);
    expect(receipt.trackingCredential, isNull);
    expect(receipt.expiresInDays, 90);
  });

  test('accepts an optional single tracking credential from v2', () {
    final receipt = GatewayReportReceipt.fromJson({
      ...legacy,
      'tracking_credential': 'RK2-0123-4567-89AB-CDEF-GHJK-MNPQ-RSTV-WXYZ-0123-4567-89AB-CDEF-GHJK',
    });

    expect(receipt.trackingCredential, startsWith('RK2-'));
  });

  test('rejects malformed identity, secret or expiry fields', () {
    expect(
      () => GatewayReportReceipt.fromJson({...legacy, 'access_token': 'short'}),
      throwsFormatException,
    );
    expect(
      () => GatewayReportReceipt.fromJson({...legacy, 'expires_in_days': 0}),
      throwsFormatException,
    );
    expect(
      () => GatewayReportReceipt.fromJson({
        ...legacy,
        'tracking_credential': 'RK2-not-valid',
      }),
      throwsFormatException,
    );
  });
}
