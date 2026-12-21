import '../../json.dart';

/// A volume in shops (#32), as a notification names it.
class ReleaseVolume {
  const ReleaseVolume({required this.number, this.releaseDate, this.url, this.isbn, this.publisher, this.available = false});

  final int number;

  /// YYYY-MM-DD; ends with "-00" when only the month is known.
  final String? releaseDate;

  /// The volume at Google Books, else the series at aniSearch.
  final String? url;
  final String? isbn;
  final String? publisher;

  /// Out in shops; otherwise announced.
  final bool available;

  static ReleaseVolume? fromJson(Object? json) => json is Map
      ? ReleaseVolume(
          number: toInt(json['number']) ?? 0,
          releaseDate: json['release_date']?.toString(),
          url: json['url']?.toString(),
          isbn: json['isbn']?.toString(),
          publisher: json['publisher']?.toString(),
          available: json['available'] == true,
        )
      : null;

  /// The date for people: "15.01.2027", or "01.2027" when only the month is known.
  String? get dateText {
    final date = releaseDate;
    if (date == null || date.length != 10) return null;
    final [year, month, day] = date.split('-');
    return day == '00' ? '$month.$year' : '$day.$month.$year';
  }
}
