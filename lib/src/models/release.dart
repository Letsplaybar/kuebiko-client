import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../json.dart';
import '../kuebiko_http_client.dart';

/// A volume in shops (#32), as a notification names it.
class ReleaseVolume {
  const ReleaseVolume({required this.number, this.releaseDate, this.url, this.isbn, this.publisher, this.available = false});

  final int number;

  /// YYYY-MM-DD; ends with "-00" when only the month is known.
  final String? releaseDate;

  /// The volume at Google Books, else the series at aniSearch.
  final String? url;
  final String? isbn;
  final String? publisher;

  /// Out in shops; otherwise announced.
  final bool available;

  static ReleaseVolume? fromJson(Object? json) => json is Map
      ? ReleaseVolume(
          number: toInt(json['number']) ?? 0,
          releaseDate: json['release_date']?.toString(),
          url: json['url']?.toString(),
          isbn: json['isbn']?.toString(),
          publisher: json['publisher']?.toString(),
          available: json['available'] == true,
        )
      : null;

  /// The date for people: "15.01.2027", or "01.2027" when only the month is known.
  String? get dateText {
    final date = releaseDate;
    if (date == null || date.length != 10) return null;
    final [year, month, day] = date.split('-');
    return day == '00' ? '$month.$year' : '$day.$month.$year';
  }
}

/// A new or announced volume of a series in its language (#32).
class Release {
  const Release({
    required this.id,
    required this.seriesId,
    required this.seriesName,
    this.libraryId,
    this.title,
    required this.volume,
    this.onServer = false,
  });

  final int id;
  final int seriesId;
  final String seriesName;
  final int? libraryId;
  final String? title;
  final ReleaseVolume volume;

  /// The volume is on this server already.
  final bool onServer;

  factory Release.fromJson(Map json) {
    final series = json['series'] as Map? ?? const {};
    return Release(
      id: toInt(json['id']) ?? 0,
      seriesId: toInt(series['id']) ?? 0,
      seriesName: series['name']?.toString() ?? '',
      libraryId: toInt(series['library_id']),
      title: json['title']?.toString(),
      volume: ReleaseVolume.fromJson(json)!,
      onServer: json['on_server'] == true,
    );
  }
}

/// Releases in shops (#32); only Kuebiko servers offer them.
class Releases {
  Releases(this._httpClient);

  final KuebikoHttpClient _httpClient;

  /// New and announced volumes of the series the user follows for releases: announced first, then the latest.
  Future<List<Release>> list() => _get('/releases');

  /// New and announced volumes of one series, the highest number first.
  Future<List<Release>> ofSeries(int seriesId) => _get('/series/$seriesId/releases');

  /// The volumes of a series that are not on the server, by number (#69).
  Future<List<MissingVolume>> missing(int seriesId) async {
    Response res = await _httpClient.get(_httpClient.config.generateApiUri('/series/$seriesId/missing'));
    List raw = jsonBody(res)['missing'] ?? [];
    return raw.map((entry) => MissingVolume.fromJson(entry as Map)).toList();
  }

  /// The cover Kuebiko keeps for a volume that is not on the server (#69), see [MissingVolume.coverRelease].
  Future<Uint8List?> cover(int releaseId, {int? maxWidth}) => _httpClient.getBytes(
    _httpClient.config.generateApiUri('/releases/$releaseId/cover', queryParameters: {'max-width': maxWidth}),
    headers: {'Accept': 'image/*'},
  );

  Future<List<Release>> _get(String path) async {
    Response res = await _httpClient.get(_httpClient.config.generateApiUri(path));
    List raw = jsonBody(res)['releases'] ?? [];
    return raw.map((entry) => Release.fromJson(entry as Map)).toList();
  }
}

/// A volume of a series that is not on the server (#69), with a search link to the Kobo store.
class MissingVolume {
  const MissingVolume({required this.volume, this.title, this.coverUrl, this.source = 'series', this.koboUrl, this.bookwalkerUrl, this.jncUrl, this.priceAmount, this.priceCurrency, this.fromBookwalker = false, this.coverRelease});

  /// Number, date, ISBN, publisher and whether it is out.
  final ReleaseVolume volume;
  final String? title;
  final String? coverUrl;

  /// `anisearch`, `google_books`, or `series` (the number of volumes or a gap).
  final String source;
  final String? koboUrl;

  /// Only for English series: with an ISBN the volume itself at BookWalker, else a search for the series.
  final String? bookwalkerUrl;

  /// The volume at J-Novel Club, where it is sold, for its English series.
  final String? jncUrl;

  /// The price at BookWalker (#53) in the smallest unit of [priceCurrency], 799 for $7.99.
  final int? priceAmount;
  final String? priceCurrency;

  /// Data of the volume come from the export of BookWalker: show the attribution to M12 Media LLC.
  final bool fromBookwalker;

  /// The release whose cover Kuebiko keeps in the library (#69); load it with [Releases.cover].
  final int? coverRelease;

  factory MissingVolume.fromJson(Map json) => MissingVolume(
    volume: ReleaseVolume.fromJson(json)!,
    title: json['title']?.toString(),
    coverUrl: json['cover_url']?.toString(),
    source: json['source']?.toString() ?? 'series',
    koboUrl: (json['links'] as Map?)?['kobo']?.toString(),
    bookwalkerUrl: (json['links'] as Map?)?['bookwalker']?.toString(),
    jncUrl: (json['links'] as Map?)?['jnc']?.toString(),
    priceAmount: toInt((json['price'] as Map?)?['amount']),
    priceCurrency: (json['price'] as Map?)?['currency']?.toString(),
    fromBookwalker: json['bookwalker_data'] == true,
    coverRelease: toInt(json['cover_release']),
  );
}
