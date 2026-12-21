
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
