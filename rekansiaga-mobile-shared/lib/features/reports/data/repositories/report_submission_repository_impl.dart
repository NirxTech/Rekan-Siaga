import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/report.dart';
import '../../domain/entities/report_submission.dart';
import '../../domain/entities/submitted_report.dart';
import '../../domain/repositories/report_submission_repository.dart';
import '../gateway_report_receipt.dart';

class ReportSubmissionException implements Exception {
  const ReportSubmissionException(this.message, {this.uncertain = false});

  final String message;
  final bool uncertain;

  @override
  String toString() => message;
}

class ReportSubmissionRepositoryImpl implements ReportSubmissionRepository {
  const ReportSubmissionRepositoryImpl(this._client);

  final SupabaseClient _client;
  static const _storage = FlutterSecureStorage();
  static const _credentialPrefix = 'report_tracking:';

  @override
  Future<SubmittedReport> submitReport({
    required ReportSubmission submission,
    required String trackingCode,
    required ReportStatus status,
  }) async {
    if (dotenv.env['VITE_REPORT_GATEWAY_ENABLED'] != 'true' ||
        (dotenv.env['VITE_TURNSTILE_SITE_KEY']?.trim().isEmpty ?? true)) {
      throw StateError(
        'Gateway laporan belum diaktifkan untuk aplikasi development.',
      );
    }
    if (submission.captchaToken.isEmpty) {
      throw const FormatException(
        'Selesaikan verifikasi keamanan terlebih dahulu.',
      );
    }
    if (submission.photoBytes != null &&
        submission.photoBytes!.length > 5 * 1024 * 1024) {
      throw const FormatException('Foto bukti maksimal 5 MB.');
    }
    final body = <String, dynamic>{
      'action': 'submit',
      'report_type': submission.reportType,
      'title': submission.title,
      'description': submission.description,
      'region_name': submission.regionName,
      'location_description': submission.locationDescription,
      'privacy': true,
      'captcha_token': submission.captchaToken,
      if (submission.latitude != null && submission.longitude != null) ...{
        'latitude': submission.latitude,
        'longitude': submission.longitude,
      },
      if (submission.photoBytes != null && submission.photoMimeType != null)
        'photo': {
          'mime_type': submission.photoMimeType,
          'base64': base64Encode(submission.photoBytes!),
        },
    };
    late final String code;
    late final String credential;
    late final String accessToken;
    try {
      final response = await _client.functions
          .invoke('report-gateway', body: body)
          .timeout(const Duration(seconds: 25));
      final receipt = GatewayReportReceipt.fromJson(response.data);
      code = receipt.trackingCode;
      accessToken = receipt.accessToken;
      credential = receipt.trackingCredential ?? '';
    } on FunctionException catch (error) {
      final details = error.details;
      final payload = details is Map ? details['error'] : null;
      final apiCode = payload is Map ? payload['code']?.toString() : null;
      if (error.status == 0 ||
          error.status >= 500 ||
          apiCode == 'SUBMISSION_UNCERTAIN') {
        throw const ReportSubmissionException(
          'Hasil pengiriman belum dapat dipastikan. Jangan kirim ulang. Periksa status nanti atau minta Admin memeriksa laporan sebelum mencoba lagi.',
          uncertain: true,
        );
      }
      final message = switch (apiCode) {
        'CHALLENGE_FAILED' => 'Verifikasi keamanan kedaluwarsa. Ulangi verifikasi lalu kirim sekali.',
        'RATE_LIMITED' =>
          'Batas pengiriman sementara tercapai. Tunggu sebelum mencoba lagi.',
        'INVALID_INPUT' ||
        'INVALID_PHOTO' ||
        'PHOTO_TOO_LARGE' => 'Data laporan atau foto tidak memenuhi ketentuan.',
        _ => 'Laporan belum diterima. Periksa koneksi dan verifikasi keamanan.',
      };
      throw ReportSubmissionException(message);
    } on FormatException {
      throw const ReportSubmissionException(
        'Tanda terima server tidak valid sehingga hasil pengiriman belum dapat dipastikan. Jangan kirim ulang; minta Admin memeriksa laporan.',
        uncertain: true,
      );
    } on Exception {
      throw const ReportSubmissionException(
        'Koneksi terputus dan hasil pengiriman belum dapat dipastikan. Jangan kirim ulang; minta Admin memeriksa laporan.',
        uncertain: true,
      );
    }
    var saved = true;
    try {
      await _storage.write(
        key: '$_credentialPrefix$code',
        value: jsonEncode({
          'credential': credential,
          'access_token': accessToken,
          'title': submission.title,
          'type': submission.reportType,
          'created_at': DateTime.now().toIso8601String(),
        }),
      );
    } catch (_) {
      // The report has already been accepted by the server. Never prompt a resend.
      saved = false;
    }
    return SubmittedReport(
      id: code,
      trackingCode: code,
      trackingCredential: credential,
      accessToken: accessToken,
      credentialSaved: saved,
      title: submission.title,
      description: submission.description,
      reportType: submission.reportType,
      status: ReportStatus.submitted,
    );
  }
}
