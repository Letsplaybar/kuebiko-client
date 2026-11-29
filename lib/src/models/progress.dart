class Progress {
  final int currentPage;

  /// Unknown for some books (e.g. before the import finished).
  final int? maxPage;

  Progress({required this.currentPage, this.maxPage});

  bool get isFinished => maxPage != null && currentPage >= maxPage!;
}
