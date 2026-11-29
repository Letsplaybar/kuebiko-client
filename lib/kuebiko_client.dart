library kuebiko_client;

import 'dart:async';

import 'src/kuebiko_config.dart';
import 'src/kuebiko_http_client.dart';
import 'src/models/server_settings.dart';
import 'src/models/settings.dart';
export 'src/models/user.dart' show KuebikoUser;
export 'src/models/book.dart' show KuebikoBook;
export 'src/kuebiko_config.dart' show KuebikoConfig;
export 'src/models/library.dart' show KuebikoLibrary;
export 'src/models/series.dart' show KuebikoSeries;
export 'src/models/settings.dart' show Settings, ServerStatus, DocumentationLinks;
export 'src/models/server_settings.dart';
export 'src/models/smtp_config.dart';
export 'src/models/progress.dart' show Progress;
export 'src/models/task.dart';
export 'src/models/review.dart';
export 'src/models/conversion.dart';
export 'src/models/book_meta.dart' show BookMeta;
export 'src/models/download.dart';
export 'src/models/client.dart';
export 'src/models/upload.dart';
export 'src/interfaces/book.dart';
export 'src/interfaces/cache_controller.dart';
export 'src/interfaces/library.dart';
export 'src/interfaces/library_cache.dart';
export 'src/interfaces/series_cache.dart';
export 'src/interfaces/user.dart';
export 'src/interfaces/client.dart';
export 'src/interfaces/series.dart';
export 'src/exception/client_upgrade_needed_exception.dart';
export 'src/exception/conflict_exception.dart';
export 'src/exception/file_not_found_exception.dart';
export 'src/exception/invalid_key_exception.dart';
export 'src/exception/missing_key_exception.dart';
export 'src/exception/no_parameter_exception.dart';
export 'src/exception/server_maintenance_exception.dart';
export 'src/exception/server_upgrade_needed_exception.dart';
export 'src/exception/validation_exception.dart';

/// First setup of a server with the token printed by `php artisan init` (or SETUP_TOKEN).
/// Creates the first administrator and stores the initial [settings]; the database is
/// configured on the server through the environment. Returns the id of the administrator.
Future<int> setup({
  required KuebikoConfig config,
  required String setupToken,
  required Uri url,
  required String adminUsername,
  required String adminEmail,
  required String adminPassword,
  String? adminAnilistName,
  String? adminAnilistToken,
  ServerSettings? settings
}) async {
  KuebikoHttpClient httpClient = KuebikoHttpClient(config);
  try {
    return await Settings.setup(
        httpClient: httpClient,
        setupToken: setupToken,
        url: url,
        adminName: adminUsername,
        adminEmail: adminEmail,
        adminPassword: adminPassword,
        adminAnilistName: adminAnilistName,
        adminAnilistToken: adminAnilistToken,
        settings: settings
    );
  } finally {
    httpClient.close();
  }
}
