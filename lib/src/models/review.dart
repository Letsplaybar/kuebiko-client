import 'task.dart';

enum ReviewAction {
  retry,
  reject
}

/// Decision for PDFs that are neither clearly manga nor clearly text.
enum PdfMode {
  manga,
  novel,
  keep
}

/// A job waiting for a decision of an administrator (status needs_review).
class Review {
  final Task task;

  /// Why the worker stopped, e.g. `pdf_mode` or `metadata`.
  final String? reason;
  final List<String>? options;
  final Map<String, dynamic>? hints;

  /// Id of the user that started the job.
  final int? user;

  Review({required this.task, this.reason, this.options, this.hints, this.user});

  String get id => task.id;

  /// Metadata candidates of a `metadata` review; choose one by index with `candidate`.
  List get candidates => task.result?['candidates'] is List ? task.result!['candidates'] : [];

  factory Review.fromJson(Map json) => Review(
      task: Task.fromJson(json),
      reason: json['reason'],
      options: json['options'] is List ? (json['options'] as List).map((e) => e.toString()).toList() : null,
      hints: json['hints'] is Map ? (json['hints'] as Map).cast<String, dynamic>() : null,
      user: json['user'] is num ? (json['user'] as num).toInt() : null
  );
}
