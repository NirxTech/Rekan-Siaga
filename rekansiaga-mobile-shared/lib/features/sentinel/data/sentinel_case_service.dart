import 'package:supabase_flutter/supabase_flutter.dart';

class SentinelCaseOpenResult {
  const SentinelCaseOpenResult({
    required this.caseId,
    required this.caseVersion,
    required this.duplicate,
    required this.findingCode,
    required this.caseStatus,
  });

  final String caseId;
  final int caseVersion;
  final bool duplicate;
  final String findingCode;
  final String caseStatus;

  factory SentinelCaseOpenResult.fromJson(Map<String, dynamic> json) =>
      SentinelCaseOpenResult(
        caseId: json['case_id'] as String,
        caseVersion: (json['case_version'] as num).toInt(),
        duplicate: json['duplicate'] as bool,
        findingCode: json['finding_code'] as String,
        caseStatus: json['case_status'] as String,
      );
}

class SentinelCaseService {
  const SentinelCaseService(this._client);

  final SupabaseClient _client;

  Future<SentinelCaseOpenResult> openTestCaseFromObservation(
    String observationId,
  ) async {
    final response = await _client.rpc(
      'sentinel_open_test_case_from_observation',
      params: {'p_observation_id': observationId},
    );
    final rows = response as List<dynamic>;
    if (rows.isEmpty) throw const FormatException('Case RPC returned no row');
    return SentinelCaseOpenResult.fromJson(
      Map<String, dynamic>.from(rows.first as Map),
    );
  }
}
