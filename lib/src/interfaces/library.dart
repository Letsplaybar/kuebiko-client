import 'package:kuebiko_client/src/models/upload.dart';

import '../interfaces/book.dart';
import '../models/book_meta.dart';
import '../models/task.dart';
import 'series.dart';

abstract interface class Library {
  int get id;
  String get name;
  set name(String name);
  String get path;
  set path(String path);

  /// Admin: scans the library folder for new or changed files.
  Future<Task> scan();

  /// Admin: saves [name] and [path].
  Future<void> update();

  /// Admin: fetches the metadata of all books of this library again.
  Future<Task> renewMetadata();

  Future<void> delete();

  Future<List<Series>> series();

  /// Uploads a book into this library. [meta] are optional hints for the metadata lookup.
  KuebikoUpload upload(String filename, Stream<List<int>> fileContent, int fileLength, {BookMeta? meta, AutoMerge autoMerge = AutoMerge.ignore});

  Future<List<Book>> books(BookSorting sorting, SortingDirection direction);
}
