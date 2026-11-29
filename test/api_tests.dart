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
    expect(uri.queryParameters, {'sort': 'name', 'version': '0.1'});

    Uri prefixed = KuebikoConfig(
        appName: 'a', appVersion: Version(1, 0, 0), deviceName: 'd',
        baseUrl: Uri.parse('https://example.org/kuebiko/')
    ).generateApiUri('/status');
    expect(prefixed.toString(), 'https://example.org/kuebiko/v1/status?version=0.1');
  });

  test('login', () async {
    expect(client.getConfig().apiKey, apiKey);
    expect(requests.any((r) => r.url.path == 'v1/api-key'), true);
    expect(
        () => KuebikoClient.login(config, 'test@example.com', 'wrong'),
        throwsA(isA<InvalidKeyException>())
    );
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
    await book.setProgress(Progress(currentPage: 13));
    expect(requests.last.url.queryParameters['reading_page'], '13');

    Map metadata = await book.metadata();
    expect(metadata['name'], 'Frankenstein');
    expect(metadata['series'], isA<Series>());
    expect((metadata['series'] as Series).id, 1);
    expect(metadata['number_of_volume'], 1.5);
    expect(metadata['type'], BookType.lightNovel);
    expect(metadata['locked'], ['name']);

    await book.update(name: 'Frankenstein 2', numberOfVolume: 2.5, releaseDate: DateTime(1818, 1, 1), locked: ['name']);
    expect(bodies.last, {
      'library': 1, 'book': 1, 'name': 'Frankenstein 2', 'number_of_volume': 2.5,
      'release_date': '1818-01-01', 'locked': ['name']
    });
    expect(book.name, 'Frankenstein 2');
    expect(book.path, 'lib/Frankenstein 2.epub');

    Conversion conversion = await book.convert(Formats.pdf);
    expect(conversion.convertId, convertId);
    expect(conversion.status, JobStatus.waiting);
    expect(requests.last.url.queryParameters['format'], 'pdf');

    Conversion status = await book.convertStatus(convertId);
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
    expect(requests.last.url.queryParameters, {'library': '1', 'book': '1', 'version': '0.1'});
  });

  test('upload', () async {
    Library library = (await client.getLibraries()).first;
    File file = File('test/assets/pg84.epub');
    KuebikoUpload upload = library.upload(
        'pg84.epub',
        file.openRead(),
        file.lengthSync(),
        meta: BookMeta(name: 'Frankenstein', number: 1.5, type: BookType.lightNovel),
        autoMerge: AutoMerge.newer
    );
    List<double> progress = [];
    upload.stream.listen(progress.add);
    Task task = await upload.task;
    expect(task.id, jobId);
    expect(task.type, JobType.import);
    expect(task.filename, 'pg84.epub');
    expect(progress.last, 100);
    String body = bodies.last;
    expect(body, contains('name="autoMerge"\r\n\r\nnewer'));
    expect(body, contains('name="number"\r\n\r\n1.5'));
    expect(body, contains('name="type"\r\n\r\nLight Novel'));

    Task finished = await client.getSettings().task(task.id);
    expect(finished.status, JobStatus.completed);
    expect(finished.book, 1);
  });

  test('settings', () async {
    Settings settings = client.getSettings();
    List<Task> tasks = await settings.tasks(state: TaskState.all, type: JobType.import, limit: 10);
    expect(tasks.single.status, JobStatus.waiting);
    expect(requests.last.url.queryParameters, {'state': 'all', 'type': 'import', 'limit': '10', 'version': '0.1'});
    expect(() => settings.retryTask(jobId), throwsA(isA<ConflictException>()));

    List<Review> reviews = await settings.reviews();
    expect(reviews.single.reason, 'metadata');
    expect(reviews.single.candidates.length, 1);
    Task decided = await settings.decideReview(jobId, ReviewAction.retry, candidate: 0, meta: BookMeta(name: 'Frankenstein'));
    expect(decided.status, JobStatus.waiting);
    expect(bodies.last, {'action': 'retry', 'candidate': 0, 'name': 'Frankenstein'});

    expect(await client.status(), 'Running');
    DocumentationLinks docs = await client.docs();
    expect(docs.api.toString(), 'http://localhost/docs/api');

    ServerSettings current = await settings.get();
    expect(current.smtp!.encryption, SmtpEncryption.starttls);
    expect(current.smtp!.hasPassword, true);
    expect(current.providerOrder, MetadataProvider.values);
    expect(current.conversionTtl, 604800);

    ServerSettings updated = await settings.update(scanInterval: 600, smtpConfig: SmtpConfig(host: 'mail.example.org', port: 25));
    expect(bodies.last['scan_interval'], 600);
    expect(bodies.last['smtp']['password'], SmtpConfig.mask);
    expect(updated.scanInterval, 600);
    expect(() => settings.update(), throwsA(isA<NoParameterException>()));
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
  });

  test('library', () async {
    List<Library> libraries = await client.getLibraries();
    Library library = libraries.first;
    expect(library.id, 1);

    Task scan = await library.scan();
    expect(scan.type, JobType.scan);
    Task metadata = await library.renewMetadata();
    expect(metadata.status, JobStatus.running);

    library.name = 'Novels';
    await library.update();
    expect(bodies.last, {'library': 1, 'name': 'Novels', 'path': 'lib'});

    List<Series> series = await library.series();
    expect(series.single.genre, ['Horror']);
    List<Book> books = await library.books(BookSorting.number, SortingDirection.desc);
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
    expect(single.id, 1);
    expect(single.ageRating, '12');
    expect(single.type, BookType.lightNovel);
    expect(single.locked, ['name', 'number_of_volume']);

    single.unlockNumberOfVolumes();
    single.publisher = 'Lackington';
    await single.update();
    expect(bodies.last['locked'], ['name', 'publisher']);
    expect(bodies.last.containsKey('description'), false);

    expect((await single.books(BookSorting.name, SortingDirection.asc)).single.id, 1);

    Series created = await client.createSeries(name: 'Dracula', type: BookType.lightNovel);
    expect(created.id, 2);
    expect(bodies.last, {'name': 'Dracula', 'type': 'Light Novel', 'locked': []});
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

    expect((await client.getUsers()).single.roles, ['Admin']);
    User created = await client.createUser('new@example.com', 'new', 'Test123!', [User.roleUser]);
    expect(created.id, 2);
    expect(bodies.last, {'email': 'new@example.com', 'name': 'new', 'password': 'Test123!', 'role': ['User']});

    await KuebikoClient.forgetPassword(config, 'test@example.com');
    await client.delete();
    expect(requests.last.url.queryParameters['token'], '7');
  });
}
