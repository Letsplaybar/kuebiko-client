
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
