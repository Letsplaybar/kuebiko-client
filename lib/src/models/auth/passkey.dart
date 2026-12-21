import '../../json.dart';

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
