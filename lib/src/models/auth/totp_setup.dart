
/// A new secret for an authenticator app: [secret] to type in, [uri] for the QR code.
class TotpSetup {
  const TotpSetup({required this.secret, required this.uri});

  final String secret;
  final String uri;
}
