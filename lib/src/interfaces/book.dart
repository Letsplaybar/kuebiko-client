import 'dart:typed_data';

import '../models/book/download.dart';
import '../models/book/book_suggestion.dart';
import '../models/book/conversion.dart';
import '../models/book/progress.dart';
import '../models/task/task.dart';
import '../models/book/formats.dart';
import '../models/book/book_type.dart';

abstract interface class Book {
  final int id;
  String name;

  Book(this.id, this.name);

  /// Path of the file relative to the libraries root (if known).
  String? get path;

  /// Downloads the book in [format]. Returns the stored file when it already has this
  /// format, otherwise a finished conversion (ConflictException if it is not converted yet,
  /// see [convert]). Without a format the stored file is returned.
  Future<KuebikoDownload> download([Formats? format]);

  /// Requests a conversion and returns its convert id (see [startConversion] for details).
  Future<String> convert(Formats format);

  /// Returns the status of a conversion (`waiting`, `running`, `completed`, `failed`, `expired`, ...).
  Future<String> convertStatus(String convertId);

  /// Requests a conversion; finished conversions are reused until they expire.
  Future<Conversion> startConversion(Formats format);

  /// The full state of a conversion (progress, expiry, download url).
  Future<Conversion> conversionStatus(String convertId);

  Future<void> delete();

  /// The metadata of the book as returned by the server; `series` is resolved to a Series.
  Future<Map> metadata();

  /// Titles of the own collection that fit this book (#48), the best first.
  Future<List<BookSuggestion>> suggestions();

  /// Admin: changes metadata and locks; the file is renamed when name, series or number change.
  Future<void> update({
    String? name,
    String? author,
    int? series,
    num? numberOfVolume,
    String? publisher,
    String? language,
    List<String>? genre,
    List<String>? tag,
    String? description,
    String? ageRating,
    DateTime? releaseDate,
    BookType? type,
    /// Empty takes it away; usually it comes from the metadata (#63).
    String? isbn,
    List<String>? locked
  });

  /// Admin: fetches the metadata again (locked fields stay). Returns the metadata job.
  Future<Task> renewMetadata();

  /// The cover image, optionally scaled down by the server.
  Future<Uint8List> cover({int? maxWidth, int? maxHeight});

  Future<void> setProgress(Progress progress);

  Future<Progress> getProgress();
}
