class KuebikoDownload {
  final Stream<List<int>> stream;
  final int length;

  /// File name suggested by the server (Content-Disposition), if any.
  final String? filename;

  KuebikoDownload({required this.stream, required this.length, this.filename});
}
