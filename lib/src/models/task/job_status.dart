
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
