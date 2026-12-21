import 'dart:typed_data';

import '../json.dart';
import 'follow.dart';
import '../kuebiko_http_client.dart';

/// The head of a series page (#26): data from AniList, MangaBaka (#50) and aniSearch (#34), if the server has it.
class SeriesDetails {
  SeriesDetails({
    required this.volumes,
    required this.libraryName,
    required this.anilist,
    required this.anilistLocked,
    this.mangabaka,
    this.mangabakaLocked = false,
    this.anisearch,
    this.anisearchLocked = false,
    required this.staff,
    required this.characters,
    this.sourceOrder = const ['anilist', 'anisearch', 'mangabaka'],
    this.follow,
  });

  /// Whether and what for the user follows the series (#31); null when not.
  final SeriesFollow? follow;

  /// The sources that are on, in their order (#64); a source that is off has no info here.
  final List<String> sourceOrder;

  /// Volumes in the library.
  final int volumes;
  final String? libraryName;
  final AniListInfo? anilist;

  /// The AniList id was set by an admin.
  final bool anilistLocked;
  final MangaBakaInfo? mangabaka;

  /// The MangaBaka id was set by an admin.
  final bool mangabakaLocked;
  final AniSearchInfo? anisearch;

  /// The aniSearch id was set by an admin.
  final bool anisearchLocked;

  /// From the first source in [sourceOrder] that knows some (see [SeriesPerson.source]); a missing picture comes from
  /// a person of AniList with the same name.
  final List<SeriesPerson> staff;

  /// Like [staff]: AniList or aniSearch.
  final List<SeriesPerson> characters;

  factory SeriesDetails.fromJson(Map json, KuebikoHttpClient httpClient) {
    List<SeriesPerson> people(Object? list) => [
      for (final entry in (list as List? ?? const [])) SeriesPerson.fromJson(entry as Map, httpClient),
    ];
    final anilist = json['anilist'], mangabaka = json['mangabaka'], anisearch = json['anisearch'];
    return SeriesDetails(
      follow: SeriesFollow.fromJson(json['follow']),
      volumes: toInt(json['volumes']) ?? 0,
      libraryName: (json['library'] as Map?)?['name']?.toString(),
      anilist: anilist is Map ? AniListInfo.fromJson(anilist) : null,
      anilistLocked: json['anilist_locked'] == true,
      mangabaka: mangabaka is Map ? MangaBakaInfo.fromJson(mangabaka) : null,
      mangabakaLocked: json['mangabaka_locked'] == true,
      anisearch: anisearch is Map ? AniSearchInfo.fromJson(anisearch) : null,
      anisearchLocked: json['anisearch_locked'] == true,
      staff: people(json['staff']),
      characters: people(json['characters']),
      sourceOrder: json['source_order'] is List
          ? [for (final source in json['source_order'] as List) source.toString()]
          : const ['anilist', 'anisearch', 'mangabaka'],
    );
  }
}

class AniListInfo {
  AniListInfo({required this.id, required this.url, this.status, this.averageScore});

  final int id;
  final String url;

  /// RELEASING, FINISHED, HIATUS, CANCELLED, NOT_YET_RELEASED
  final String? status;

  /// 0 to 100.
  final int? averageScore;

  factory AniListInfo.fromJson(Map json) => AniListInfo(
    id: toInt(json['id']) ?? 0,
    url: json['url']?.toString() ?? '',
    status: json['status']?.toString(),
    averageScore: toInt(json['average_score']),
  );
}

/// Keys for [Series.setSourceIds].
abstract final class SeriesSourceIds {
  static const anilist = 'anilist_id';
  static const mangabaka = 'mangabaka_id';
  static const anisearch = 'anisearch_id';
}

/// The entry of a series at MangaBaka (#50).
class MangaBakaInfo {
  MangaBakaInfo({required this.id, this.url, this.status, this.rating});

  final int id;
  final String? url;

  /// releasing, completed, hiatus, cancelled, upcoming, unknown
  final String? status;

  /// 0 to 100.
  final int? rating;

  factory MangaBakaInfo.fromJson(Map json) => MangaBakaInfo(
    id: toInt(json['id']) ?? 0,
    url: json['url']?.toString(),
    status: json['status']?.toString(),
    rating: toInt(json['rating']),
  );
}

/// The entry of a series at aniSearch (#34).
class AniSearchInfo {
  AniSearchInfo({required this.id, this.url, this.status, this.score, this.rank, this.synopsis, this.synopsisSource, this.synopsisLanguage});

  final int id;

  /// The entry at aniSearch. A [synopsis] with [synopsisSource] `anisearch` may only be shown with this link.
  final String? url;

  /// In German, as aniSearch writes it.
  final String? status;

  /// 0 to 100.
  final int? score;
  final int? rank;

  /// German if there is one, else English.
  final String? synopsis;

  /// `anisearch` or `blurb` (the publisher's text).
  final String? synopsisSource;
  final String? synopsisLanguage;

  factory AniSearchInfo.fromJson(Map json) {
    final synopsis = json['synopsis'];
    return AniSearchInfo(
      id: toInt(json['id']) ?? 0,
      url: json['url']?.toString(),
      status: json['status']?.toString(),
      score: toInt(json['score']),
      rank: toInt(json['rank']),
      synopsis: synopsis is Map ? synopsis['text']?.toString() : null,
      synopsisSource: synopsis is Map ? synopsis['source']?.toString() : null,
      synopsisLanguage: synopsis is Map ? synopsis['language']?.toString() : null,
    );
  }
}

/// A writer, artist or character of a series.
class SeriesPerson {
  SeriesPerson({
    this.anilistId,
    required this.name,
    this.nativeName,
    required this.role,
    this.url,
    this.source = 'anilist',
    String? image,
    KuebikoHttpClient? httpClient,
  }) : _image = image,
       _httpClient = httpClient;

  /// Null for people MangaBaka names.
  final int? anilistId;
  final String name;
  final String? nativeName;

  /// Staff: "Story", "Art", "Story & Art"; characters: MAIN or SUPPORTING.
  final String role;

  /// The page at AniList or aniSearch, or of the series at MangaBaka.
  final String? url;

  /// `anilist`, `anisearch` or `mangabaka`.
  final String source;
  final String? _image;
  final KuebikoHttpClient? _httpClient;

  bool get hasImage => _image != null;

  factory SeriesPerson.fromJson(Map json, KuebikoHttpClient httpClient) => SeriesPerson(
    anilistId: toInt(json['anilist_id']),
    name: json['name']?.toString() ?? '',
    nativeName: json['native_name']?.toString(),
    role: json['role']?.toString() ?? '',
    url: json['url']?.toString(),
    source: json['source']?.toString() ?? 'anilist',
    image: json['image']?.toString(),
    httpClient: httpClient,
  );

  /// The picture, or null without one.
  Future<Uint8List?> image({int? maxWidth}) async {
    final image = _image, client = _httpClient;
    if (image == null || client == null) return null;
    final path = image.replaceFirst(RegExp(r'^/v1'), '');
    Uri uri = client.config.generateApiUri(path, queryParameters: {'max-width': maxWidth});
    return client.getBytes(uri, headers: {'Accept': 'image/*'});
  }
}

/// Suggestions of a series page (#27): series on this server and titles from AniList and MangaBaka (#50) that are
/// not here.
class SeriesSuggestions {
  SeriesSuggestions({required this.here, required this.elsewhere});

  final List<SuggestedSeries> here;
  final List<AniListTitle> elsewhere;

  factory SeriesSuggestions.fromJson(Map json, KuebikoHttpClient httpClient) => SeriesSuggestions(
    here: [for (final entry in (json['series'] as List? ?? const [])) SuggestedSeries.fromJson(entry as Map)],
    elsewhere: [
      for (final entry in (json['elsewhere'] as List? ?? const [])) AniListTitle.fromJson(entry as Map, httpClient),
    ],
  );
}

class SuggestedSeries {
  SuggestedSeries({required this.id, required this.name, this.libraryId, this.libraryName, required this.hasCover, required this.reason});

  final String id;
  final String name;
  final int? libraryId;
  final String? libraryName;
  final bool hasCover;

  /// `anilist` or `mangabaka` (recommended there) or `genres` (shared genres, author, type).
  final String reason;

  factory SuggestedSeries.fromJson(Map json) => SuggestedSeries(
    id: json['id'].toString(),
    name: json['name']?.toString() ?? '',
    libraryId: toInt((json['library'] as Map?)?['id']),
    libraryName: (json['library'] as Map?)?['name']?.toString(),
    hasCover: json['cover'] == true,
    reason: json['reason']?.toString() ?? '',
  );
}

/// A title AniList or MangaBaka recommends that is not on this server.
class AniListTitle {
  AniListTitle({
    this.anilistId,
    this.mangabakaId,
    required this.title,
    this.format,
    this.rating,
    required this.url,
    this.source = 'anilist',
    String? image,
    KuebikoHttpClient? httpClient,
  }) : _image = image,
       _httpClient = httpClient;

  final int? anilistId;
  final int? mangabakaId;
  final String title;
  final String? format;

  /// AniList: votes for the recommendation; MangaBaka: rating of the series, 0 to 100.
  final int? rating;
  final String url;

  /// `anilist` or `mangabaka`: who recommends it and where [url] leads.
  final String source;
  final String? _image;
  final KuebikoHttpClient? _httpClient;

  bool get hasImage => _image != null;

  factory AniListTitle.fromJson(Map json, KuebikoHttpClient httpClient) => AniListTitle(
    anilistId: toInt(json['anilist_id']),
    mangabakaId: toInt(json['mangabaka_id']),
    title: json['title']?.toString() ?? '',
    format: json['format']?.toString(),
    rating: toInt(json['rating']),
    url: json['url']?.toString() ?? '',
    source: json['source']?.toString() ?? 'anilist',
    image: json['image']?.toString(),
    httpClient: httpClient,
  );

  Future<Uint8List?> image({int? maxWidth}) async {
    final image = _image, client = _httpClient;
    if (image == null || client == null) return null;
    Uri uri = client.config.generateApiUri(image.replaceFirst(RegExp(r'^/v1'), ''), queryParameters: {'max-width': maxWidth});
    return client.getBytes(uri, headers: {'Accept': 'image/*'});
  }
}

/// One page of reviews of a series (#28).
class SeriesReviews {
  SeriesReviews({required this.reviews, required this.page, required this.perPage, required this.total});

  final List<SeriesReview> reviews;
  final int page;
  final int perPage;

  /// Reviews of the series on all pages.
  final int total;

  bool get hasMore => page * perPage < total;

  factory SeriesReviews.fromJson(Map json) => SeriesReviews(
    reviews: [for (final entry in (json['reviews'] as List? ?? const [])) SeriesReview.fromJson(entry as Map)],
    page: toInt(json['page']) ?? 1,
    perPage: toInt(json['per_page']) ?? 10,
    total: toInt(json['total']) ?? 0,
  );
}

/// A review from AniList: its summary as plain text; the whole text is at [url].
class SeriesReview {
  SeriesReview({
    required this.anilistId,
    required this.summary,
    this.score,
    required this.rating,
    required this.ratingAmount,
    required this.author,
    this.writtenAt,
    required this.url,
  });

  final int anilistId;
  final String summary;

  /// 0 to 100, as the author rated the series.
  final int? score;

  /// How many of [ratingAmount] voters found it helpful.
  final int rating;
  final int ratingAmount;
  final String author;
  final DateTime? writtenAt;
  final String url;

  factory SeriesReview.fromJson(Map json) => SeriesReview(
    anilistId: toInt(json['anilist_id']) ?? 0,
    summary: json['summary']?.toString() ?? '',
    score: toInt(json['score']),
    rating: toInt(json['rating']) ?? 0,
    ratingAmount: toInt(json['rating_amount']) ?? 0,
    author: json['author']?.toString() ?? '',
    writtenAt: DateTime.tryParse(json['written_at']?.toString() ?? ''),
    url: json['url']?.toString() ?? '',
  );
}
