import '../../json.dart';
import 'release_volume.dart';
import 'releases.dart';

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
