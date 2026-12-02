import 'dart:typed_data';

import '../entities/report_submission.dart';
import '../entities/report.dart';
import '../entities/submitted_report.dart';
import '../repositories/report_submission_repository.dart';

class SubmitReportUseCase {
  const SubmitReportUseCase(this._repository);

  final ReportSubmissionRepository _repository;

  Future<SubmittedReport> execute({
    required String title,
    required String description,
    required String reportType,
    double? latitude,
    double? longitude,
    String? provinceCode,
    String? regencyCode,
    String? districtCode,
    String? villageCode,
    String regionName = '',
    String locationDescription = '',
    String captchaToken = '',
    String? photoMimeType,
    Uint8List? photoBytes,
  }) async {
    final sanitizedTitle = title.trim();
    final sanitizedDescription = description.trim();
    final sanitizedReportType = reportType.trim();

    if (sanitizedTitle.length < 5 || sanitizedTitle.length > 180) {
      throw const FormatException('Judul laporan harus 5–180 karakter.');
    }

    if (sanitizedDescription.length < 20 || sanitizedDescription.length > 5000) {
      throw const FormatException('Deskripsi laporan harus 20–5000 karakter.');
    }

    if (sanitizedReportType.isEmpty) {
      throw const FormatException('Jenis laporan tidak boleh kosong.');
    }
    if (regionName.trim().length < 3 || locationDescription.trim().length < 5) {
      throw const FormatException('Wilayah laporan tidak lengkap.');
    }

    final submission = ReportSubmission(
      title: sanitizedTitle,
      description: sanitizedDescription,
      reportType: sanitizedReportType,
      regionName: regionName,
      locationDescription: locationDescription,
      captchaToken: captchaToken,
      photoMimeType: photoMimeType,
      photoBytes: photoBytes,
      latitude: latitude,
      longitude: longitude,
      provinceCode: provinceCode,
      regencyCode: regencyCode,
      districtCode: districtCode,
      villageCode: villageCode,
    );

    return _repository.submitReport(
      submission: submission,
      trackingCode: '',
      status: ReportStatus.submitted,
    );
  }
}
