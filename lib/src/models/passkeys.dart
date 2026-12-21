import 'package:dio/dio.dart';

import '../json.dart';
import '../kuebiko_config.dart';
import '../kuebiko_http_client.dart';
import 'client.dart';

/// A passkey or security key of the account (#21).
class Passkey {
  const Passkey({required this.id, required this.name, this.createdAt, this.lastUsedAt});

  final int id;
  final String name;
  final DateTime? createdAt;
  final DateTime? lastUsedAt;

  static DateTime? _time(Object? value) =>
      value == null ? null : DateTime.tryParse('$value'.replaceFirst(' ', 'T') + (('$value').endsWith('Z') ? '' : 'Z'));

  factory Passkey.fromJson(Map json) => Passkey(
    id: toInt(json['id']) ?? 0,
    name: json['name']?.toString() ?? '',
    createdAt: _time(json['created_at']),
    lastUsedAt: _time(json['last_used_at']),
  );
}

/// What the browser needs for navigator.credentials, as WebAuthn JSON, and the challenge it belongs to.
class PasskeyOptions {
  const PasskeyOptions({required this.challengeId, required this.publicKey});

  final String challengeId;

  /// The options in the JSON form of WebAuthn (binary fields in base64url).
  final Map publicKey;

  factory PasskeyOptions.fromJson(Map json) =>
      PasskeyOptions(challengeId: json['challenge_id']?.toString() ?? '', publicKey: (json['public_key'] as Map?) ?? const {});
}

/// Passkeys and security keys of the account (#21); only Kuebiko servers offer them.
class Passkeys {
  Passkeys(this._httpClient);

  final KuebikoHttpClient _httpClient;

  Uri _uri(String path) => _httpClient.config.generateApiUri(path);

  Future<List<Passkey>> list() async {
    Response res = await _httpClient.get(_uri('/2fa/passkeys'));
    return [for (final entry in (jsonBody(res)['passkeys'] as List? ?? const [])) Passkey.fromJson(entry as Map)];
  }

  /// What the browser needs to create a key. Needs the password.
  Future<PasskeyOptions> registerOptions(String password) async {
    Response res = await _httpClient.post(_uri('/2fa/passkeys/options'), data: {'password': password});
    return PasskeyOptions.fromJson(jsonBody(res));
  }

  /// Stores the key the browser created ([credential] as PublicKeyCredential.toJSON() gives it); the first second
  /// factor of the account brings recovery codes, otherwise the list is empty.
  Future<List<String>> register(PasskeyOptions options, String name, Map credential) async {
    Response res = await _httpClient.post(
      _uri('/2fa/passkeys'),
      data: {'challenge_id': options.challengeId, 'name': name, 'credential': credential},
    );
    return [for (final code in (jsonBody(res)['recovery_codes'] as List? ?? const [])) code.toString()];
  }

  Future<void> delete(int id) async {
    await _httpClient.delete(_uri('/2fa/passkeys/$id'));
  }

  /// What the browser needs to sign in; with [email] only the keys of that account.
  static Future<PasskeyOptions> loginOptions(KuebikoConfig config, {String? email}) async {
    final client = KuebikoHttpClient(config);
    try {
      Response res = await client.post(config.generateApiUri('/login/passkey/options'), data: {'email': email});
      return PasskeyOptions.fromJson(jsonBody(res));
    } finally {
      client.close();
    }
  }

  /// Signs in with the key the browser used and returns a client with a new API key.
  static Future<KuebikoClient> login(KuebikoConfig config, PasskeyOptions options, Map credential) async {
    final client = KuebikoHttpClient(config);
    try {
      Response res = await client.post(
        config.generateApiUri('/login/passkey'),
        data: {'challenge_id': options.challengeId, 'credential': credential},
      );
      return KuebikoClient(config.copyWith(apiKey: jsonBody(res)['token']));
    } finally {
      client.close();
    }
  }
}
