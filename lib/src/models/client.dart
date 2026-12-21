import 'dart:convert';

import 'package:dio/dio.dart';

import '../caches/cache_controller.dart';
import '../exception/server_maintenance_exception.dart';
import 'book/book_sorting.dart';
import 'book/sorting_direction.dart';
import 'book/book_type.dart';
import '../interfaces/book.dart';
import '../interfaces/cache_controller.dart';
import '../interfaces/client.dart';
import '../interfaces/library.dart';
import '../interfaces/series.dart';
import '../interfaces/user.dart';
import '../json.dart';
import '../kuebiko_config.dart';
import '../kuebiko_http_client.dart';
import 'book/book.dart';
import 'library/library.dart';
import 'series/series.dart';
import 'user/device.dart';
import 'follow/follows.dart';
import 'release/releases.dart';
import 'auth/passkeys.dart';
import 'auth/two_factor.dart';
import 'notification/notifications.dart';
import 'user/account_links.dart';
import 'settings/documentation_links.dart';
import 'settings/server_status.dart';
import 'settings/settings.dart';
import 'task/task.dart';
import 'user/user.dart';

class KuebikoClient implements Client {

  final KuebikoConfig _config;
  late final KuebikoHttpClient _client;
  late final CacheController _cacheController;
  late final Settings _settings;
  late final Future<void> _initialization;

  bool _initialized = false;

  KuebikoHttpClient get client => _client;

  CacheController get cacheController => _cacheController;

  KuebikoClient(this._config) {
    _client = KuebikoHttpClient(_config);
    _settings = Settings(_client);
    _cacheController = KuebikoCacheController(_client);

    _initialization = _initialize();
    // errors are reported to the first caller that waits for the initialization
    _initialization.catchError((_) {});
  }

  Future<void> _initialize() async {
    if (this._config.apiKey != null) {
      await _cacheController.libraryCache.update();
      await _cacheController.seriesCache.update();
      this._initialized = true;
    }
  }

  /// Creates an API key with the login credentials and returns a client using it.
  /// The server expects the e-mail address of the account as [username].
  /// A second factor (#20) goes in [twoFactorCode]; without it a user who has one gets a [TwoFactorException].
  static Future<KuebikoClient> login(KuebikoConfig config, String username, String password, {String? twoFactorCode}) async
  {
    KuebikoHttpClient tmpClient = KuebikoHttpClient(config);
    if (await Settings.status(tmpClient) != 'Running') {
      throw ServerMaintenanceModeException();
    }

    Uri loginUri = config.generateApiUri('/api-key');
    String encodedCredentials = base64.encode(utf8.encode(username + ':' + password));
    Response res = await tmpClient.get(
        loginUri,
        headers: {
          'Authorization': 'Basic ' + encodedCredentials,
          if (twoFactorCode != null && twoFactorCode.isNotEmpty) 'X-Two-Factor-Code': twoFactorCode,
        }
    ).whenComplete(tmpClient.close);
    return KuebikoClient(config.copyWith(apiKey: jsonBody(res)['token']));
  }

  /// Requests a password reset mail.
  static Future<void> forgetPassword(KuebikoConfig config, String email) async {
    KuebikoHttpClient tmpClient = KuebikoHttpClient(config);
    try {
      await KuebikoUser.forgetPassword(email, tmpClient);
    } finally {
      tmpClient.close();
    }
  }

  // Returns the Kuebiko Config
  KuebikoConfig getConfig() => this._config;
  bool getInitialized() => this._initialized;

  Future<void> _checkInitialized() => _initialization;

  Future<List<Book>> getBooks(BookSorting sorting, SortingDirection sortingDirection) async {
    await _checkInitialized();
    return KuebikoBook.getBooks(sorting, sortingDirection, _cacheController, _client);
  }

  Future<List<Library>> getLibraries() async {
    await _checkInitialized();
    return _cacheController.libraryCache.getAll();
  }

  Future<Library> createLibrary(String name, String path, {bool fetchDetails = false, bool adultContent = false}) =>
      KuebikoLibrary.create(name, path, _cacheController, _client,
          fetchDetails: fetchDetails, adultContent: adultContent);

  Future<void> createFolder(String path) => KuebikoLibrary.createFolder(path, _client);
  Future<List<String>> getFolderContent([String? path]) => KuebikoLibrary.getFolderContent(path, _client);

  Future<Task> scanAll() => KuebikoLibrary.scanAll(_client);

  Future<Task> renewMetadataAll() => KuebikoLibrary.renewMetadataAll(_client);

  Future<Series> createSeries({
    required String name,
    String? author,
    String? description,
    int? numberOfVolumes,
    String? publisher,
    String? language,
    String? genre,
    int? ageRating,
    String? type,
    List<String> locked = const [],
    List<String>? genres,
    String? ageRatingText,
    BookType? bookType
  }) => KuebikoSeries.create(
    name: name,
    author: author,
    description: description,
    numberOfVolumes: numberOfVolumes,
    publisher: publisher,
    language: language,
    genre: genre,
    ageRating: ageRating,
    type: type,
    locked: locked,
    genres: genres,
    ageRatingText: ageRatingText,
    bookType: bookType,
    cacheController: _cacheController,
    httpClient: _client,
  );

  Future<List<Series>> getAllSeries() async {
    await _checkInitialized();
    return this._cacheController.seriesCache.getAll();
  }

  Future<String> status() => Settings.status(_client);

  Future<ServerStatus> serverStatus() => Settings.serverStatus(_client);

  Future<Uri> docs() => Settings.docs(_client);

  Future<DocumentationLinks> documentationLinks() => Settings.documentationLinks(_client);

  Settings getSettings() => _settings;

  Future<User> currentUser() => KuebikoUser.currentUser(_client, _cacheController);

  /// Following series (#31); only Kuebiko servers offer it.
  /// Two-factor login of the own account (#20).
  TwoFactor get twoFactor => TwoFactor(_client);

  /// Passkeys and security keys of the own account (#21).
  Passkeys get passkeys => Passkeys(_client);

  /// Releases in shops (#32); only Kuebiko servers offer them.
  Releases get releases => Releases(_client);

  Follows get follows => Follows(_client);

  /// Notifications (#19); only Kuebiko servers offer them.
  Notifications get notifications => Notifications(_client);

  /// Accounts of other services the user links (#17); only Kuebiko servers offer them.
  AccountLinks get accountLinks => AccountLinks(_client);

  Future<List<User>> getUsers() => KuebikoUser.getAll(_client, _cacheController);

  Future<User> createUser(
      String email,
      String name,
      String password,
      List<String> role,
      [String? anilistName,
      String? anilistToken,
      List<int>? libraries,
      List<int>? uploadLibraries]
      ) => KuebikoUser.create(
      email,
      name,
      password,
      role,
      anilistName,
      anilistToken,
      _client,
      _cacheController,
      libraries,
      uploadLibraries
  );

  /// The devices the current user is logged in with; `User.tokenDelete` logs one out.
  Future<List<Device>> devices() async {
    Response res = await _client.get(_config.generateApiUri('/devices'));
    return ((jsonBody(res)['devices'] as List?) ?? []).map((device) => Device.fromJson(device)).toList();
  }

  bool isCurrentDevice(Device device) => device.client == _config.userAgent;

  @override
  Future<void> delete() async {
    List<Device> devices = await this.devices();
    // the server stores the User-Agent of the device that created the key
    Device device = devices.lastWhere(
        isCurrentDevice,
        orElse: () => devices.firstWhere((device) => device.client == _config.deviceName)
    );
    await _client.delete(
        _config.generateApiUri(
            '/token/delete',
            queryParameters: {
              'token': device.id
            }
        )
    );
  }
}
