import 'package:version/version.dart';

class KuebikoConfig {
  final String appName;
  final Version appVersion;
  final Uri baseUrl;
  final String? apiKey;
  final String deviceName;
  final Version libraryVersion = Version(0, 2, 0);

  /// Prefix of every endpoint path (`/v1/...`).
  final String apiPathVersion = 'v1';

  /// API version sent as `?version=...`; the server answers 426 if it does not match.
  final String apiVersion;

  KuebikoConfig({
    required this.appName,
    required this.appVersion,
    required this.baseUrl,
    required this.deviceName,
    this.apiKey,
    this.apiVersion = '0.1'
  });

  KuebikoConfig copyWith({String? apiKey}) => KuebikoConfig(
      appName: appName,
      appVersion: appVersion,
      baseUrl: baseUrl,
      deviceName: deviceName,
      apiKey: apiKey ?? this.apiKey,
      apiVersion: apiVersion
  );

  /// The User-Agent sent with every request. API keys are bound to it by the server
  /// (`/v1/devices` lists it as `client`).
  String get userAgent => appName + '/' + appVersion.toString() +
      '(KuebikoDartClient/' + libraryVersion.toString() + ') / ' + deviceName;

  Uri generateApiUri(String endpoint, {Map<String, dynamic>? queryParameters}){
    Map<String, dynamic> query = {};
    queryParameters?.forEach((key, value) {
      if (value != null) {
        query[key] = value is Iterable ? value.map((e) => e.toString()).toList() : value.toString();
      }
    });
    query['version'] = apiVersion;

    String scheme;
    if (this.baseUrl.scheme == 'http' || this.baseUrl.scheme == 'https') {
      scheme = this.baseUrl.scheme;
    } else {
      scheme = 'https';
    }

    List<String> basePath = this.baseUrl.pathSegments.where((segment) => segment.isNotEmpty).toList();

    return Uri(
        scheme: scheme,
        host: this.baseUrl.host,
        path: '/' + [...basePath, apiPathVersion].join('/') + endpoint,
        port: this.baseUrl.hasPort ? this.baseUrl.port : null,
        queryParameters: query
    );
  }
}
