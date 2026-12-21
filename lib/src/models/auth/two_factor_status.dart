import '../../json.dart';

/// Whether the user has a second factor (#20) and how many recovery codes are left.
class TwoFactorStatus {
  const TwoFactorStatus({this.totp = false, this.recoveryCodesLeft = 0, this.passkeys = 0});

  final bool totp;
  final int recoveryCodesLeft;

  /// How many passkeys and security keys the account has (#21).
  final int passkeys;

  factory TwoFactorStatus.fromJson(Map json) => TwoFactorStatus(
    totp: json['totp'] == true,
    recoveryCodesLeft: toInt(json['recovery_codes_left']) ?? 0,
    passkeys: toInt(json['passkeys']) ?? 0,
  );
}
