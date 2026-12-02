import 'report.dart';

class SubmittedReport {
  const SubmittedReport({
    required this.id,
    required this.trackingCode,
    required this.title,
    required this.description,
    required this.reportType,
    required this.status,
    this.trackingCredential = '',
    this.accessToken = '',
    this.credentialSaved = false,
  });

  final String id;
  final String trackingCode;
  final String title;
  final String description;
  final String reportType;
  final ReportStatus status;
  final String trackingCredential;
  final String accessToken;
  final bool credentialSaved;
}
