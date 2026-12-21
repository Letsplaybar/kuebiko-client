class Progress {
  final int currentPage;

  /// 0 if the server does not know the page count (yet).
  final int maxPage;

  Progress({required this.currentPage, required this.maxPage});

  bool get isFinished => maxPage > 0 && currentPage >= maxPage;
}
