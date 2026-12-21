library kuebiko_client;

import 'dart:async';

import 'src/caches/cache_controller.dart';
import 'src/interfaces/cache_controller.dart';
import 'src/interfaces/user.dart';
import 'src/kuebiko_config.dart';
import 'src/kuebiko_http_client.dart';
import 'src/models/settings/mysql_config.dart';
import 'src/models/settings/redis_config.dart';
import 'src/models/settings/server_settings.dart';
import 'src/models/settings/settings.dart';
import 'src/models/settings/smtp_config.dart';
import 'src/models/user/user.dart';
export 'src/exception/client_upgrade_needed_exception.dart';
export 'src/exception/conflict_exception.dart';
export 'src/exception/file_not_found_exception.dart';
export 'src/exception/format_not_allowed_exception.dart';
export 'src/exception/invalid_key_exception.dart';
export 'src/exception/job_failed_exception.dart';
export 'src/exception/missing_key_exception.dart';
export 'src/exception/no_parameter_exception.dart';
export 'src/exception/no_smtp_password_exception.dart';
export 'src/exception/server_maintenance_exception.dart';
export 'src/exception/server_upgrade_needed_exception.dart';
export 'src/exception/two_factor_exception.dart';
export 'src/exception/validation_exception.dart';

export 'src/interfaces/book.dart';
export 'src/interfaces/cache_controller.dart';
export 'src/interfaces/client.dart';
export 'src/interfaces/library.dart';
export 'src/interfaces/library_cache.dart';
export 'src/interfaces/series.dart';
export 'src/interfaces/series_cache.dart';
export 'src/interfaces/user.dart';

export 'src/kuebiko_config.dart' show KuebikoConfig;

export 'src/models/auth/passkey.dart';
export 'src/models/auth/passkey_options.dart';
export 'src/models/auth/passkeys.dart';
export 'src/models/auth/totp_setup.dart';
export 'src/models/auth/two_factor.dart';
export 'src/models/auth/two_factor_status.dart';

export 'src/models/book/auto_merge.dart';
export 'src/models/book/book.dart' show KuebikoBook;
export 'src/models/book/book_hints.dart' show BookHints;
export 'src/models/book/book_meta.dart' show BookMeta;
export 'src/models/book/book_sorting.dart';
export 'src/models/book/book_suggestion.dart';
export 'src/models/book/book_type.dart';
export 'src/models/book/conversion.dart';
export 'src/models/book/download.dart';
export 'src/models/book/formats.dart';
export 'src/models/book/progress.dart' show Progress;
export 'src/models/book/sorting_direction.dart';
export 'src/models/book/upload.dart';

export 'src/models/client.dart';

export 'src/models/follow/followed_series.dart';
export 'src/models/follow/follows.dart';
export 'src/models/follow/series_follow.dart';

export 'src/models/library/author_work.dart';
export 'src/models/library/library.dart' show KuebikoLibrary;
export 'src/models/library/library_author.dart';
export 'src/models/library/library_term.dart';
export 'src/models/library/library_terms.dart';

export 'src/models/notification/kuebiko_notification.dart';
export 'src/models/notification/notification_list.dart';
export 'src/models/notification/notification_preferences.dart';
export 'src/models/notification/notifications.dart';

export 'src/models/release/missing_volume.dart';
export 'src/models/release/release.dart';
export 'src/models/release/release_volume.dart';
export 'src/models/release/releases.dart';

export 'src/models/review/pdf_mode.dart';
export 'src/models/review/review.dart';
export 'src/models/review/review_action.dart';

export 'src/models/series/anilist_info.dart';
export 'src/models/series/anilist_title.dart';
export 'src/models/series/anisearch_info.dart';
export 'src/models/series/manga_baka_info.dart';
export 'src/models/series/series.dart' show KuebikoSeries;
export 'src/models/series/series_details.dart';
export 'src/models/series/series_person.dart';
export 'src/models/series/series_review.dart';
export 'src/models/series/series_reviews.dart';
export 'src/models/series/series_source_ids.dart';
export 'src/models/series/series_suggestions.dart';
export 'src/models/series/suggested_series.dart';

export 'src/models/settings/documentation_links.dart';
export 'src/models/settings/metadata_provider.dart';
export 'src/models/settings/mysql_config.dart' show MysqlConfig;
export 'src/models/settings/redis_config.dart' show RedisConfig;
export 'src/models/settings/series_source.dart';
export 'src/models/settings/server_settings.dart';
export 'src/models/settings/server_status.dart';
export 'src/models/settings/settings.dart';
export 'src/models/settings/smtp_config.dart';
export 'src/models/settings/smtp_encryption.dart';

export 'src/models/task/job_status.dart';
export 'src/models/task/job_type.dart';
export 'src/models/task/task.dart';
export 'src/models/task/task_state.dart';

export 'src/models/user/account_links.dart';
export 'src/models/user/anilist_link.dart';
export 'src/models/user/anisearch_link.dart';
export 'src/models/user/mangabaka_link.dart';
export 'src/models/user/device.dart' show Device;
export 'src/models/user/user.dart' show KuebikoUser;

/// First setup of a server. Needs the token printed by `php artisan init` (or SETUP_TOKEN) as
/// [setupToken] or as API key of [config]. Creates the first administrator and stores the
/// settings. [mysqlConfig] and [redisConfig] are needed unless the server was started with these
/// connections (see `ServerStatus.connections`). Returns the id of the administrator.
Future<int> setup({
  required KuebikoConfig config,
  SmtpConfig? smtpConfig,
  MysqlConfig? mysqlConfig,
  RedisConfig? redisConfig,
  int? scanInterval,
  required Uri url,
  String? anilistToken,
  required String adminUsername,
  required String adminEmail,
  required String adminPassword,
  String? adminAnilistName,
  String? adminAnilistToken,
  String? setupToken,
  ServerSettings? settings
}) async {
  KuebikoHttpClient httpClient = KuebikoHttpClient(config);
  CacheController cacheController = KuebikoCacheController(httpClient);
  KuebikoUser adminUser = KuebikoUser(
      0,
      adminUsername,
      adminEmail,
      [User.roleAdmin],
      httpClient,
      cacheController
  );
  try {
    return await Settings.setup(
        httpClient: httpClient,
        smtpConfig: smtpConfig,
        mysqlConfig: mysqlConfig,
        redisConfig: redisConfig,
        scanInterval: scanInterval,
        url: url,
        anilistToken: anilistToken,
        adminUser: adminUser,
        adminPassword: adminPassword,
        adminAnilistName: adminAnilistName,
        adminAnilistToken: adminAnilistToken,
        setupToken: setupToken,
        settings: settings
    );
  } finally {
    httpClient.close();
  }
}
