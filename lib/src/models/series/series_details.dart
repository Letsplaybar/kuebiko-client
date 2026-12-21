import '../../json.dart';
import '../follow/series_follow.dart';
import '../../kuebiko_http_client.dart';
import 'anilist_info.dart';
import 'manga_baka_info.dart';
import 'anisearch_info.dart';
import 'series_person.dart';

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
