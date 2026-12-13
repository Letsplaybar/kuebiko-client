import '../json.dart';

enum JobType {
  import('import'),
  convert('convert'),
  scan('scan'),
  metadataRefresh('metadata_refresh');

  final String value;

  const JobType(this.value);

  static JobType? fromValue(dynamic value) {
    for (JobType type in JobType.values) {
      if (type.value == value) {
        return type;
      }
    }
    return null;
  }
}

enum JobStatus {
  waiting('waiting'),
  starting('starting'),
  running('running'),
  completed('completed'),
  failed('failed'),
  needsReview('needs_review'),

  /// Only for conversions: the converted file was deleted after `expires_at`.
  expired('expired');

  final String value;

  const JobStatus(this.value);

  bool get isActive => this == waiting || this == starting || this == running || this == needsReview;

  bool get isFinished => this == completed || this == failed || this == expired;

  static JobStatus? fromValue(dynamic value) {
    for (JobStatus status in JobStatus.values) {
      if (status.value == value) {
        return status;
      }
    }
    return null;
  }
}

/// Filter of `GET /v1/tasks`.
enum TaskState {
  active,
  all
}

/// A processing job of the worker (import, convert, scan, metadata_refresh).
class Task {
  final String id;
  final JobType? type;
  final JobStatus? status;
  final String? phase;
  final int? progress;
  final int? library;
  final int? book;
  final String? filename;
  final String? format;
  final String? error;
  final Map<String, dynamic>? result;
  final int? attempts;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Task({
    required this.id,
    this.type,
    this.status,
    this.phase,
    this.progress,
    this.library,
    this.book,
    this.filename,
    this.format,
    this.error,
    this.result,
    this.attempts,
    this.createdAt,
    this.updatedAt
  });

  /// Short human readable description, e.g. `import pg84.epub (running, extract)`.
  String get description {
    String text = type?.value ?? 'job';
    if (filename != null) {
      text += ' ' + filename!;
    } else if (format != null) {
      text += ' ' + format!;
    }
    List<String> state = [if (status != null) status!.value, if (phase != null) phase!];
    return state.isEmpty ? text : text + ' (' + state.join(', ') + ')';
  }

  factory Task.fromJson(Map json) => Task(
      id: json['id'].toString(),
      type: JobType.fromValue(json['type']),
      status: JobStatus.fromValue(json['status']),
      phase: json['phase'],
      progress: toInt(json['progress']),
      library: toInt(json['library']),
      book: toInt(json['book']),
      filename: json['filename'],
      format: json['format'],
      error: json['error'],
      result: json['result'] is Map ? (json['result'] as Map).cast<String, dynamic>() : null,
      attempts: toInt(json['attempts']),
      createdAt: toDateTime(json['created_at']),
      updatedAt: toDateTime(json['updated_at'])
  );

  /// The short answer of the endpoints that start a job (`{jobId, status}`).
  factory Task.fromJobResponse(Map json, JobType type) => Task(
      id: json['jobId'].toString(),
      type: type,
      status: JobStatus.fromValue(json['status'])
  );
}
