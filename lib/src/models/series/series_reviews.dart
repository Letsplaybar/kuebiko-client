import '../../json.dart';
import 'series_review.dart';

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
