import 'dart:typed_data';

import 'package:kuebiko_client/src/models/download.dart';

import '../models/conversion.dart';
import '../models/progress.dart';
import '../models/task.dart';

enum BookSorting {
  name,
  upload,
  published,
  author,
  number
}

enum SortingDirection {
  asc,
  desc
}

/// Formats a book can be downloaded or converted to.
enum Formats {
  epub,
  cbz,
  pdf
}

enum BookType {
  lightNovel('Light Novel'),
  manga('Manga'),
  comic('Comic'),
  other('Other');

  final String value;

  const BookType(this.value);

  static BookType? fromValue(dynamic value) {
    for (BookType type in BookType.values) {
      if (type.value == value) {
        return type;
      }
    }
    return null;
  }
}

/// Which file to keep if an uploaded book is already present.
enum AutoMerge {
  ignore,
  newer,
  older,
  replace,
  both
}

abstract interface class Book {
  int get id;
  String get name;
  String? get path;

  /// Downloads the stored file, or a finished conversion when [format] differs from it
  /// (throws a ConflictException if it has not been converted yet, see [convert]).
  Future<KuebikoDownload> download([Formats? format]);

  /// Requests a conversion; finished conversions are reused until they expire.
  Future<Conversion> convert(Formats format);

  Future<Conversion> convertStatus(String convertId);

  Future<void> delete();

  Future<Map> metadata();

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
    List<String>? locked
  });

  /// Admin: fetches the metadata again (locked fields stay).
  Future<Task> renewMetadata();

  Future<Uint8List> cover({int? maxWidth, int? maxHeight});

  Future<void> setProgress(Progress progress);

  Future<Progress> getProgress();
}
