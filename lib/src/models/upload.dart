import 'task.dart';

class KuebikoUpload {
  /// Upload progress in percent.
  Stream<double> stream;

  /// The import job created by the server. The book exists once the job is completed
  /// (`Task.book`); poll it with `Settings.task(id)`.
  Future<Task> task;

  KuebikoUpload(this.stream, this.task);
}
