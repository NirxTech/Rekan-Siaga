import 'dart:typed_data';

class ReportSubmission {
  const ReportSubmission({
    required this.title,
    required this.description,
    required this.reportType,
    required this.regionName,
    required this.locationDescription,
    required this.captchaToken,
    this.latitude,
    this.longitude,
    this.provinceCode,
    this.regencyCode,
    this.districtCode,
    this.villageCode,
    this.photoMimeType,
    this.photoBytes,
  });

  final String title;
  final String description;
  final String reportType;
  final String regionName;
  final String locationDescription;
  final String captchaToken;
  final double? latitude;
  final double? longitude;
  final String? provinceCode;
  final String? regencyCode;
  final String? districtCode;
  final String? villageCode;
  final String? photoMimeType;
  final Uint8List? photoBytes;

  String? get coordinatesWkt {
    if (latitude == null || longitude == null) return null;
    return 'POINT($longitude $latitude)';
  }
}
