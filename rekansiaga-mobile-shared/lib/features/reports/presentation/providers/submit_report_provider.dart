import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/repositories/report_submission_repository_impl.dart';
import '../../data/region_repository.dart';
import '../../domain/repositories/report_submission_repository.dart';
import '../../domain/usecases/submit_report_usecase.dart';
import '../../domain/entities/submitted_report.dart';

import 'package:flutter/foundation.dart';

final administrativeRegionSourceProvider = Provider<AdministrativeRegionSource>(
  (ref) {
    return RegionRepository(Supabase.instance.client);
  },
);

final reportSubmissionRepositoryProvider = Provider<ReportSubmissionRepository>(
  (ref) {
    return ReportSubmissionRepositoryImpl(Supabase.instance.client);
  },
);

final submitReportUseCaseProvider = Provider<SubmitReportUseCase>((ref) {
  return SubmitReportUseCase(ref.watch(reportSubmissionRepositoryProvider));
});

final submitReportControllerProvider =
    NotifierProvider<SubmitReportController, SubmitReportState>(
      SubmitReportController.new,
    );

enum SubmitReportStatus { idle, loading, success, error }

class SubmitReportState {
  const SubmitReportState({
    this.status = SubmitReportStatus.idle,
    this.errorMessage,
    this.submissionUncertain = false,
  });

  final SubmitReportStatus status;
  final String? errorMessage;
  final bool submissionUncertain;
}

class SubmitReportController extends Notifier<SubmitReportState> {
  @override
  SubmitReportState build() => const SubmitReportState();

  Future<SubmittedReport> submit({
    required String title,
    required String description,
    required String reportType,
    double? latitude,
    double? longitude,
    String? provinceCode,
    String? regencyCode,
    String? districtCode,
    String? villageCode,
    required String regionName,
    required String locationDescription,
    required String captchaToken,
    String? photoMimeType,
    Uint8List? photoBytes,
  }) async {
    if (state.submissionUncertain) {
      throw const ReportSubmissionException(
        'Hasil pengiriman sebelumnya belum dapat dipastikan. Jangan kirim ulang; minta Admin memeriksa laporan terlebih dahulu.',
        uncertain: true,
      );
    }
    state = const SubmitReportState(status: SubmitReportStatus.loading);

    try {
      final submittedReport = await ref
          .read(submitReportUseCaseProvider)
          .execute(
            title: title,
            description: description,
            reportType: reportType,
            latitude: latitude,
            longitude: longitude,
            provinceCode: provinceCode,
            regencyCode: regencyCode,
            districtCode: districtCode,
            villageCode: villageCode,
            regionName: regionName,
            locationDescription: locationDescription,
            captchaToken: captchaToken,
            photoMimeType: photoMimeType,
            photoBytes: photoBytes,
          );
      state = const SubmitReportState(status: SubmitReportStatus.success);
      return submittedReport;
    } on ReportSubmissionException catch (error) {
      state = SubmitReportState(
        status: SubmitReportStatus.error,
        errorMessage: error.message,
        submissionUncertain: error.uncertain,
      );
      rethrow;
    } on FormatException catch (error) {
      state = SubmitReportState(
        status: SubmitReportStatus.error,
        errorMessage: error.message,
      );
      rethrow;
    } on Exception catch (error) {
      state = SubmitReportState(
        status: SubmitReportStatus.error,
        errorMessage: error.toString(),
      );
      rethrow;
    }
  }

  void reset() {
    state = const SubmitReportState();
  }
}
