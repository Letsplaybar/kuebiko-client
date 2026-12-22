import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_router/shelf_router.dart';

/// Mock of the Kuebiko API (documentation/openapi.yaml of the server).

const String apiKey = '3fa85f64-5717-4562-b3fc-2c963f66afa6';
const String setupToken = 'setup-token';
const String jobId = '9b2b8f0e-5d0c-4a59-9a43-3d1b2c7e7f10';
const String convertId = '1c6f7a52-2d8e-4f0b-8f43-6a1d2e3b4c5d';
const String apiVersion = '0.2.5';

/// Every request the mock received, for assertions.
final List<Request> requests = [];
final List<dynamic> bodies = [];

Future<HttpServer> setupServer(Router app) async {
  final handler = Pipeline().addMiddleware(_validate()).addHandler(app.call);
  return await io.serve(handler, InternetAddress.loopbackIPv4, 4040);
}

Response json(Map<String, dynamic> data, [int status = 200]) => Response(
    status,
    body: jsonEncode({...data, 'code': status, 'version': '0.2.5'}),
    headers: {'Content-Type': 'application/json'}
);

Response error(int status, String message) => json({'message': message}, status);

Middleware _validate() => (Handler inner) => (Request request) async {
  requests.add(request);
  if (request.url.queryParameters['version'] != apiVersion) {
    return error(426, 'Wrong API Version in use, Need Upgrade!');
  }
  String path = '/' + request.url.path;
  if (path == '/v1/status' || path == '/v1/docs' || path == '/v1/password-forget' || path.startsWith('/v1/login/passkey')) {
    return inner(request);
  }
  if (path == '/v1/api-key') {
    final login = request.headers['authorization'];
    if (login != 'Basic ' + base64.encode(utf8.encode('test@example.com:test')) &&
        login != 'Basic ' + base64.encode(utf8.encode('two-factor@example.test:test'))) {
      return error(403, 'False Email or Password is in use');
    }
    return inner(request);
  }
  String? key = request.headers['x-api-key'];
  if (key == null) {
    return error(401, 'Unauthorized Access, please add Header X-API-Key');
  }
  if (path == '/v1/setup' ? key != setupToken : key != apiKey) {
    return error(403, 'Forbidden Key is in use');
  }
  return inner(request);
};

Future<Map<String, dynamic>> body(Request request) async {
  String raw = await request.readAsString();
  dynamic decoded = raw.isEmpty ? {} : jsonDecode(raw);
  bodies.add(decoded);
  return (decoded as Map).cast<String, dynamic>();
}

bool isInt(String? value) => value != null && int.tryParse(value) != null;

Map<String, dynamic> task([String status = 'waiting']) => {
  'id': jobId,
  'type': 'import',
  'status': status,
  'phase': null,
  'progress': 0,
  'library': 1,
  'book': null,
  'filename': 'pg84.epub',
  'format': null,
  'error': null,
  'result': null,
  'attempts': 0,
  'created_at': '2026-01-01T10:00:00+00:00',
  'updated_at': '2026-01-01T10:00:00+00:00'
};

const Map<String, dynamic> series = {
  'id': 1,
  'name': 'Frankenstein',
  'author': 'Mary Shelley',
  'description': null,
  'number_of_volumes': 2,
  'publisher': null,
  'language': 'en',
  'genre': ['Horror'],
  'age_rating': '12',
  'type': 'Light Novel',
  'locked': ['name', 'number_of_volume'],
  'cover': true,
  'follow': {'new_volumes': true, 'releases': false},
};

const List<Map<String, dynamic>> bookList = [
  {'id': 1, 'name': 'Frankenstein', 'path': 'lib/Frankenstein 01.epub', 'library': 1, 'series': 1}
];

Router registerRoutes() {
  Router app = Router();

  app.get('/v1/status', (Request r) => json({
    'state': 'Running',
    'setup': true,
    'connections': {'mysql': 'environment', 'redis': null},
    'docs': {'de': 'http://localhost/docs/de/', 'en': 'http://localhost/docs/en/', 'api': 'http://localhost/docs/api'}
  }));
  // the second factor (#20) for the address two-factor@example.test, code 123456
  app.get('/v1/api-key', (Request r) {
    final auth = r.headers['authorization'] ?? '';
    final user = utf8.decode(base64.decode(auth.replaceFirst('Basic ', ''))).split(':').first;
    if (user == 'two-factor@example.test') {
      final code = r.headers['x-two-factor-code'];
      if (code == null) return json({'code': 401, 'message': 'two-factor code required', 'two_factor': 'required'}, 401);
      if (code != '123456') return json({'code': 403, 'message': 'two-factor code wrong', 'two_factor': 'wrong'}, 403);
    }
    return json({'token': apiKey});
  });
  var totp = false;
  app.get('/v1/2fa', (Request r) => json({'two_factor': {'totp': totp, 'recovery_codes_left': totp ? 10 : 0}}));
  app.post('/v1/2fa/totp', (Request r) async => (await body(r))['password'] == 'password'
      ? json({'totp': {'secret': 'GEZDGNBV', 'uri': 'otpauth://totp/Kuebiko:a?secret=GEZDGNBV'}})
      : error(403, 'password: wrong password'));
  app.post('/v1/2fa/totp/confirm', (Request r) async {
    if ((await body(r))['code'] != '123456') return error(422, 'code: wrong code');
    totp = true;
    return json({'recovery_codes': ['aaaa-bbbb', 'cccc-dddd']});
  });
  app.post('/v1/2fa/recovery-codes', (Request r) => json({'recovery_codes': ['eeee-ffff']}));
  app.delete('/v1/2fa/totp', (Request r) async {
    await body(r);
    totp = false;
    return json({'two_factor': {'totp': false, 'recovery_codes_left': 0}});
  });
  app.delete('/v1/user/<id>/2fa', (Request r, String id) => json({'user': int.parse(id)}));

  // passkeys (#21)
  app.post('/v1/2fa/passkeys/options', (Request r) async => (await body(r))['password'] == 'password'
      ? json({'challenge_id': 'c1', 'public_key': {'challenge': 'abc', 'rp': {'id': 'localhost', 'name': 'Kuebiko'}}})
      : error(403, 'password: wrong password'));
  app.post('/v1/2fa/passkeys', (Request r) async {
    final b = await body(r);
    return json({'passkey': {'name': b['name']}, 'recovery_codes': ['aaaa-bbbb']});
  });
  app.get('/v1/2fa/passkeys', (Request r) => json({'passkeys': [
    {'id': 3, 'name': 'YubiKey', 'aaguid': null, 'created_at': '2026-12-21 05:00:00', 'last_used_at': null},
  ]}));
  app.delete('/v1/2fa/passkeys/<id>', (Request r, String id) => json({'passkeys': 0}));
  app.post('/v1/login/passkey/options', (Request r) async {
    await body(r);
    return json({'challenge_id': 'c2', 'public_key': {'challenge': 'xyz', 'rpId': 'localhost', 'allowCredentials': []}});
  });
  app.post('/v1/login/passkey', (Request r) async {
    final b = await body(r);
    return b['challenge_id'] == 'c2' ? json({'token': apiKey}) : error(403, 'credential: unknown key');
  });
  app.get('/v1/password-forget', (Request r) =>
      r.url.queryParameters['email'] == null ? error(422, 'email: required') : json({}));

  app.post('/v1/setup', (Request r) async {
    Map b = await body(r);
    if (b['url'] == null || b['admin'] is! Map || b['admin']['password'] == null) {
      return error(422, 'admin: required');
    }
    return json({'user': 1, 'settings': {}});
  });

  // user
  app.get('/v1/user', (Request r) => json({
    'user': {'id': 1, 'email': 'test@example.com', 'name': 'test', 'role': ['Admin'], 'anilist': {'name': 'ani'}}
  }));
  app.get('/v1/users', (Request r) => json({
    'users': [{'id': 1, 'name': 'test', 'email': 'test@example.com', 'role': ['Admin'], 'libraries': [1, 3], 'upload_libraries': [3]}]
  }));
  app.post('/v1/user/create', (Request r) async {
    Map b = await body(r);
    if (b['role'] is! List) {
      return error(422, 'role: must be an array');
    }
    return json({'user': 2});
  });
  app.put('/v1/user/edit', (Request r) async {
    Map b = await body(r);
    if (b['password'] != 'test') {
      return error(403, 'password: wrong password');
    }
    if (b.containsKey('role')) {
      return error(422, 'role: prohibited');
    }
    return json({'user': 1});
  });
  app.put('/v1/user/<user>/edit', (Request r, String user) async {
    await body(r);
    return json({'user': int.parse(user)});
  });
  app.delete('/v1/user/delete', (Request r) =>
      r.url.queryParameters['password'] != 'test' ? error(403, 'password: wrong password') : json({'user': 1}));
  app.delete('/v1/user/<user>/delete', (Request r, String user) => json({'user': int.parse(user)}));
  app.get('/v1/devices', (Request r) => json({
    'devices': [{'id': 7, 'client': requests.last.headers['user-agent'], 'created': '2026-01-01T10:00:00+00:00'}]
  }));
  app.delete('/v1/token/delete', (Request r) => isInt(r.url.queryParameters['token'])
      ? json({'token': int.parse(r.url.queryParameters['token']!)})
      : error(422, 'token: required'));

  // books
  app.get('/v1/books', (Request r) => json({'books': bookList}));
  app.get('/v1/library/<library>/books', (Request r, String library) => json({'books': bookList}));
  app.get('/v1/series/<id>', (Request r, String id) => json({'series': {
    ...series,
    'library': {'id': 1, 'name': 'Bücher'}, 'volumes': 1, 'anilist_locked': false,
    'anilist': {'id': 21, 'url': 'https://anilist.co/manga/21', 'status': 'FINISHED', 'average_score': 77},
    'mangabaka': {'id': 377, 'url': 'https://mangabaka.org/manga/377', 'status': 'completed', 'rating': 80}, 'mangabaka_locked': true, 'source_order': ['anisearch', 'anilist'],
    'anisearch': {'id': 724, 'url': 'https://www.anisearch.com/manga/724', 'status': 'Abgeschlossen', 'score': 81, 'rank': 300,
      'synopsis': {'text': 'Ein Wissenschaftler …', 'source': 'anisearch', 'language': 'de'}}, 'anisearch_locked': false,
    'staff': [{'id': 7, 'anilist_id': 1, 'name': 'Mary Shelley', 'native_name': null, 'role': 'Story', 'image': '/v1/anilist/people/7/image', 'url': 'https://anilist.co/staff/1'}],
    'characters': [{'id': 3, 'anilist_id': 10, 'name': 'Victor', 'native_name': null, 'role': 'MAIN', 'image': null, 'url': 'u'}],
  }}));
  app.get('/v1/series/<id>/reviews', (Request r, String id) => json({
    'reviews': [{'anilist_id': 900, 'summary': 'Ruhig und klug', 'score': 95, 'rating': 40, 'rating_amount': 42, 'author': 'Holo',
      'written_at': '2023-11-14T22:13:20Z', 'url': 'https://anilist.co/review/900', 'source': 'anilist'}],
    'page': int.parse(r.url.queryParameters['page'] ?? '1'), 'per_page': int.parse(r.url.queryParameters['per_page'] ?? '10'), 'total': 3,
  }));
  app.get('/v1/series/<id>/recommendations', (Request r, String id) => json({
    'series': [{'id': 4, 'name': 'Dracula', 'library': {'id': 1, 'name': 'Bücher'}, 'cover': true, 'reason': 'genres'}],
    'elsewhere': [
      {'anilist_id': 40, 'mangabaka_id': null, 'title': 'Carmilla', 'format': 'NOVEL', 'rating': 3, 'image': null, 'url': 'https://anilist.co/manga/40', 'source': 'anilist'},
      {'anilist_id': null, 'mangabaka_id': 55, 'title': 'Varney', 'format': 'novel', 'rating': null, 'image': '/v1/mangabaka/recommendations/2/image', 'url': 'https://mangabaka.org/manga/55', 'source': 'mangabaka'},
    ],
  }));
  app.get('/v1/anilist/people/<person>/image', (Request r, String person) => Response.ok([1, 2, 3], headers: {'content-type': 'image/webp'}));
  app.get('/v1/series/<series>/cover', (Request r, String series) => Response.ok(
      File('test/assets/pg84.cover.medium.jpg').readAsBytesSync(),
      headers: {'content-type': 'image/jpeg'}));
  app.get('/v1/series/<series>/books', (Request r, String series) => json({'books': bookList}));
  app.get('/v1/unread', (Request r) => json({'books': [{'id': 1, 'library': 1, 'name': 'Frankenstein'}]}));
  app.get('/v1/reading', (Request r) => json({'books': []}));
  app.get('/v1/finished', (Request r) => json({'books': []}));
  app.post('/v1/upload', (Request r) async {
    String raw = latin1.decode(await r.read().expand((e) => e).toList());
    if (!raw.contains('name="library"') || !raw.contains('name="book"')) {
      return error(422, 'book: required');
    }
    bodies.add(raw);
    return json({'jobId': jobId, 'bookname': 'pg84.epub'}, 202);
  });
  app.get('/v1/download', (Request r) {
    if (r.url.queryParameters['format'] == 'pdf') {
      return error(409, 'format: the book is not available as pdf, request PUT /v1/convert first');
    }
    return Response.ok(
        File('test/assets/pg84.epub').readAsBytesSync(),
        headers: {'Content-Type': 'application/epub+zip', 'Content-Disposition': 'attachment; filename="Frankenstein.epub"'}
    );
  });
  app.put('/v1/convert', (Request r) => json({
    'convertId': convertId,
    'status': 'waiting',
    'phase': null,
    'progress': 0,
    'format': r.url.queryParameters['format'],
    'error': null,
    'expires_at': null,
    'download_url': null
  }, 202));
  app.get('/v1/convert/status', (Request r) => json({
    'convertId': r.url.queryParameters['convertId'],
    'status': 'completed',
    'progress': 100,
    'format': 'pdf',
    'expires_at': '2026-01-08T10:00:00+00:00',
    'download_url': 'http://127.0.0.1:4040/v1/download?library=1&book=1&format=pdf&version=0.2.5'
  }));
  app.get('/v1/metadata', (Request r) => json({
    'book': {
      'name': 'Frankenstein',
      'author': 'Mary Shelley',
      'description': null,
      'series': {'id': 1, 'name': 'Frankenstein'},
      'number_of_volume': 1.5,
      'publisher': null,
      'language': 'en',
      'genre': ['Horror'],
      'tag': [],
      'age_rating': null,
      'release_date': '1818-01-01',
      'type': 'Light Novel',
      'locked': ['name']
    }
  }));
  app.put('/v1/update', (Request r) async {
    Map b = await body(r);
    if (b['library'] == null || b['book'] == null) {
      return error(422, 'book: required');
    }
    return json({'book': b['book'], 'path': 'lib/' + (b['name'] ?? 'Frankenstein') + '.epub'});
  });
  app.delete('/v1/delete', (Request r) => json({}));
  app.put('/v1/book/metadata', (Request r) => json({'jobId': jobId, 'status': 'waiting'}, 202));
  app.get('/v1/cover', (Request r) => Response.ok(
      File('test/assets/pg84.cover.medium.jpg').readAsBytesSync(),
      headers: {'Content-Type': 'image/jpeg'}
  ));
  app.get('/v1/<library>/<book>/progress', (Request r, String library, String book) =>
      json({'reading_page': 12, 'max_page': 150}));
  app.put('/v1/<library>/<book>/progress', (Request r, String library, String book) =>
      isInt(r.url.queryParameters['reading_page']) ? json({}) : error(422, 'reading_page: must be an integer'));

  // following (#31)
  var followOnRead = true;
  app.put('/v1/series/<id>/follow', (Request r, String id) async {
    Map b = await body(r);
    return json({'follow': {'new_volumes': b['new_volumes'] ?? true, 'releases': b['releases'] ?? true}});
  });
  app.delete('/v1/series/<id>/follow', (Request r, String id) => json({'follow': null}));
  app.get('/v1/follows', (Request r) => json({'follows': [
    {'series': {'id': 1, 'name': 'Frankenstein', 'library': {'id': 1, 'name': 'Books'}, 'cover': true},
     'follow': {'new_volumes': true, 'releases': false}},
  ]}));
  var emailNotifications = false, announcements = false;
  Map<String, dynamic> preferences() => {'preferences': {'follow_on_read': followOnRead,
      'email_notifications': emailNotifications, 'mail_available': true, 'announcements': announcements}};
  app.get('/v1/user/preferences', (Request r) => json(preferences()));
  app.put('/v1/user/preferences', (Request r) async {
    final b = await body(r);
    followOnRead = b['follow_on_read'] ?? followOnRead;
    emailNotifications = b['email_notifications'] ?? emailNotifications;
    announcements = b['announcements'] ?? announcements;
    return json(preferences());
  });

  // releases in shops (#32)
  final releases = [
    {'id': 5, 'series': {'id': 1, 'name': 'Frankenstein', 'library_id': 1}, 'number': 8, 'title': null,
     'release_date': '2999-04-00', 'url': null, 'isbn': null, 'publisher': null, 'available': false, 'on_server': false},
    {'id': 4, 'series': {'id': 1, 'name': 'Frankenstein', 'library_id': 1}, 'number': 7, 'title': 'Das Ende',
     'release_date': '2026-11-02', 'url': 'https://books.example/7', 'isbn': '9783770000000', 'publisher': 'Egmont',
     'available': true, 'on_server': true, 'book_id': 1, 'cover_url': null, 'cover_release': 4, 'price': {'amount': 799, 'currency': 'USD'},
     'bookwalker_data': false, 'links': {'kobo': 'https://www.kobo.com/de/de/search?query=9783770000000', 'bookwalker': null, 'jnc': null}},
  ];
  app.get('/v1/releases', (Request r) => json({'releases': releases}));
  app.get('/v1/series/<id>/missing', (Request r, String id) => json({'missing': [
    {'number': 3, 'title': null, 'release_date': null, 'isbn': null, 'publisher': null, 'cover_url': null,
     'available': true, 'source': 'series', 'links': {'kobo': 'https://www.kobo.com/de/de/search?query=Frankenstein+3'}},
    {'number': 8, 'title': 'Das Ende', 'release_date': '2999-04-00', 'isbn': '9783770000000', 'publisher': 'Egmont',
     'cover_url': 'https://books.example/8.jpg', 'available': false, 'source': 'anisearch',
     'links': {'kobo': 'https://www.kobo.com/de/de/search?query=Frankenstein+8', 'bookwalker': 'https://bookwalker.com/by/isbn/9783770000000', 'jnc': 'https://j-novel.club/series/frankenstein#volume-8'},
     'price': {'amount': 799, 'currency': 'USD'}, 'bookwalker_data': true, 'cover_release': 5},
  ]}));
  app.get('/v1/releases/<id>/cover', (Request r, String id) =>
      id == '5' ? Response.ok([1, 2, 3], headers: {'content-type': 'image/webp'}) : Response.notFound('{}'));
  app.get('/v1/series/<id>/releases', (Request r, String id) => json({'releases': id == '1' ? releases : []}));

  // notifications (#19)
  final notifications = [
    {'id': 2, 'kind': 'new_volumes', 'series': {'id': 1, 'name': 'Frankenstein'}, 'library_id': 1, 'ebook_id': 7,
     'title': 'Frankenstein 7', 'count': 3, 'read': false, 'created_at': '2026-12-21 10:00:00'},
    {'id': 1, 'kind': 'new_volumes', 'series': {'id': 1, 'name': 'Frankenstein'}, 'library_id': 1, 'ebook_id': 4,
     'title': 'Frankenstein 4', 'count': 1, 'read': true, 'created_at': '2026-12-20 09:00:00'},
  ];
  int unread() => notifications.where((n) => n['read'] == false).length;
  app.get('/v1/notifications', (Request r) => json({'notifications': notifications, 'unread': unread()}));
  app.get('/v1/notifications/unread', (Request r) => json({'unread': unread()}));
  app.put('/v1/notifications/read', (Request r) {
    for (final n in notifications) {
      n['read'] = true;
    }
    return json({'unread': 0});
  });
  app.put('/v1/notifications/<id>/read', (Request r, String id) {
    for (final n in notifications.where((n) => '${n['id']}' == id)) {
      n['read'] = true;
    }
    return json({'unread': unread()});
  });
  app.delete('/v1/notifications/<id>', (Request r, String id) {
    notifications.removeWhere((n) => '${n['id']}' == id);
    return json({'unread': unread()});
  });
  app.delete('/v1/notifications', (Request r) {
    notifications.clear();
    return json({'unread': 0});
  });

  // linked accounts (#17)
  String? anilistName;
  bool anilistSync = true;
  Map<String, dynamic> anilistState() =>
      {'anilist': {'configured': true, 'connected': anilistName != null, 'name': anilistName, 'expired': false,
       'sync': anilistSync, 'pending': 2, 'failed': 0}};
  app.get('/v1/user/anilist', (Request r) => json(anilistState()));
  app.post('/v1/user/anilist/connect', (Request r) {
    anilistName = 'holo-al';
    return json({'url': 'https://anilist.co/api/v2/oauth/authorize?client_id=1&state=x'});
  });
  app.put('/v1/user/anilist', (Request r) async {
    anilistSync = (await body(r))['sync'] ?? anilistSync;
    return json(anilistState());
  });
  app.delete('/v1/user/anilist', (Request r) {
    anilistName = null;
    return json(anilistState());
  });

  String? anisearchName;
  bool anisearchTo = true;
  bool anisearchFrom = true;
  Map<String, dynamic> anisearchState() =>
      {'anisearch': {'configured': true, 'connected': anisearchName != null, 'name': anisearchName, 'expired': false,
       'sync_to': anisearchTo, 'sync_from': anisearchFrom, 'last_sync_at': '2026-12-21 10:00:00',
       'last_sync_result': '2 volumes of 1 series marked as read', 'pending': 1, 'failed': 0}};
  app.get('/v1/user/anisearch', (Request r) => json(anisearchState()));
  app.post('/v1/user/anisearch/connect', (Request r) {
    anisearchName = 'holo-as';
    return json({'url': 'https://www.anisearch.com/oauth/authorize?client_id=1&state=x'});
  });
  app.put('/v1/user/anisearch', (Request r) async {
    final b = await body(r);
    anisearchTo = b['sync_to'] ?? anisearchTo;
    anisearchFrom = b['sync_from'] ?? anisearchFrom;
    return json(anisearchState());
  });
  app.delete('/v1/user/anisearch', (Request r) {
    anisearchName = null;
    return json(anisearchState());
  });

  String? mangabakaName;
  bool mangabakaTo = true;
  bool mangabakaFrom = true;
  Map<String, dynamic> mangabakaState() =>
      {'mangabaka': {'configured': true, 'connected': mangabakaName != null, 'name': mangabakaName,
       'personal_token': false, 'expired': false, 'expires_soon': false,
       'sync_to': mangabakaTo, 'sync_from': mangabakaFrom, 'last_sync_at': '2026-12-21 10:00:00',
       'last_sync_result': '2 volumes of 1 series marked as read', 'pending': 1, 'failed': 0}};
  app.get('/v1/user/mangabaka', (Request r) => json(mangabakaState()));
  app.post('/v1/user/mangabaka/connect', (Request r) {
    mangabakaName = 'holo-mb';
    return json({'url': 'https://mangabaka.org/auth/oauth2/authorize?client_id=1&state=x'});
  });
  app.put('/v1/user/mangabaka/sync', (Request r) async {
    final b = await body(r);
    mangabakaTo = b['sync_to'] ?? mangabakaTo;
    mangabakaFrom = b['sync_from'] ?? mangabakaFrom;
    return json(mangabakaState());
  });
  app.delete('/v1/user/mangabaka', (Request r) {
    mangabakaName = null;
    return json(mangabakaState());
  });

  // series
  app.put('/v1/series/metadata', (Request r) async => json({'series': (await body(r))['series'], 'queued': true}));
  app.get('/v1/series', (Request r) => json({'series': [series]}));
  app.get('/v1/<library>/series', (Request r, String library) => json({'series': [series]}));
  app.post('/v1/series/create', (Request r) async {
    Map b = await body(r);
    if (b['locked'] is! List || b.values.contains(null)) {
      return error(422, 'locked: must be present');
    }
    return json({'series': 2});
  });
  app.put('/v1/series/update', (Request r) async {
    Map b = await body(r);
    // null only removes an id at a source (#26); other fields are left out instead
    final nulls = b.entries.where((e) => e.value == null).map((e) => e.key as String);
    if (b['series'] is! int || b['locked'] is! List || nulls.any((key) => !key.endsWith('_id'))) {
      return error(422, 'series: required');
    }
    return json({'series': b['series']});
  });
  app.delete('/v1/series/delete', (Request r) => json({}));

  // library
  app.get('/v1/library', (Request r) => json({'library': [{'id': 1, 'name': 'Books', 'path': 'lib', 'upload': false, 'fetch_details': true, 'adult_content': false}]}));
  app.get('/v1/suggestions', (Request r) => json({'suggestions': [
    {'type': 'series', 'id': 10, 'name': 'Frieren', 'library': {'id': 1, 'name': 'Books'}, 'cover': true, 'reason': 'genres'},
    {'type': 'book', 'id': 5, 'name': 'Kurz', 'library': {'id': 1, 'name': 'Books'}, 'reason': 'genres'},
  ]}));
  app.get('/v1/library/1/genres', (Request r) => json({
    'genres': [{'name': 'Fantasy', 'key': 'fantasy', 'series': [10], 'books': [3]}],
    'tags': [{'name': 'Elves', 'key': 'elves', 'series': [], 'books': [3]}],
    'unassigned': {'series': [11], 'books': [5]},
  }));
  app.get('/v1/library/1/authors/works', (Request r) => json({'works': [
    if (r.url.queryParameters['key'] == 'eiichiro oda')
      {'anilist_id': 97994, 'title': 'Wanted!', 'format': 'ONE_SHOT', 'role': 'Story & Art', 'image': '/v1/anilist/works/2/image', 'url': 'https://anilist.co/manga/97994'},
  ]}));
  app.get('/v1/anilist/works/<work>/image', (Request r, String work) => Response.ok([4, 5], headers: {'content-type': 'image/webp'}));
  app.get('/v1/library/1/authors', (Request r) => json({'authors': [
    {'name': 'Eiichiro Oda', 'key': 'eiichiro oda', 'series': [10], 'books': [3], 'book_count': 2, 'image': '/v1/anilist/people/7/image'},
    {'name': null, 'key': '', 'series': [], 'books': [5], 'book_count': 1},
  ]}));
  app.post('/v1/library/create', (Request r) async {
    await body(r);
    return json({'library': 2});
  });
  app.put('/v1/library/update', (Request r) async {
    Map b = await body(r);
    return json({'library': b['library']});
  });
  app.delete('/v1/library/delete', (Request r) => json({}));
  app.put('/v1/library/scan', (Request r) => json({'jobId': jobId, 'status': 'waiting'}, 202));
  app.put('/v1/library/metadata', (Request r) => json({'jobId': jobId, 'status': 'running'}));
  app.put('/v1/scan', (Request r) => json({'jobId': jobId, 'status': 'waiting'}, 202));
  app.put('/v1/renewMetadata', (Request r) => json({'jobId': jobId, 'status': 'waiting'}, 202));
  app.get('/v1/folder', (Request r) => json({'child': ['lib', 'manga']}));
  app.put('/v1/folder', (Request r) =>
      r.url.queryParameters['path'] == null ? error(422, 'path: required') : json({}));

  // processing
  app.get('/v1/tasks', (Request r) => json({'tasks': [task()]}));
  app.get('/v1/tasks/<task>', (Request r, String id) =>
      id == jobId ? json({'task': task('completed')..['book'] = 1}) : error(404, 'Not found'));
  app.post('/v1/tasks/<task>/retry', (Request r, String id) => error(409, 'task: is completed, only failed tasks can be retried'));
  app.get('/v1/review', (Request r) => json({
    'reviews': [{
      ...task('needs_review'),
      'result': {'reason': 'metadata', 'candidates': [{'name': 'Frankenstein'}]},
      'reason': 'metadata',
      'options': null,
      'hints': {'name': 'pg84'},
      'user': 1
    }]
  }));
  app.post('/v1/review/<task>', (Request r, String id) async {
    Map b = await body(r);
    return json({'task': task(b['action'] == 'reject' ? 'failed' : 'waiting')});
  });

  // settings
  Map<String, dynamic> settings = {
    'url': 'https://kuebiko.example.org',
    'scan_interval': 900,
    'smtp': {'host': 'mail.example.org', 'port': 587, 'username': 'kuebiko', 'password': '********', 'encryption': 'STARTTLS', 'from_address': null, 'from_name': null},
    'anilist_token': null,
    'google_books_key': '********',
    'anisearch_token': '********',
    'anisearch_token_invalid': true,
    'provider_order': ['anilist', 'google_books', 'openlibrary'],
    'series_sources': ['anisearch', 'anilist', 'mangabaka'],
    'match_threshold': 0.85,
    'metadata_review': true,
    'keep_original': true,
    'conversion_ttl': 604800
  };
  app.get('/v1/settings', (Request r) => json({'settings': settings}));
  app.post('/v1/settings', (Request r) async {
    Map b = await body(r);
    return json({'settings': {...settings, ...b}});
  });

  return app;
}
