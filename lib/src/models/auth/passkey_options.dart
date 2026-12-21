
/// What the browser needs for navigator.credentials, as WebAuthn JSON, and the challenge it belongs to.
class PasskeyOptions {
  const PasskeyOptions({required this.challengeId, required this.publicKey});

  final String challengeId;

  /// The options in the JSON form of WebAuthn (binary fields in base64url).
  final Map publicKey;

  factory PasskeyOptions.fromJson(Map json) =>
      PasskeyOptions(challengeId: json['challenge_id']?.toString() ?? '', publicKey: (json['public_key'] as Map?) ?? const {});
}
