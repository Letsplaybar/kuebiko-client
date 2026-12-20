import '../json.dart';
import 'smtp_config.dart';

enum MetadataProvider {
  anilist('anilist'),
  googleBooks('google_books'),
  openlibrary('openlibrary');

  final String value;

  const MetadataProvider(this.value);

  static MetadataProvider? fromValue(dynamic value) {
    for (MetadataProvider provider in MetadataProvider.values) {
      if (provider.value == value) {
        return provider;
      }
    }
    return null;
  }
}

/// Sources of series data (#50, #34). In the settings they come in the order they are asked (#64); one that is not
/// in the list is off.
enum SeriesSource {
  anilist('anilist'),
  anisearch('anisearch'),
  mangabaka('mangabaka');

  final String value;

  const SeriesSource(this.value);

  static SeriesSource? fromValue(dynamic value) {
    for (SeriesSource source in SeriesSource.values) {
      if (source.value == value) {
        return source;
      }
    }
    return null;
  }
}

/// Server settings (`GET/POST /v1/settings`). Secrets are returned masked ([SmtpConfig.mask]).
class ServerSettings {
  final Uri? url;

  /// Seconds between automatic library scans (0 = off).
  final int? scanInterval;
  final SmtpConfig? smtp;
  final String? anilistToken;
  final String? googleBooksKey;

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
    'anisearch_token': anisearchToken,
    'provider_order': providerOrder?.map((provider) => provider.value).toList(),
    'series_sources': seriesSources?.map((source) => source.value).toList(),
    'match_threshold': matchThreshold,
    'metadata_review': metadataReview,
    'keep_original': keepOriginal,
    'conversion_ttl': conversionTtl
  });
}
