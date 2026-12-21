import 'dart:typed_data';

import '../../json.dart';
import '../../kuebiko_http_client.dart';

/// An author of a library (#54) with the series and the books without a series they wrote.
class LibraryAuthor {
  LibraryAuthor({
    required this.name,
    required this.key,
    required this.seriesIds,
    required this.bookIds,
    required this.bookCount,
    String? image,
    KuebikoHttpClient? httpClient,
  }) : _image = image,
       _httpClient = httpClient;

  /// `null` for books without an author.
  final String? name;

  /// Tells authors apart; spellings of one person share it. Empty for books without an author.
  final String key;
  final List<int> seriesIds;

  /// Books without a series.
  final List<int> bookIds;

  /// All books, also those in series.
  final int bookCount;

  final String? _image;
  final KuebikoHttpClient? _httpClient;

  /// A picture of a person of AniList with this name, from a series of the library.
  bool get hasImage => _image != null;

  factory LibraryAuthor.fromJson(Map json, [KuebikoHttpClient? httpClient]) => LibraryAuthor(
        name: json['name']?.toString(),
        key: json['key']?.toString() ?? '',
        seriesIds: ((json['series'] as List?) ?? const []).map(toInt).whereType<int>().toList(),
        bookIds: ((json['books'] as List?) ?? const []).map(toInt).whereType<int>().toList(),
        bookCount: toInt(json['book_count']) ?? 0,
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
