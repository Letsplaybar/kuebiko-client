
/// What a user wants to hear about a series they follow (#31).
class SeriesFollow {
  const SeriesFollow({this.newVolumes = true, this.releases = true});

  /// New volumes on this server.
  final bool newVolumes;

  /// New releases in shops.
  final bool releases;

  static SeriesFollow? fromJson(Object? json) => json is Map
      ? SeriesFollow(newVolumes: json['new_volumes'] != false, releases: json['releases'] != false)
      : null;

  Map<String, bool> toJson() => {'new_volumes': newVolumes, 'releases': releases};

  @override
  bool operator ==(Object other) =>
      other is SeriesFollow && other.newVolumes == newVolumes && other.releases == releases;

  @override
  int get hashCode => Object.hash(newVolumes, releases);
}
