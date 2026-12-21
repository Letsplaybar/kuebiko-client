import 'package:dio/dio.dart';

import '../../json.dart';
import '../../kuebiko_http_client.dart';
import 'two_factor_status.dart';
import 'totp_setup.dart';

/// Two-factor login of the own account (#20); only Kuebiko servers offer it.
class TwoFactor {
  TwoFactor(this._httpClient);

  final KuebikoHttpClient _httpClient;

  Uri _uri(String path) => _httpClient.config.generateApiUri(path);

  Future<TwoFactorStatus> status() async {
    Response res = await _httpClient.get(_uri('/2fa'));
    return TwoFactorStatus.fromJson((jsonBody(res)['two_factor'] as Map?) ?? const {});
  }

  /// A new secret; it counts once [confirm] gets a code of the app. Needs the password.
  Future<TotpSetup> setup(String password) async {
    Response res = await _httpClient.post(_uri('/2fa/totp'), data: {'password': password});
    final totp = (jsonBody(res)['totp'] as Map?) ?? const {};
    return TotpSetup(secret: totp['secret']?.toString() ?? '', uri: totp['uri']?.toString() ?? '');
  }

  /// Switches the second factor on with a code of the app; returns the recovery codes, shown only this once.
  Future<List<String>> confirm(String code) async {
    Response res = await _httpClient.post(_uri('/2fa/totp/confirm'), data: {'code': code});
    return [for (final code in (jsonBody(res)['recovery_codes'] as List? ?? const [])) code.toString()];
  }

  /// New recovery codes; the old ones stop working.
  Future<List<String>> regenerate(String password) async {
    Response res = await _httpClient.post(_uri('/2fa/recovery-codes'), data: {'password': password});
    return [for (final code in (jsonBody(res)['recovery_codes'] as List? ?? const [])) code.toString()];
  }

  Future<void> disable(String password) async {
    await _httpClient.delete(_uri('/2fa/totp'), data: {'password': password});
  }

  /// Admin: removes the second factor of a user who lost it.
  Future<void> reset(int userId) async {
    await _httpClient.delete(_uri('/user/$userId/2fa'));
  }
}
