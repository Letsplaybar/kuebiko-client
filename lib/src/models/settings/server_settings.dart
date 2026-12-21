import '../../json.dart';
import 'smtp_config.dart';
import 'metadata_provider.dart';
import 'series_source.dart';

/// Server settings (`GET/POST /v1/settings`). Secrets are returned masked ([SmtpConfig.mask]).
class ServerSettings {
  final Uri? url;

  /// Seconds between automatic library scans (0 = off).
  final int? scanInterval;
  final SmtpConfig? smtp;
  final String? anilistToken;
  final String? googleBooksKey;

  /// The application of this server at AniList (#17): ID and secret (comes back masked) and, if the default does not
  /// do, the address AniList sends users back to.
  final String? anilistClientId;
  final String? anilistClientSecret;
  final String? anilistRedirectUri;

  /// The address that counts, to enter at AniList. Read only.
  final String? anilistRedirectUriEffective;

  /// The application of this server at aniSearch (#35), like the one at AniList.
  final String? anisearchClientId;
  final String? anisearchClientSecret;
  final String? anisearchRedirectUri;
  final String? anisearchRedirectUriEffective;

  /// The application of this server at MangaBaka (#76), of the kind "Web", like the one at aniSearch.
  final String? mangabakaClientId;
  final String? mangabakaClientSecret;
  final String? mangabakaRedirectUri;
  final String? mangabakaRedirectUriEffective;

  /// Optional token for aniSearch (#34), stored encrypted; comes back masked.
  final String? anisearchToken;

  /// aniSearch refused [anisearchToken]; the worker asks without it until a new one is set. Read only.
  final bool? anisearchTokenInvalid;
  final List<MetadataProvider>? providerOrder;

  /// The sources of series details in use; an empty list switches all off.
  final List<SeriesSource>? seriesSources;

  /// 0.5 - 1: minimum score for an automatic metadata match.
  final double? matchThreshold;

  /// Ask an administrator for uncertain metadata matches.
  final bool? metadataReview;

  /// Keep the original file after converting an upload to EPUB.
  final bool? keepOriginal;

  /// Seconds until converted files are deleted.
  final int? conversionTtl;

  ServerSettings({
    this.url,
    this.scanInterval,
    this.smtp,
    this.anilistToken,
    this.googleBooksKey,
    this.anilistClientId,
    this.anilistClientSecret,
    this.anilistRedirectUri,
    this.anilistRedirectUriEffective,
    this.anisearchClientId,
    this.anisearchClientSecret,
    this.anisearchRedirectUri,
    this.anisearchRedirectUriEffective,
    this.mangabakaClientId,
    this.mangabakaClientSecret,
    this.mangabakaRedirectUri,
    this.mangabakaRedirectUriEffective,
    this.anisearchToken,
    this.anisearchTokenInvalid,
    this.providerOrder,
    this.seriesSources,
    this.matchThreshold,
    this.metadataReview,
    this.keepOriginal,
    this.conversionTtl
  });

  factory ServerSettings.fromJson(Map json) => ServerSettings(
      url: json['url'] == null ? null : Uri.tryParse(json['url'].toString()),
      scanInterval: toInt(json['scan_interval']),
      smtp: json['smtp'] is Map ? SmtpConfig.fromJson(json['smtp']) : null,
      anilistToken: json['anilist_token'],
      googleBooksKey: json['google_books_key'],
      anilistClientId: json['anilist_client_id'],
      anilistClientSecret: json['anilist_client_secret'],
      anilistRedirectUri: json['anilist_redirect_uri'],
      anilistRedirectUriEffective: json['anilist_redirect_uri_effective'],
      anisearchClientId: json['anisearch_client_id'],
      anisearchClientSecret: json['anisearch_client_secret'],
      anisearchRedirectUri: json['anisearch_redirect_uri'],
      anisearchRedirectUriEffective: json['anisearch_redirect_uri_effective'],
      mangabakaClientId: json['mangabaka_client_id'],
      mangabakaClientSecret: json['mangabaka_client_secret'],
      mangabakaRedirectUri: json['mangabaka_redirect_uri'],
      mangabakaRedirectUriEffective: json['mangabaka_redirect_uri_effective'],
      anisearchToken: json['anisearch_token'],
      anisearchTokenInvalid: json['anisearch_token_invalid'] is bool ? json['anisearch_token_invalid'] : null,
      providerOrder: json['provider_order'] is List
          ? (json['provider_order'] as List).map(MetadataProvider.fromValue).whereType<MetadataProvider>().toList()
          : null,
      seriesSources: json['series_sources'] is List
          ? (json['series_sources'] as List).map(SeriesSource.fromValue).whereType<SeriesSource>().toList()
          : null,
      matchThreshold: toNum(json['match_threshold'])?.toDouble(),
      metadataReview: json['metadata_review'] is bool ? json['metadata_review'] : null,
      keepOriginal: json['keep_original'] is bool ? json['keep_original'] : null,
      conversionTtl: toInt(json['conversion_ttl'])
  );

  /// Only the fields that are set; the server changes only the fields it receives.
  Map<String, dynamic> toJson() => withoutNulls({
    'url': url?.toString(),
    'scan_interval': scanInterval,
    'smtp': smtp?.toJson(),
    'anilist_token': anilistToken,
    'google_books_key': googleBooksKey,
    'anilist_client_id': anilistClientId,
    'anilist_client_secret': anilistClientSecret,
    'anilist_redirect_uri': anilistRedirectUri,
    'anisearch_client_id': anisearchClientId,
    'anisearch_client_secret': anisearchClientSecret,
    'anisearch_redirect_uri': anisearchRedirectUri,
    'mangabaka_client_id': mangabakaClientId,
    'mangabaka_client_secret': mangabakaClientSecret,
    'mangabaka_redirect_uri': mangabakaRedirectUri,
    'anisearch_token': anisearchToken,
    'provider_order': providerOrder?.map((provider) => provider.value).toList(),
    'series_sources': seriesSources?.map((source) => source.value).toList(),
    'match_threshold': matchThreshold,
    'metadata_review': metadataReview,
    'keep_original': keepOriginal,
    'conversion_ttl': conversionTtl
  });
}
