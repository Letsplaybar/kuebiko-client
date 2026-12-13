import 'package:kuebiko_client/src/exception/file_not_found_exception.dart';
import 'package:kuebiko_client/src/interfaces/library_cache.dart';
import 'package:kuebiko_client/src/kuebiko_http_client.dart';
import 'package:kuebiko_client/src/models/library.dart';

import '../interfaces/cache_controller.dart';
import '../interfaces/library.dart';

class KuebikoLibraryCache implements LibraryCache {

  List<Library> _elements = [];
  bool init = true;
  final KuebikoHttpClient _httpClient;
  final CacheController _cacheController;

  KuebikoLibraryCache(this._cacheController, this._httpClient);

  Library? _find(String id) {
    for (Library element in _elements) {
      if (element.id.toString() == id) {
        return element;
      }
    }
    return null;
  }

  /// Throws a FileNotFoundException if the server does not know the library.
  Future<Library> getById(String id) async {
    Library? library = _find(id);
    if (library == null) {
      await update();
      library = _find(id);
    }
    if (library == null) {
      throw FileNotFoundException();
    }
    return library;
  }

  List<Library> getAll() => List.of(_elements);

  Future<void> update() async {
    _elements = await KuebikoLibrary.getAll(_cacheController, this._httpClient);
    init = false;
  }
}
