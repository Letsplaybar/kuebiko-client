import '../../kuebiko_http_client.dart';
import 'suggested_series.dart';
import 'anilist_title.dart';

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
