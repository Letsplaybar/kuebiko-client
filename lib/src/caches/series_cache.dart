import 'package:kuebiko_client/src/exception/file_not_found_exception.dart';
import 'package:kuebiko_client/src/kuebiko_http_client.dart';

import '../interfaces/cache_controller.dart';
import '../interfaces/series.dart';
import '../interfaces/series_cache.dart';
import '../models/series.dart';

class KuebikoSeriesCache implements SeriesCache {

  List<Series> _elements = [];
  bool init = true;
  final CacheController _cacheController;
  final KuebikoHttpClient _httpClient;

  KuebikoSeriesCache(this._cacheController, this._httpClient);

  Series? _find(int id) {
    for (Series element in _elements) {
      if (element.id == id) {
        return element;
      }
    }
    return null;
  }

  /// Throws a FileNotFoundException if the server does not know the series.
  Future<Series> getById(int id) async {
    Series? series = _find(id);
    if (series == null) {
      await update();
      series = _find(id);
    }
    if (series == null) {
      throw FileNotFoundException();
    }
    return series;
  }

  List<Series> getAll() => List.unmodifiable(_elements);

  Future<void> update() async {
    _elements = await KuebikoSeries.getAll(_cacheController, _httpClient);
    init = false;
  }
}
