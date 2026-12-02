class GatewayReportReceipt {
  const GatewayReportReceipt({
    required this.trackingCode,
    required this.accessToken,
    required this.trackingCredential,
    required this.expiresInDays,
  });

  final String trackingCode;
  final String accessToken;
  final String? trackingCredential;
  final int expiresInDays;

  factory GatewayReportReceipt.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Respons Gateway laporan tidak valid.');
    }
    final code = value['tracking_code'];
    final token = value['access_token'];
    final expiry = value['expires_in_days'];
    final credential = value['tracking_credential'];
    if (code is! String || !RegExp(r'^RS-[\dA-F]{16}$').hasMatch(code)) {
      throw const FormatException('Kode pelacakan Gateway tidak valid.');
    }
    if (token is! String || !RegExp(r'^[\da-f]{64}$').hasMatch(token)) {
      throw const FormatException('Token pelacakan Gateway tidak valid.');
    }
    if (expiry is! int || expiry < 1 || expiry > 365) {
      throw const FormatException('Masa berlaku tanda terima tidak valid.');
    }
    if (credential != null &&
        (credential is! String ||
            !RegExp(
              r'^RK2-(?:[0-9ABCDEFGHJKMNPQRSTVWXYZ]{4}-){12}[0-9ABCDEFGHJKMNPQRSTVWXYZ]{4}$',
            ).hasMatch(credential))) {
      throw const FormatException('Kredensial pelacakan Gateway tidak valid.');
    }
    return GatewayReportReceipt(
      trackingCode: code,
      accessToken: token,
      trackingCredential: credential as String?,
      expiresInDays: expiry,
    );
  }
}
