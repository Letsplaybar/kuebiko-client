import 'package:dio/dio.dart';

import '../../json.dart';
import '../../kuebiko_http_client.dart';
import 'anilist_link.dart';
import 'mangabaka_link.dart';
import 'anisearch_link.dart';

/// Accounts of other services the user links to Kuebiko (#17); only Kuebiko servers offer them.
class AccountLinks {
  AccountLinks(this._httpClient);

  final KuebikoHttpClient _httpClient;

  Uri _uri(String path) => _httpClient.config.generateApiUri(path);

  AnilistLink _anilist(Response res) => AnilistLink.fromJson((jsonBody(res)['anilist'] as Map?) ?? const {});

  /// The AniList account of the user and whether the server can link one at all.
  Future<AnilistLink> anilist() async => _anilist(await _httpClient.get(_uri('/user/anilist')));

  /// Starts linking AniList: the address at AniList where the user allows Kuebiko. Open it in a browser; AniList sends
  /// the browser back to the server, which stores the token. Ask [anilist] afterwards.
  Future<Uri> connectAnilist() async {
    Response res = await _httpClient.post(_uri('/user/anilist/connect'));
    return Uri.parse(jsonBody(res)['url'].toString());
  }

  /// Switches sending reading progress to AniList on or off (#18); the user must have linked.
  Future<AnilistLink> setAnilistSync(bool on) async =>
      _anilist(await _httpClient.put(_uri('/user/anilist'), data: {'sync': on}));
  AnisearchLink _anisearch(Response res) => AnisearchLink.fromJson((jsonBody(res)['anisearch'] as Map?) ?? const {});

  /// The aniSearch account of the user (#35) and whether the server can link one at all. The server renews an access
  /// token that ran out; `expired` means the user has to link again.
  Future<AnisearchLink> anisearch() async => _anisearch(await _httpClient.get(_uri('/user/anisearch')));

  /// Starts linking aniSearch: the address at aniSearch where the user allows Kuebiko, to open in a browser. The server
  /// answers 429 after three starts in five minutes, which is what aniSearch allows. Ask [anisearch] afterwards.
  Future<Uri> connectAnisearch() async {
    Response res = await _httpClient.post(_uri('/user/anisearch/connect'));
    return Uri.parse(jsonBody(res)['url'].toString());
  }

  /// Switches sending reading progress to aniSearch and taking over what aniSearch has on or off (#36); a switch that
  /// is left out stays as it is. The user must have linked.
  Future<AnisearchLink> setAnisearchSync({bool? to, bool? from}) async => _anisearch(
        await _httpClient.put(_uri('/user/anisearch'), data: {if (to != null) 'sync_to': to, if (from != null) 'sync_from': from}),
      );

  /// Revokes the aniSearch tokens, as far as aniSearch can be reached, and forgets them.
  Future<AnisearchLink> disconnectAnisearch() async => _anisearch(await _httpClient.delete(_uri('/user/anisearch')));

  MangabakaLink _mangabaka(Response res) => MangabakaLink.fromJson((jsonBody(res)['mangabaka'] as Map?) ?? const {});

  /// The MangaBaka account of the user (#51, #76) and whether the server can link one at all. The server renews an
  /// access token that ran out; `expired` means the user has to link again.
  Future<MangabakaLink> mangabaka() async => _mangabaka(await _httpClient.get(_uri('/user/mangabaka')));

  /// Starts linking MangaBaka (#76): the address at MangaBaka where the user allows Kuebiko, to open in a browser.
  /// MangaBaka sends the browser back to the server, which stores the tokens. Ask [mangabaka] afterwards.
  Future<Uri> connectMangabaka() async {
    Response res = await _httpClient.post(_uri('/user/mangabaka/connect'));
    return Uri.parse(jsonBody(res)['url'].toString());
  }

  /// Switches sending reading progress to MangaBaka and taking over what MangaBaka has on or off (#52); a switch that is
  /// left out stays as it is. The user must have linked.
  Future<MangabakaLink> setMangabakaSync({bool? to, bool? from}) async => _mangabaka(
        await _httpClient.put(_uri('/user/mangabaka/sync'), data: {if (to != null) 'sync_to': to, if (from != null) 'sync_from': from}),
      );

  /// Revokes the MangaBaka tokens, as far as MangaBaka can be reached, and forgets them.
  Future<MangabakaLink> disconnectMangabaka() async => _mangabaka(await _httpClient.delete(_uri('/user/mangabaka')));

  /// Forgets the AniList token on the server.
  Future<AnilistLink> disconnectAnilist() async => _anilist(await _httpClient.delete(_uri('/user/anilist')));
}
