import '../../json.dart';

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
