import '../../interfaces/book.dart';
import '../task/task.dart';

class KuebikoUpload {
  /// Upload progress in percent.
  Stream<double> stream;

  Future<Book>? _book;
  final Future<Book> Function()? _bookLoader;

  /// The import job created by the server (null for uploads created with the default constructor).
  final Future<Task>? task;

  KuebikoUpload(this.stream, Future<Book> book, [this.task])
      : _book = book,
        _bookLoader = null;

  /// [bookLoader] is only called when [book] is used.
  KuebikoUpload.fromTask(this.stream, Future<Task> this.task, Future<Book> Function() bookLoader)
      : _bookLoader = bookLoader;

  /// The uploaded book. The server imports uploads in the background, so this completes once
  /// the import job is finished (throws a JobFailedException if it failed).
  Future<Book> get book => _book ??= _bookLoader!();

  set book(Future<Book> book) => _book = book;
}
