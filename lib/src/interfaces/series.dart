import 'dart:typed_data';

import '../models/book/book_sorting.dart';
import '../models/book/sorting_direction.dart';
import '../models/book/book_type.dart';
import 'book.dart';
import '../models/follow/series_follow.dart';
import '../models/series/series_details.dart';
import '../models/series/series_source_ids.dart';
import '../models/series/series_suggestions.dart';
import '../models/series/series_reviews.dart';
import '../models/series/series_review.dart';

abstract interface class Series {

  String get id;
  String get name;
  String? get author;
  String get description;
  int? get numberOfVolumes;
  String get publisher;
  String get language;

  /// The genres separated by `, ` (see [genres]).
  String get genre;

  /// The age rating if it is a number (see [ageRatingText]).
  int? get ageRating;

  /// The type as sent by the server, e.g. `Manga` or `Light Novel` (see [bookType]).
  String get type;

  /// The genres as a list.
  List<String> get genres;

  /// The age rating as stored on the server (it can also be text).
  String? get ageRatingText;

  BookType? get bookType;

  /// Fields the metadata worker must not overwrite.
  List<String> get locked;

  /// Exactly these fields locked, saved with [update] (#43). The setters of the fields lock theirs, too.
  set locked(List<String> fields);

  void set name(String name);

  void set author(String? author);

  void set description(String description);

  void set numberOfVolumes(int? numberOfVolumes);

  void set publisher(String publisher);

  void set language(String language);

  /// Comma separated genres.
  void set genre(String genre);

  void set ageRating(int? ageRating);

  void set type(String type);

  void set genres(List<String> genres);

  void set ageRatingText(String? ageRating);

  void set bookType(BookType? type);

  /// Admin: saves all fields and locks.
  Future<void> update();

  /// Admin: sets the ids at the sources (#26, #50, #34). Only the keys given are changed: a number sets the id,
  /// `null` removes it. Keys: [SeriesSourceIds.anilist], [SeriesSourceIds.mangabaka], [SeriesSourceIds.anisearch].
  /// The server keeps ids set this way and loads the details again.
  Future<void> setSourceIds(Map<String, int?> ids);

  /// Admin
  Future<void> delete();

  Future<List<Book>> books(BookSorting sorting, SortingDirection direction);

  /// Whether one of the volumes has a cover; the series then shows the one of its first volume.
  bool get hasCover;

  /// The cover of volume 1, else of the lowest number with a cover; `null` without one.
  Future<Uint8List?> cover({int? maxWidth, int? maxHeight});

  /// AniList data of the series page (#26); null where a server does not have them.
  Future<SeriesDetails?> details();

  /// Similar series on this server and AniList titles that are not here (#27); null where not offered.
  Future<SeriesSuggestions?> suggestions();

  /// Reviews from AniList, the most helpful first (#28): only the summary, the whole text is behind
  /// [SeriesReview.url]. Null where not offered.
  Future<SeriesReviews?> reviews({int page = 1, int perPage = 10});

  /// Whether and what for the user follows this series (#31); null when not.
  SeriesFollow? get follow;

  /// Follows the series; following again changes what to hear about. Both are on for a new follow.
  Future<SeriesFollow> setFollow({bool? newVolumes, bool? releases});

  /// Stops following; reading the series does not follow it again.
  Future<void> unfollow();

  Series unlockName();

  Series unlockAuthor();

  Series unlockDescription();

  Series unlockNumberOfVolumes();

  Series unlockPublisher();

  Series unlockLanguage();

  Series unlockGenre();

  Series unlockAgeRating();

  Series unlockType();

  Series lockName();

  Series lockAuthor();

  Series lockDescription();

  Series lockNumberOfVolumes();

  Series lockPublisher();

  Series lockLanguage();

  Series lockGenre();

  Series lockAgeRating();

  Series lockType();
}
