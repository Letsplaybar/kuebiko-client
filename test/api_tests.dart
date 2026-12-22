import 'dart:io';
import 'dart:typed_data';

import 'package:kuebiko_client/kuebiko_client.dart';
import 'package:test/test.dart';
import 'package:version/version.dart';

import 'server.dart';

void main() {
  late HttpServer server;
  late KuebikoClient client;

  KuebikoConfig config = KuebikoConfig(
      deviceName: 'testDevice',
      baseUrl: Uri(
          scheme: 'http',
          host: InternetAddress.loopbackIPv4.host,
          port: 4040
      ),
      appVersion: Version(0, 1, 0),
      appName: 'TestApp'
  );

  setUp(() async {
    requests.clear();
    bodies.clear();
    server = await setupServer(registerRoutes());
    client = await KuebikoClient.login(config, 'test@example.com', 'test');
  });

  tearDown(() async {
    await server.close(force: true);
  });

  test('config', () {
    Uri uri = config.generateApiUri('/books', queryParameters: {'sort': 'name', 'empty': null});
    expect(uri.path, '/v1/books');
    expect(uri.queryParameters, {'sort': 'name', 'version': '0.2.5'});

    Uri prefixed = KuebikoConfig(
        appName: 'a', appVersion: Version(1, 0, 0), deviceName: 'd',
        baseUrl: Uri.parse('https://example.org/kuebiko/')
    ).generateApiUri('/status');
    expect(prefixed.toString(), 'https://example.org/kuebiko/v1/status?version=0.2.5');
  });

  test('device name', () async {
    KuebikoConfig umlauts = KuebikoConfig(
        appName: 'TestApp', appVersion: Version(0, 1, 0), baseUrl: config.baseUrl, deviceName: 'Jörgs Gerät 📱'
    );
    expect(umlauts.userAgent, endsWith('Joergs Geraet ??'));
    KuebikoClient client = await KuebikoClient.login(umlauts, 'test@example.com', 'test');
    List<Device> devices = await client.devices();
    expect(devices.single.id, 7);
    expect(client.isCurrentDevice(devices.single), true);

    KuebikoConfig browser = KuebikoConfig(
        appName: 'TestApp', appVersion: Version(0, 1, 0), baseUrl: config.baseUrl, deviceName: 'd', userAgent: 'Mozilla/5.0'
    );
    expect(browser.copyWith(apiKey: 'a').userAgent, 'Mozilla/5.0');
  });

  test('login', () async {
    expect(client.getConfig().apiKey, apiKey);
    expect(requests.any((r) => r.url.path == 'v1/api-key'), true);
    expect(
        () => KuebikoClient.login(config, 'test@example.com', 'wrong'),
        throwsA(isA<InvalidKeyException>())
    );
 
    // the second factor (#20)
    await expectLater(
        KuebikoClient.login(config, 'two-factor@example.test', 'test'),
        throwsA(isA<TwoFactorException>().having((e) => e.required, 'required', true)));
    await expectLater(
        KuebikoClient.login(config, 'two-factor@example.test', 'test', twoFactorCode: '000000'),
        throwsA(isA<TwoFactorException>().having((e) => e.wrong, 'wrong', true)));
    final second = await KuebikoClient.login(config, 'two-factor@example.test', 'test', twoFactorCode: '123456');
    expect(second.getConfig().apiKey, apiKey);
    expect(requests.last.headers['x-two-factor-code'], '123456');
  });

  test('two-factor settings (#20)', () async {
    expect((await client.twoFactor.status()).totp, false);
    await expectLater(client.twoFactor.setup('wrong'), throwsA(isA<InvalidKeyException>()));
    final setup = await client.twoFactor.setup('password');
    expect((setup.secret, setup.uri.startsWith('otpauth://')), ('GEZDGNBV', true));
    await expectLater(client.twoFactor.confirm('000000'), throwsA(isA<ValidationException>()));
    expect(await client.twoFactor.confirm('123456'), ['aaaa-bbbb', 'cccc-dddd']);
    final status = await client.twoFactor.status();
    expect((status.totp, status.recoveryCodesLeft), (true, 10));
    expect(await client.twoFactor.regenerate('password'), ['eeee-ffff']);
    await client.twoFactor.disable('password');
    expect(bodies.last, {'password': 'password'});
    await client.twoFactor.reset(7);
  });

  test('passkeys (#21)', () async {
    await expectLater(client.passkeys.registerOptions('wrong'), throwsA(isA<InvalidKeyException>()));
    final options = await client.passkeys.registerOptions('password');
    expect((options.challengeId, options.publicKey['challenge']), ('c1', 'abc'));
    final credential = {'id': 'a2V5', 'response': {'clientDataJSON': 'e30', 'attestationObject': 'oA'}};
    expect(await client.passkeys.register(options, 'YubiKey', credential), ['aaaa-bbbb']);
    expect(bodies.last, {'challenge_id': 'c1', 'name': 'YubiKey', 'credential': credential});
    final keys = await client.passkeys.list();
    expect((keys.single.id, keys.single.name, keys.single.createdAt), (3, 'YubiKey', DateTime.utc(2026, 12, 21, 5)));
    await client.passkeys.delete(3);

    final login = await Passkeys.loginOptions(config, email: 'test@example.com');
    expect((login.challengeId, login.publicKey['rpId']), ('c2', 'localhost'));
    final signedIn = await Passkeys.login(config, login, {'id': 'a2V5'});
    expect(signedIn.getConfig().apiKey, apiKey);
  });

  test('books', () async {
    List<Book> books = await client.getBooks(BookSorting.name, SortingDirection.asc);
    expect(books.length, 1);
    expect(requests.last.url.queryParameters['sort'], 'name');

    Book book = books.first;
    expect(book.id, 1);
    expect(book.path, 'lib/Frankenstein 01.epub');

    Progress progress = await book.getProgress();
    expect(progress.maxPage, 150);
    expect(progress.currentPage, 12);
    await book.setProgress(Progress(currentPage: 13, maxPage: 150));
    expect(requests.last.url.queryParameters['reading_page'], '13');

    // what fits the book (#48)
    List<BookSuggestion> fits = await book.suggestions();
    expect(fits.map((f) => (f.isSeries, f.id, f.name, f.libraryId)), [(true, 10, 'Frieren', 1), (false, 5, 'Kurz', 1)]);
    Map metadata = await book.metadata();
    expect(metadata['name'], 'Frankenstein');
    expect(metadata['series'], isA<Series>());
    expect((metadata['series'] as Series).id, '1');
    expect(metadata['number_of_volume'], 1.5);
    expect(metadata['type'], 'Light Novel');

    await book.update(name: 'Frankenstein 2', numberOfVolume: 2.5, releaseDate: DateTime(1818, 1, 1), locked: ['name']);
    expect(bodies.last, {
      'library': 1, 'book': 1, 'name': 'Frankenstein 2', 'number_of_volume': 2.5,
      'release_date': '1818-01-01', 'locked': ['name']
    });
    expect(book.name, 'Frankenstein 2');
    expect(book.path, 'lib/Frankenstein 2.epub');

    expect(await book.convert(Formats.pdf), convertId);
    expect(await book.convertStatus(convertId), 'completed');

    Conversion conversion = await book.startConversion(Formats.pdf);
    expect(conversion.convertId, convertId);
    expect(conversion.status, JobStatus.waiting);
    expect(requests.last.url.queryParameters['format'], 'pdf');

    Conversion status = await book.conversionStatus(convertId);
    expect(status.isReady, true);
    expect(status.expiresAt, DateTime.utc(2026, 1, 8, 10));

    KuebikoDownload download = await book.download();
    expect(download.filename, 'Frankenstein.epub');
    expect((await download.stream.expand((e) => e).toList()).length, File('test/assets/pg84.epub').lengthSync());
    expect(() => book.download(Formats.pdf), throwsA(isA<ConflictException>()));

    Uint8List image = await book.cover(maxWidth: 200);
    expect(image, File('test/assets/pg84.cover.medium.jpg').readAsBytesSync());
    expect(requests.last.url.queryParameters['max-width'], '200');

    Task job = await book.renewMetadata();
    expect(job.id, jobId);
    expect(job.type, JobType.metadataRefresh);

    await book.delete();
    expect(requests.last.url.queryParameters, {'library': '1', 'book': '1', 'version': '0.2.5'});
  });

  test('upload', () async {
    Library library = (await client.getLibraries()).first;
    File file = File('test/assets/pg84.epub');
    KuebikoUpload upload = library.upload(
        'pg84.epub',
        BookMeta(name: 'Frankenstein', volNumber: 1, releaseDate: DateTime(1818), author: 'Mary Shelley', language: 'en', maxPage: 150),
        file.openRead(),
        file.lengthSync(),
        hints: BookHints(number: 1.5, type: BookType.lightNovel),
        autoMerge: AutoMerge.newer
    );
    List<double> progress = [];
    upload.stream.listen(progress.add);
    Task task = (await upload.task)!;
    expect(task.id, jobId);
    expect(task.type, JobType.import);
    expect(task.filename, 'pg84.epub');
    expect(progress.last, 100);
    String body = bodies.last;
    expect(body, contains('name="autoMerge"\r\n\r\nnewer'));
    expect(body, contains('name="number"\r\n\r\n1.5'));
    expect(body, contains('name="type"\r\n\r\nLight Novel'));
    expect(body, contains('name="author"\r\n\r\nMary Shelley'));
    expect(body, contains('name="max_page"\r\n\r\n150'));

    Book book = await upload.book;
    expect(book.id, 1);
    expect(book.name, 'Frankenstein');

    Task finished = await client.getSettings().task(task.id);
    expect(finished.status, JobStatus.completed);
    expect(finished.book, 1);
  });

  test('settings', () async {
    Settings settings = client.getSettings();
    List<Task> tasks = await settings.tasks(state: TaskState.all, type: JobType.import, limit: 10);
    expect(tasks.single.status, JobStatus.waiting);
    // the upload before may still poll its task, so the last request is not always this one
    expect(requests.lastWhere((r) => r.url.path.endsWith('/tasks')).url.queryParameters,
        {'state': 'all', 'type': 'import', 'limit': '10', 'version': '0.2.5'});
    expect(() => settings.retryTask(jobId), throwsA(isA<ConflictException>()));

    List<Review> reviews = await settings.reviews();
    expect(reviews.single.reason, 'metadata');
    expect(reviews.single.candidates.length, 1);
    Task decided = await settings.decideReview(jobId, ReviewAction.retry, candidate: 0, meta: BookHints(name: 'Frankenstein'));
    expect(decided.status, JobStatus.waiting);
    expect(bodies.last, {'action': 'retry', 'candidate': 0, 'name': 'Frankenstein'});

    expect(await client.status(), 'Running');
    expect((await client.serverStatus()).connections, {'mysql': 'environment', 'redis': null});
    expect((await client.docs()).toString(), 'http://localhost/docs/api');
    DocumentationLinks docs = await client.documentationLinks();
    expect(docs.api.toString(), 'http://localhost/docs/api');

    Map<String, dynamic> raw = await settings.get();
    expect(raw['smtp'], isA<SmtpConfig>());
    expect((raw['smtp'] as SmtpConfig).host.toString(), 'mail.example.org');

    ServerSettings current = await settings.getServerSettings();
    expect(current.smtp!.encryptionType, SmtpEncryption.starttls);
    expect(current.smtp!.hasPassword, true);
    expect(current.providerOrder, MetadataProvider.values);
    // in their order (#64)
    expect(current.seriesSources, [SeriesSource.anisearch, SeriesSource.anilist, SeriesSource.mangabaka]);
    expect((current.anisearchToken, current.anisearchTokenInvalid), (SmtpConfig.mask, true));
    expect(current.conversionTtl, 604800);

    ServerSettings updated = await settings.update(scanInterval: 600, smtpConfig: SmtpConfig(host: Uri.parse('mail.example.org'), port: 25));
    expect(bodies.last['scan_interval'], 600);
    expect(bodies.last['smtp']['password'], SmtpConfig.mask);
    expect(bodies.last['smtp']['host'], 'mail.example.org');
    expect(updated.scanInterval, 600);
    expect(() => settings.update(), throwsA(isA<NoParameterException>()));
    await settings.update(seriesSources: [], anisearchToken: 'neu');
    expect(bodies.last['series_sources'], isEmpty);
    expect(bodies.last['anisearch_token'], 'neu');
    expect(bodies.last.containsKey('anisearch_token_invalid'), isFalse, reason: 'read only');
  });

  test('setup', () async {
    int admin = await setup(
        config: config,
        setupToken: setupToken,
        url: Uri.parse('https://kuebiko.example.org'),
        adminUsername: 'admin',
        adminEmail: 'admin@example.com',
        adminPassword: 'Test123!',
        settings: ServerSettings(scanInterval: 900)
    );
    expect(admin, 1);
    expect(requests.last.headers['x-api-key'], setupToken);
    expect(bodies.last, {
      'scan_interval': 900,
      'url': 'https://kuebiko.example.org',
      'admin': {'email': 'admin@example.com', 'name': 'admin', 'password': 'Test123!'}
    });

    // old signature: setup token as API key of the config
    await setup(
        config: config.copyWith(apiKey: setupToken),
        smtpConfig: SmtpConfig(host: Uri.parse('mail.example.org'), port: 587, username: 'kuebiko', password: 'secret', encryption: 'STARTTLS'),
        mysqlConfig: MysqlConfig(host: 'db', port: 3306, username: 'u', password: 'p', database: 'kuebiko'),
        scanInterval: 600,
        url: Uri.parse('https://kuebiko.example.org'),
        anilistToken: 'token',
        adminUsername: 'admin',
        adminEmail: 'admin@example.com',
        adminPassword: 'Test123!'
    );
    expect(bodies.last['smtp'], {'host': 'mail.example.org', 'port': 587, 'username': 'kuebiko', 'password': 'secret', 'encryption': 'STARTTLS'});
    expect(bodies.last['scan_interval'], 600);
    expect(bodies.last['anilist_token'], 'token');
    expect(bodies.last['mysql'], {'host': 'db', 'port': 3306, 'database': 'kuebiko', 'username': 'u', 'password': 'p'});

    await setup(
        config: config,
        setupToken: setupToken,
        redisConfig: RedisConfig(host: 'redis', database: 2),
        url: Uri.parse('https://kuebiko.example.org'),
        adminUsername: 'admin',
        adminEmail: 'admin@example.com',
        adminPassword: 'Test123!'
    );
    expect(bodies.last['redis'], {'host': 'redis', 'port': 6379, 'database': 2});
    expect(bodies.last.containsKey('mysql'), false);
  });

  test('library', () async {
    List<Library> libraries = await client.getLibraries();
    Library library = libraries.first;
    expect(library.id, 1);
    expect(library.canUpload, false);
    // other works of an author (#67)
    List<AuthorWork> works = await library.authorWorks('eiichiro oda');
    expect(works.single.title, 'Wanted!');
    expect(works.single.role, 'Story & Art');
    expect(await works.single.image(), [4, 5]);
    expect(await library.authorWorks('niemand'), isEmpty);
    // genres and tags (#55)
    LibraryTerms terms = await library.terms();
    expect(terms.genres.single.key, 'fantasy');
    expect(terms.genres.single.seriesIds, [10]);
    expect(terms.genres.single.bookIds, [3]);
    expect(terms.tags.single.name, 'Elves');
    expect(terms.unassignedSeriesIds, [11]);
    expect(terms.unassignedBookIds, [5]);
    // who wrote what (#54)
    List<LibraryAuthor> authors = await library.authors();
    expect(authors.map((a) => a.name), ['Eiichiro Oda', null]);
    expect((authors.first.key, authors.first.bookCount), ('eiichiro oda', 2));
    expect(authors.first.seriesIds, [10]);
    expect(authors.last.bookIds, [5]);
    expect((authors.first.hasImage, authors.last.hasImage), (true, false));
    expect(await authors.first.image(), [1, 2, 3]);
    expect(await authors.last.image(), isNull);

    Task scan = await library.scan();
    expect(scan.type, JobType.scan);
    Task metadata = await library.renewMetadata();
    expect(metadata.status, JobStatus.running);

    // series data and adult content per library (#65)
    expect((library.fetchDetails, library.adultContent), (true, false));
    library.name = 'Novels';
    library.adultContent = true;
    await library.update();
    expect(bodies.last, {'library': 1, 'name': 'Novels', 'path': 'lib', 'fetch_details': true, 'adult_content': true});

    List<Series> series = await library.series();
    expect(series.single.genres, ['Horror']);
    List<Book> books = await library.books(BookSorting.number, SortingDirection.desc);
    // the list names the series (#71)
    expect((books.first as KuebikoBook).listedSeriesId, 1);
    expect(books.single.id, 1);

    await client.scanAll();
    await client.renewMetadataAll();
    await client.createFolder('manga/new');
    expect(requests.last.url.queryParameters['path'], 'manga/new');
    expect(await client.getFolderContent(), ['lib', 'manga']);

    Library created = await client.createLibrary('Manga', 'manga');
    expect(created.id, 2);
    await library.delete();
  });

  test('series', () async {
    List<Series> series = await client.getAllSeries();
    Series single = series.single;
    expect(single.id, '1');
    expect(single.ageRating, 12);
    expect(single.ageRatingText, '12');
    expect(single.type, 'Light Novel');
    expect(single.bookType, BookType.lightNovel);
    expect(single.genre, 'Horror');
    expect(single.genres, ['Horror']);
    expect(single.locked, ['name', 'number_of_volume']);

    // details loaded again (#74)
    await (single as KuebikoSeries).refreshMetadata();
    expect(bodies.last, {'series': 1});

    // following (#31)
    expect(single.follow, const SeriesFollow(releases: false));
    expect(await single.setFollow(releases: true), const SeriesFollow());
    expect(bodies.last, {'releases': true});
    expect(single.follow, const SeriesFollow());
    await single.unfollow();
    expect(single.follow, isNull);
    List<FollowedSeries> followed = await client.follows.list();
    expect(followed.map((f) => (f.seriesId, f.name, f.libraryId, f.libraryName, f.hasCover)), [(1, 'Frankenstein', 1, 'Books', true)]);
    expect(followed.single.follow, const SeriesFollow(releases: false));
    expect(await client.follows.followOnRead(), true);
    await client.follows.setFollowOnRead(false);
    expect(await client.follows.followOnRead(), false);

    // notifications (#19)
    NotificationList notified = await client.notifications.list();
    expect(notified.unread, 1);
    expect(notified.notifications.map((n) => (n.id, n.seriesName, n.title, n.count, n.read, n.isNewVolumes)),
        [(2, 'Frankenstein', 'Frankenstein 7', 3, false, true), (1, 'Frankenstein', 'Frankenstein 4', 1, true, true)]);
    expect(notified.notifications.first.createdAt, DateTime.utc(2026, 12, 21, 10));
    expect(await client.notifications.unread(), 1);
    expect(await client.notifications.markRead(2), 0);
    expect(await client.notifications.delete(1), 0);
    expect((await client.notifications.list()).notifications.map((n) => n.id), [2]);
    await client.notifications.deleteAll();
    expect((await client.notifications.list()).notifications, isEmpty);

    // linked accounts (#17)
    AnilistLink link = await client.accountLinks.anilist();
    expect((link.configured, link.connected, link.name), (true, false, null));
    expect((await client.accountLinks.connectAnilist()).host, 'anilist.co');
    link = await client.accountLinks.anilist();
    expect((link.connected, link.name, link.expired), (true, 'holo-al', false));
    expect((link.sync, link.pending, link.failed), (true, 2, 0));
    expect((await client.accountLinks.setAnilistSync(false)).sync, false);
    expect((await client.accountLinks.disconnectAnilist()).connected, false);
    MangabakaLink mb = await client.accountLinks.mangabaka();
    expect((mb.configured, mb.connected, mb.name), (true, false, null));
    expect((await client.accountLinks.connectMangabaka()).host, 'mangabaka.org');
    mb = await client.accountLinks.mangabaka();
    expect((mb.connected, mb.name, mb.personalToken, mb.expired, mb.expiresSoon), (true, 'holo-mb', false, false, false));
    expect((mb.syncTo, mb.syncFrom, mb.pending, mb.lastSyncResult), (true, true, 1, '2 volumes of 1 series marked as read'));
    mb = await client.accountLinks.setMangabakaSync(to: false);
    expect((mb.syncTo, mb.syncFrom), (false, true));
    expect((await client.accountLinks.disconnectMangabaka()).connected, false);
    AnisearchLink as = await client.accountLinks.anisearch();
    expect((as.configured, as.connected, as.name), (true, false, null));
    expect((await client.accountLinks.connectAnisearch()).host, 'www.anisearch.com');
    as = await client.accountLinks.anisearch();
    expect((as.connected, as.name, as.expired), (true, 'holo-as', false));
    expect((as.syncTo, as.syncFrom, as.pending, as.lastSyncResult), (true, true, 1, '2 volumes of 1 series marked as read'));
    as = await client.accountLinks.setAnisearchSync(from: false);
    expect((as.syncTo, as.syncFrom), (true, false));
    expect((await client.accountLinks.disconnectAnisearch()).connected, false);
    NotificationPreferences prefs = await client.notifications.preferences();
    expect((prefs.email, prefs.mailAvailable), (false, true));
    await client.notifications.setEmail(true);
    expect(bodies.last, {'email_notifications': true});
    expect((await client.notifications.preferences()).email, true);
    expect(await client.follows.followOnRead(), false, reason: 'the other preference stays');

    // releases in shops (#32)
    expect(prefs.announcements, false);
    await client.notifications.setAnnouncements(true);
    expect(bodies.last, {'announcements': true});
    expect((await client.notifications.preferences()).announcements, true);
    List<Release> releases = await client.releases.list();
    expect(releases.map((r) => (r.id, r.seriesId, r.seriesName, r.volume.number, r.volume.available, r.onServer)),
        [(5, 1, 'Frankenstein', 8, false, false), (4, 1, 'Frankenstein', 7, true, true)]);
    expect((releases.first.volume.dateText, releases.last.volume.dateText), ('04.2999', '02.11.2026'));
    expect((releases.last.title, releases.last.volume.isbn, releases.last.volume.publisher), ('Das Ende', '9783770000000', 'Egmont'));
    expect((await client.releases.ofSeries(1)).length, 2);
    // cover, price and shops as for the volumes not on the server (#77); an older server sends none
    expect(releases.first.shop, isNull);
    expect((releases.first.bookId, releases.last.bookId), (null, 1));
    expect((releases.last.card.koboUrl, releases.last.card.priceAmount, releases.last.card.coverRelease),
        ('https://www.kobo.com/de/de/search?query=9783770000000', 799, 4));
    // what is missing on the server (#69)
    List<MissingVolume> missing = await client.releases.missing(1);
    expect(missing.map((m) => (m.volume.number, m.volume.available, m.source, m.koboUrl)), [
      (3, true, 'series', 'https://www.kobo.com/de/de/search?query=Frankenstein+3'),
      (8, false, 'anisearch', 'https://www.kobo.com/de/de/search?query=Frankenstein+8'),
    ]);
    expect((missing.last.title, missing.last.coverUrl, missing.last.volume.isbn, missing.last.volume.dateText),
        ('Das Ende', 'https://books.example/8.jpg', '9783770000000', '04.2999'));
    expect((missing.first.bookwalkerUrl, missing.last.bookwalkerUrl), (null, 'https://bookwalker.com/by/isbn/9783770000000'));
    expect((missing.first.jncUrl, missing.last.jncUrl), (null, 'https://j-novel.club/series/frankenstein#volume-8'));
    expect((missing.last.priceAmount, missing.last.priceCurrency, missing.last.fromBookwalker, missing.first.fromBookwalker),
        (799, 'USD', true, false));
    expect((missing.first.coverRelease, missing.last.coverRelease), (null, 5));
    expect(await client.releases.cover(5), [1, 2, 3]);
    final told = KuebikoNotification.fromJson({'id': 3, 'kind': 'release', 'series': {'id': 1, 'name': 'Frankenstein'},
        'count': 1, 'read': false, 'release': {'number': 8, 'release_date': '2999-04-07', 'available': true}});
    expect((told.isRelease, told.isAnnouncement, told.release?.number, told.release?.dateText), (true, false, 8, '07.04.2999'));
    expect(told.asRead().release?.number, 8);

    single.unlockNumberOfVolumes();
    single.publisher = 'Lackington';
    await single.update();
    expect(bodies.last['locked'], ['name', 'publisher']);
    expect(bodies.last.containsKey('description'), false);
    // exactly the locks chosen in a dialog (#43)
    single.locked = ['author'];
    await single.update();
    expect(bodies.last['locked'], ['author']);

    expect((await single.books(BookSorting.name, SortingDirection.asc)).single.id, 1);

    // the head of the series page (#26)
    SeriesDetails details = (await single.details())!;
    expect((details.volumes, details.libraryName, details.anilist!.averageScore), (1, 'Bücher', 77));
    expect(details.staff.single.name, 'Mary Shelley');
    expect((details.mangabaka!.id, details.mangabaka!.rating, details.mangabakaLocked), (377, 80, true));
    expect(details.sourceOrder, ['anisearch', 'anilist']);
    expect((details.staff.single.anilistId, details.staff.single.source), (1, 'anilist'));
    expect((details.anisearch!.score, details.anisearch!.synopsisSource, details.anisearchLocked), (81, 'anisearch', false));
    expect(details.anisearch!.synopsis, 'Ein Wissenschaftler …');
    expect(await details.staff.single.image(maxWidth: 100), [1, 2, 3]);
    expect(requests.last.url.path, endsWith('/anilist/people/7/image'));
    expect(details.characters.single.hasImage, isFalse);
    expect(await details.characters.single.image(), isNull);

    // suggestions (#27)
    SeriesSuggestions suggestions = (await single.suggestions())!;
    expect((suggestions.here.single.name, suggestions.here.single.libraryName, suggestions.here.single.reason), ('Dracula', 'Bücher', 'genres'));
    expect((suggestions.elsewhere.first.title, suggestions.elsewhere.first.hasImage), ('Carmilla', false));
    final varney = suggestions.elsewhere.last;
    expect((varney.source, varney.anilistId, varney.mangabakaId, varney.rating, varney.hasImage), ('mangabaka', null, 55, null, true));

    // admins set the ids at the sources; only the keys given are sent
    await single.setSourceIds({SeriesSourceIds.anilist: 21, SeriesSourceIds.anisearch: null});
    expect(bodies.last['anilist_id'], 21);
    expect((bodies.last.containsKey('anisearch_id'), bodies.last['anisearch_id']), (true, null));
    expect(bodies.last.containsKey('mangabaka_id'), isFalse);

    // reviews (#28)
    SeriesReviews reviews = (await single.reviews(perPage: 1))!;
    expect((requests.last.url.queryParameters['page'], requests.last.url.queryParameters['per_page']), ('1', '1'));
    expect((reviews.reviews.single.summary, reviews.reviews.single.author, reviews.total, reviews.hasMore), ('Ruhig und klug', 'Holo', 3, true));
    expect(reviews.reviews.single.writtenAt, DateTime.utc(2023, 11, 14, 22, 13, 20));

    // the cover of the first volume (#24)
    expect(single.hasCover, isTrue);
    expect(await single.cover(maxWidth: 200), File('test/assets/pg84.cover.medium.jpg').readAsBytesSync());
    expect(requests.last.url.path, endsWith('/series/1/cover'));
    expect(requests.last.url.queryParameters['max-width'], '200');

    Series created = await client.createSeries(name: 'Dracula', type: 'Light Novel', genre: 'Horror, Gothic', ageRating: 16);
    expect(created.id, '2');
    expect(created.hasCover, isFalse);
    expect(await created.cover(), isNull);
    expect(bodies.last, {'name': 'Dracula', 'genre': ['Horror', 'Gothic'], 'age_rating': '16', 'type': 'Light Novel', 'locked': []});
    expect((await client.cacheController.seriesCache.getById('1')).name, 'Frankenstein');
    await created.delete();
  });

  test('user', () async {
    User currentUser = await client.currentUser();
    expect(currentUser.id, 1);
    expect(currentUser.isAdmin, true);
    expect(currentUser.anilistName, 'ani');

    currentUser.name = 'tester';
    currentUser.roles = [User.roleUser];
    await currentUser.update('test');
    expect(bodies.last, {'name': 'tester', 'password': 'test'});
    await currentUser.adminUpdate();
    expect(bodies.last, {'role': ['User']});

    await currentUser.tokenDelete(1);
    expect(requests.last.url.queryParameters['token'], '1');
    await currentUser.delete('test');
    await currentUser.adminDelete();

    expect((await currentUser.unreadBooks()).single.id, 1);
    expect(await currentUser.readingBooks(), isEmpty);
    expect(await currentUser.finishedBooks(), isEmpty);

    User listed = (await client.getUsers()).single;
    expect(listed.roles, ['Admin']);
    expect(listed.libraryIds, [1, 3]);
    // which libraries a user sees (#59)
    listed.libraryIds = [3];
    await listed.adminUpdate();
    expect(bodies.last, {'libraries': [3]});
    User created = await client.createUser('new@example.com', 'new', 'Test123!', [User.roleUser]);
    expect(created.id, 2);
    expect(created.libraryIds, isEmpty);
    expect(bodies.last, {'email': 'new@example.com', 'name': 'new', 'password': 'Test123!', 'role': ['User']});
    await client.createUser('new@example.com', 'new', 'Test123!', [User.roleUser], null, null, [1]);
    expect(bodies.last['libraries'], [1]);
    // where a user may upload (#30)
    expect(listed.uploadLibraryIds, [3]);
    listed.uploadLibraryIds = [];
    await listed.adminUpdate();
    expect(bodies.last, {'upload_libraries': []});
    User uploader =
        await client.createUser('up@example.com', 'up', 'Test123!', [User.roleUser], null, null, [1], [3]);
    expect(bodies.last['upload_libraries'], [3]);
    expect(uploader.libraryIds, [1, 3]);
    expect(uploader.uploadLibraryIds, [3]);

    await KuebikoClient.forgetPassword(config, 'test@example.com');
    await client.delete();
    expect(requests.last.url.queryParameters['token'], '7');
  });
}
