import 'dart:typed_data';

import '../json.dart';
import '../kuebiko_http_client.dart';

/// The head of a series page (#26): data from AniList, if the server has it.
class SeriesDetails {
  SeriesDetails({
    required this.volumes,
    required this.libraryName,
    required this.anilist,
    required this.anilistLocked,
    required this.staff,
    required this.characters,
  });

  /// Volumes in the library.
  final int volumes;
  final String? libraryName;
  final AniListInfo? anilist;

  /// The AniList id was set by an admin.
  final bool anilistLocked;
  final List<SeriesPerson> staff;
  final List<SeriesPerson> characters;

  factory SeriesDetails.fromJson(Map json, KuebikoHttpClient httpClient) {
    List<SeriesPerson> people(Object? list) => [
      for (final entry in (list as List? ?? const [])) SeriesPerson.fromJson(entry as Map, httpClient),
    ];
    final anilist = json['anilist'];
    return SeriesDetails(
      volumes: toInt(json['volumes']) ?? 0,
      libraryName: (json['library'] as Map?)?['name']?.toString(),
      anilist: anilist is Map ? AniListInfo.fromJson(anilist) : null,
      anilistLocked: json['anilist_locked'] == true,
      staff: people(json['staff']),
      characters: people(json['characters']),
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

/// A writer, artist or character of a series.
class SeriesPerson {
  SeriesPerson({
    required this.anilistId,
    required this.name,
    this.nativeName,
    required this.role,
    required this.url,
    String? image,
    KuebikoHttpClient? httpClient,
  }) : _image = image,
       _httpClient = httpClient;

  final int anilistId;
  final String name;
  final String? nativeName;

  /// Staff: "Story", "Art", "Story & Art"; characters: MAIN or SUPPORTING.
  final String role;

  /// The page at AniList.
  final String url;
  final String? _image;
  final KuebikoHttpClient? _httpClient;

  bool get hasImage => _image != null;

  factory SeriesPerson.fromJson(Map json, KuebikoHttpClient httpClient) => SeriesPerson(
    anilistId: toInt(json['anilist_id']) ?? 0,
    name: json['name']?.toString() ?? '',
    nativeName: json['native_name']?.toString(),
    role: json['role']?.toString() ?? '',
    url: json['url']?.toString() ?? '',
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

/// Suggestions of a series page (#27): series on this server and AniList titles that are not here.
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

  /// `anilist` (recommended there) or `genres` (shared genres, author, type).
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

/// A title AniList recommends that is not on this server.
class AniListTitle {
  AniListTitle({required this.anilistId, required this.title, this.format, required this.url, String? image, KuebikoHttpClient? httpClient})
    : _image = image,
      _httpClient = httpClient;

  final int anilistId;
  final String title;
  final String? format;
  final String url;
  final String? _image;
  final KuebikoHttpClient? _httpClient;

  bool get hasImage => _image != null;

  factory AniListTitle.fromJson(Map json, KuebikoHttpClient httpClient) => AniListTitle(
    anilistId: toInt(json['anilist_id']) ?? 0,
    title: json['title']?.toString() ?? '',
    format: json['format']?.toString(),
    url: json['url']?.toString() ?? '',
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
