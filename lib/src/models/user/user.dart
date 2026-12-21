import 'package:dio/dio.dart';

import '../../interfaces/book.dart';
import '../../interfaces/cache_controller.dart';
import '../../interfaces/user.dart';
import '../../json.dart';
import '../../kuebiko_http_client.dart';
import '../book/book.dart';

class KuebikoUser implements User {
  final int id;
  String _name;
  String _email;
  String? _newPassword;
  List<String> _role;
  String? _anilistName;
  String? _anilistToken;
  List<int>? _libraries;
  List<int>? _uploads;
  final Set<String> _changed = {};
  final KuebikoHttpClient _httpClient;
  final CacheController _cacheController;

  KuebikoUser(this.id, this._name, this._email, this._role, this._httpClient, this._cacheController,
      {String? anilistName, List<int>? libraries, List<int>? uploadLibraries})
      : _anilistName = anilistName,
        _libraries = libraries,
        _uploads = uploadLibraries;

  factory KuebikoUser.fromJson(Map json, KuebikoHttpClient httpClient, CacheController cacheController) => KuebikoUser(
      toInt(json['id'])!,
      json['name'].toString(),
      json['email'].toString(),
      stringList(json['role']) ?? [],
      httpClient,
      cacheController,
      anilistName: json['anilist'] is Map ? json['anilist']['name'] : null,
      libraries: json['libraries'] is List ? (json['libraries'] as List).map(toInt).whereType<int>().toList() : null,
      uploadLibraries: json['upload_libraries'] is List
          ? (json['upload_libraries'] as List).map(toInt).whereType<int>().toList()
          : null
  );

  static Future<List<User>> getAll(KuebikoHttpClient httpClient, CacheController cacheController) async {
    Uri uri = httpClient.config.generateApiUri('/users');
    Response res = await httpClient.get(uri);
    List usersRaw = jsonBody(res)['users'] ?? [];
    return usersRaw.map<User>((user) => KuebikoUser.fromJson(user, httpClient, cacheController)).toList();
  }

  static Future<User> currentUser(KuebikoHttpClient httpClient, CacheController cacheController) async {
    Uri uri = httpClient.config.generateApiUri('/user');
    Response res = await httpClient.get(uri);
    return KuebikoUser.fromJson(jsonBody(res)['user'], httpClient, cacheController);
  }

  static Future<User> create(
      String email,
      String name,
      String password,
      List<String> role,
      String? anilistName,
      String? anilistToken,
      KuebikoHttpClient httpClient,
      CacheController cacheController,
      [List<int>? libraries,
      List<int>? uploadLibraries]
      ) async {
    Uri uri = httpClient.config.generateApiUri('/user/create');
    Map<String, dynamic> anilist = withoutNulls({'name': anilistName, 'token': anilistToken});
    Response res = await httpClient.post(
        uri,
        data: withoutNulls({
          'email': email,
          'name': name,
          'password': password,
          'role': role,
          'anilist': anilist.isEmpty ? null : anilist,
          'libraries': libraries,
          'upload_libraries': uploadLibraries
        })
    );
    return KuebikoUser(toInt(jsonBody(res)['user'])!, name, email, role, httpClient, cacheController,
        anilistName: anilistName,
        libraries: {...?libraries, ...?uploadLibraries}.toList(),
        uploadLibraries: uploadLibraries ?? const []);
  }

  /// Requests a password reset mail.
  static Future<void> forgetPassword(String email, KuebikoHttpClient httpClient) async {
    Uri uri = httpClient.config.generateApiUri('/password-forget', queryParameters: {'email': email});
    await httpClient.get(uri);
  }

  Future<void> update(String password) async {
    Map<String, dynamic> data = _getChangedFields(withRoles: false);
    data['password'] = password;

    await _httpClient.put(
        _httpClient.config.generateApiUri('/user/edit'),
        data: data
    );
    _changed.removeWhere((field) => field != 'role' && field != 'libraries' && field != 'uploads');
    _newPassword = null;
    _anilistToken = null;
  }

  Map<String, dynamic> _getChangedFields({required bool withRoles}) {
    Map<String, dynamic> data = {};

    for (String changedElement in _changed) {
      switch (changedElement) {
        case 'name':
          data['name'] = _name;
        case 'email':
          data['email'] = _email;
        case 'role':
          if (withRoles) {
            data['role'] = _role;
          }
        case 'newPassword':
          data['newPassword'] = _newPassword;
        case 'anilist':
          data['anilist'] = withoutNulls({'name': _anilistName, 'token': _anilistToken});
        case 'libraries':
          if (withRoles) {
            data['libraries'] = _libraries ?? const [];
          }
        case 'uploads':
          if (withRoles) {
            data['upload_libraries'] = _uploads ?? const [];
          }
      }
    }

    return data;
  }

  Future<void> adminUpdate() async {
    Map<String, dynamic> data = _getChangedFields(withRoles: true);

    await _httpClient.put(
        _httpClient.config.generateApiUri('/user/$id/edit'),
        data: data
    );
    _changed.clear();
    _newPassword = null;
    _anilistToken = null;
  }

  Future<void> delete(String password) async {
    Uri uri = _httpClient.config.generateApiUri(
        '/user/delete',
        queryParameters: {
          'password': password
        }
    );
    await _httpClient.delete(uri);
  }

  Future<void> adminDelete() async {
    await _httpClient.delete(_httpClient.config.generateApiUri('/user/$id/delete'));
  }

  Future<void> tokenDelete(int tokenId) async {
    Uri uri = _httpClient.config.generateApiUri(
        '/token/delete',
        queryParameters: {
          'token': tokenId
        }
    );
    await _httpClient.delete(uri);
  }

  Future<List<Book>> _books(String endpoint) async {
    Response res = await _httpClient.get(_httpClient.config.generateApiUri(endpoint));
    return KuebikoBook.fromList(jsonBody(res)['books'], _cacheController, _httpClient);
  }

  Future<List<Book>> unreadBooks() => _books('/unread');

  Future<List<Book>> readingBooks() => _books('/reading');

  Future<List<Book>> finishedBooks() => _books('/finished');

  @override
  String get email => _email;
  @override
  String get name => _name;
  @override
  List<String> get roles => List.unmodifiable(_role);
  @override
  String? get anilistName => _anilistName;
  @override
  bool get isAdmin => _role.contains(User.roleAdmin);
  @override
  List<int>? get libraryIds => _libraries == null ? null : List.unmodifiable(_libraries!);

  @override
  set libraryIds(List<int>? libraries) {
    _libraries = libraries == null ? null : List.of(libraries);
    _changed.add('libraries');
  }

  @override
  List<int>? get uploadLibraryIds => _uploads == null ? null : List.unmodifiable(_uploads!);

  @override
  set uploadLibraryIds(List<int>? libraries) {
    _uploads = libraries == null ? null : List.of(libraries);
    _changed.add('uploads');
  }

  @override
  set email(String email) {
    _email = email;
    _changed.add('email');
  }

  @override
  set name(String name) {
    _name = name;
    _changed.add('name');
  }

  @override
  set roles(List<String> roles) {
    _role = List.of(roles);
    _changed.add('role');
  }

  @override
  set newPassword(String newPassword) {
    _newPassword = newPassword;
    _changed.add('newPassword');
  }

  @override
  void setAnilist({String? name, String? token}) {
    _anilistName = name ?? _anilistName;
    _anilistToken = token;
    _changed.add('anilist');
  }
}
