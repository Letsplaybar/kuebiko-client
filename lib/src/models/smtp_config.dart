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

  final String host;
  final int port;
  final String? username;

  /// Null (or [mask]) keeps the stored password when updating.
  final String? password;
  final SmtpEncryption encryption;
  final String? fromAddress;
  final String? fromName;

  SmtpConfig({
    required this.host,
    required this.port,
    this.username,
    this.password,
    this.encryption = SmtpEncryption.tls,
    this.fromAddress,
    this.fromName
  });

  /// Whether a password is stored on the server (only for configs read from the server).
  bool get hasPassword => password != null && password!.isNotEmpty;

  factory SmtpConfig.fromJson(Map json) => SmtpConfig(
      host: json['host'].toString(),
      port: toInt(json['port']) ?? 25,
      username: json['username'],
      password: json['password'],
      encryption: SmtpEncryption.fromValue(json['encryption']),
      fromAddress: json['from_address'],
      fromName: json['from_name']
  );

  Map<String, dynamic> toJson() => {
    'host': host,
    'port': port,
    'username': username,
    'password': password ?? mask,
    'encryption': encryption.value,
    'from_address': fromAddress,
    'from_name': fromName
  };
}
