import '../models/book/upload.dart';
import '../models/book/book_sorting.dart';
import '../models/book/sorting_direction.dart';
import '../models/book/auto_merge.dart';
import 'book.dart';
import '../models/book/book_meta.dart';
import '../models/book/book_hints.dart';
import '../models/library/library_author.dart';
import '../models/library/author_work.dart';
import '../models/library/library_terms.dart';
import '../models/task/task.dart';
import 'series.dart';

abstract interface class Library {
  final int id;
  String name;
  String path;

  Library(this.id, this.name, this.path);

  /// Series data from AniList, MangaBaka and aniSearch (#65); saved with [update].
  bool get fetchDetails;
  set fetchDetails(bool on);

  /// Matches and suggestions marked as adult are used, too (#65); saved with [update].
  bool get adultContent;
  set adultContent(bool on);

  /// Whether the signed-in user may upload into this library (#30); admins always may.
  bool get canUpload;

  /// Admin: scans the library folder for new or changed files.
  Future<Task> scan();

  /// Admin: saves [name] and [path].
  Future<void> update();

  /// Admin: fetches the metadata of all books of this library again.
  Future<Task> renewMetadata();

  Future<void> delete();

  Future<List<Series>> series();

  /// Who wrote which series and single volumes (#54), sorted by name; books without an author come last.
  Future<List<LibraryAuthor>> authors();

  /// What the author with [key] made besides the series on the server (#67).
  Future<List<AuthorWork>> authorWorks(String key);

  /// Genres and tags with the series and single volumes that have them (#55).
  Future<LibraryTerms> terms();

  /// Uploads a book into this library. The server creates an import job (`KuebikoUpload.task`);
  /// `KuebikoUpload.book` completes once the job created the book.
  /// [meta] and [hints] are hints for the metadata lookup ([hints] wins), [autoMerge] decides
  /// what happens when the book already exists.
  KuebikoUpload upload(String filename, BookMeta? meta, Stream<List<int>> fileContent, int fileLength, {BookHints? hints, AutoMerge autoMerge = AutoMerge.ignore});

  Future<List<Book>> books(BookSorting sorting, SortingDirection direction);
}
