import 'documentation_links.dart';

/// `GET /v1/status`
class ServerStatus {
  /// `Setup`, `Running` or `Maintenance`
  final String state;

  /// Whether the first setup (`POST /v1/setup`) is done.
  final bool? setup;
  final String? version;
  final DocumentationLinks? docs;

  /// Where `mysql` and `redis` are set: `environment`, `api` or null if they are still missing.
  final Map<String, String?> connections;

  ServerStatus({required this.state, this.setup, this.version, this.docs, this.connections = const {}});

  factory ServerStatus.fromJson(Map json) => ServerStatus(
      state: json['state'].toString(),
      setup: json['setup'] is bool ? json['setup'] : null,
      version: json['version']?.toString(),
      docs: json['docs'] is Map ? DocumentationLinks.fromJson(json['docs']) : null,
      connections: json['connections'] is Map
          ? (json['connections'] as Map).map((key, value) => MapEntry(key.toString(), value?.toString()))
          : const {}
  );
}
