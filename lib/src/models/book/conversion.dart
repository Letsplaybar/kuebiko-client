import '../../json.dart';
import '../task/job_status.dart';

/// State of a conversion (`PUT /v1/convert`, `GET /v1/convert/status`).
class Conversion {
  /// Id of the convert job; null when the book already has the requested format.
  final String? convertId;
  final JobStatus? status;
  final String? phase;
  final int? progress;
  final String? format;
  final String? error;

  /// The converted file is deleted after this time.
  final DateTime? expiresAt;

  /// `/v1/download` URL once the file is ready.
  final Uri? downloadUrl;

  Conversion({
    this.convertId,
    this.status,
    this.phase,
    this.progress,
    this.format,
    this.error,
    this.expiresAt,
    this.downloadUrl
  });

  bool get isReady => status == JobStatus.completed && downloadUrl != null;

  factory Conversion.fromJson(Map json) => Conversion(
      convertId: json['convertId']?.toString(),
      status: JobStatus.fromValue(json['status']),
      phase: json['phase'],
      progress: toInt(json['progress']),
      format: json['format'],
      error: json['error'],
      expiresAt: toDateTime(json['expires_at']),
      downloadUrl: json['download_url'] == null ? null : Uri.tryParse(json['download_url'].toString())
  );
}
