import '../json.dart';

enum SmtpEncryption {
  tls('TLS'),
  ssl('SSL'),
  starttls('STARTTLS'),
  none('NONE');

  final String value;

  const SmtpEncryption(this.value);

  static SmtpEncryption fromValue(dynamic value) {
    for (SmtpEncryption encryption in SmtpEncryption.values) {
      if (encryption.value == value.toString().toUpperCase()) {
        return encryption;
      }
    }
    return SmtpEncryption.none;
  }
}

class SmtpConfig {
  /// Mask the server returns for stored secrets; sending it keeps the stored value.
  static const String mask = '********';

  /// The host name (e.g. `Uri.parse('mail.example.org')` or `Uri(host: 'mail.example.org')`).
  final Uri host;
  final int port;

  /// Empty if no login is used.
  final String username;

  /// Null (or [mask]) keeps the stored password when updating.
  final String? password;

  /// `TLS`, `SSL`, `STARTTLS` or `NONE` (see [SmtpEncryption]).
  final String encryption;
  final String? fromAddress;
  final String? fromName;

  SmtpConfig({
    required this.host,
    required this.port,
    this.username = '',
    this.password,
    this.encryption = 'TLS',
    this.fromAddress,
    this.fromName
  });

  /// The host name without scheme.
  String get hostName => host.host.isNotEmpty ? host.host : host.toString();

  SmtpEncryption get encryptionType => SmtpEncryption.fromValue(encryption);

  /// Whether a password is stored on the server (only for configs read from the server).
  bool get hasPassword => password != null && password!.isNotEmpty;

  factory SmtpConfig.fromJson(Map json) => SmtpConfig(
      host: Uri.parse(json['host']?.toString() ?? ''),
      port: toInt(json['port']) ?? 25,
      username: json['username']?.toString() ?? '',
      password: json['password'],
      encryption: SmtpEncryption.fromValue(json['encryption']).value,
      fromAddress: json['from_address'],
      fromName: json['from_name']
  );

  Map<String, dynamic> toJson() => withoutNulls({
    'host': hostName,
    'port': port,
    'username': username.isEmpty ? null : username,
    'password': password ?? mask,
    'encryption': encryptionType.value,
    'from_address': fromAddress,
    'from_name': fromName
  });
}
