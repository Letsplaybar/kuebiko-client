import '../models/task/task.dart';

/// A processing job (e.g. the import of an upload) failed.
class JobFailedException implements Exception {
  final Task task;

  JobFailedException(this.task);

  String errMsg() => 'The job ' + task.id + ' failed' + (task.error == null ? '' : ': ' + task.error!);

  @override
  String toString() => 'JobFailedException: ' + errMsg();
}
