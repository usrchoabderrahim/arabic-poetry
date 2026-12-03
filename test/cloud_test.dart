import 'dart:convert';
import 'dart:io';

import 'package:arabic_poetry/core/strings_ar.dart';
import 'package:arabic_poetry/models/poem.dart';
import 'package:arabic_poetry/repositories/poem_repository.dart';
import 'package:arabic_poetry/repositories/session_repository.dart';
import 'package:arabic_poetry/services/firebase_api.dart';
import 'package:arabic_poetry/services/poem_parser.dart';
import 'package:arabic_poetry/services/poem_sync.dart';
import 'package:arabic_poetry/viewmodels/cloud_view_model.dart';
import 'package:arabic_poetry/viewmodels/editor_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'pdf_service_test.dart' show bundledPdfService;

/// The parts of Firebase the app talks to, held in memory.
class FakeFirebase {
  final Map<String, String> passwords = <String, String>{};
  final Map<String, Map<String, dynamic>> documents =
      <String, Map<String, dynamic>>{};
  int refreshes = 0;
  bool offline = false;

  static const String _root =
      '/v1/projects/demo/databases/(default)/documents/';

  http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: <String, String>{'content-type': 'application/json'},
  );

  http.Response _error(String message) => _json(<String, dynamic>{
    'error': <String, dynamic>{'code': 400, 'message': message},
  }, 400);

  Future<http.Response> handle(http.Request request) async {
    if (offline) throw http.ClientException('offline');
    final uri = request.url;
    if (uri.host == 'identitytoolkit.googleapis.com') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final email = body['email'] as String;
      final password = body['password'] as String;
      if (uri.path.endsWith('signUp')) {
        if (passwords.containsKey(email)) return _error('EMAIL_EXISTS');
        passwords[email] = password;
      } else if (passwords[email] != password) {
        return _error('INVALID_LOGIN_CREDENTIALS');
      }
      return _json(<String, dynamic>{
        'localId': 'u1',
        'email': email,
        'idToken': 'token',
        'refreshToken': 'refresh',
        'expiresIn': '3600',
      });
    }
    if (uri.host == 'securetoken.googleapis.com') {
      refreshes++;
      return _json(<String, dynamic>{
        'id_token': 'token',
        'refresh_token': 'refresh',
        'expires_in': '3600',
      });
    }
    if (request.headers['authorization'] != 'Bearer token') {
      return _error('PERMISSION_DENIED');
    }
    final path = uri.path.substring(_root.length);
    switch (request.method) {
      case 'PATCH':
        documents[path] =
            (jsonDecode(utf8.decode(request.bodyBytes))
                    as Map<String, dynamic>)['fields']
                as Map<String, dynamic>;
        return _json(<String, dynamic>{});
      case 'DELETE':
        documents.remove(path);
        return _json(<String, dynamic>{});
      default:
        // Two documents a page, so paging is exercised.
        final all = documents.keys.where((k) => k.startsWith('$path/')).toList()
          ..sort();
        final from = int.parse(uri.queryParameters['pageToken'] ?? '0');
        return _json(<String, dynamic>{
          'documents': <Object>[
            for (final key in all.skip(from).take(2))
              <String, dynamic>{'name': 'x/$key', 'fields': documents[key]},
          ],
          if (from + 2 < all.length) 'nextPageToken': '${from + 2}',
        });
    }
  }
}

/// One phone: its own storage, signed in or not, sharing the fake cloud.
class Phone {
  Phone(FakeFirebase firebase, this.directory, DateTime Function() clock) {
    repository = PoemRepository(directory: () async => directory, clock: clock);
    final api = FirebaseApi(
      config: const CloudConfig(apiKey: 'key', projectId: 'demo'),
      client: MockClient(firebase.handle),
      clock: clock,
    );
    cloud = CloudViewModel(
      backend: CloudBackend(
        api: api,
        sessions: SessionRepository(directory: () async => directory),
        sync: PoemSync(
          api: api,
          repository: repository,
          pdf: bundledPdfService(),
        ),
      ),
      clock: clock,
    );
  }

  final Directory directory;
  late final PoemRepository repository;
  late final CloudViewModel cloud;

  Future<Poem> only() async => (await repository.loadAll()).single;
}

Poem written(String id, String text, {String title = 'معلقة'}) => Poem(
  id: id,
  title: title,
  poetName: 'امرؤ القيس',
  date: DateTime(2026, 12, 3),
  verses: const PoemParser().parse(text).verses,
  sourceText: text,
);

const String bayt = 'قفا نبك من ذكرى حبيب ومنزل ،، بسقط اللوى بين الدخول فحومل';

void main() {
  late FakeFirebase firebase;
  late List<Directory> directories;
  late DateTime now;

  Future<Phone> phone() async {
    final directory = await Directory.systemTemp.createTemp('phone');
    directories.add(directory);
    return Phone(firebase, directory, () => now);
  }

  void tick() => now = now.add(const Duration(minutes: 1));

  Future<(Phone, Phone)> twoPhones() async {
    final first = await phone();
    final second = await phone();
    expect(await first.cloud.signUp('a@example.com', 'secret1'), isTrue);
    expect(await second.cloud.signIn('a@example.com', 'secret1'), isTrue);
    return (first, second);
  }

  setUp(() {
    firebase = FakeFirebase();
    directories = <Directory>[];
    now = DateTime(2026, 12, 3, 10);
  });
  tearDown(() async {
    for (final directory in directories) {
      await directory.delete(recursive: true);
    }
  });

  test('a second phone receives every poem exactly as typed', () async {
    final vowelled = File('test/fixtures/vowelled_verse.txt')
        .readAsStringSync();
    final texts = <String>[
      vowelled,
      'قـــفا   نبك ١٢٣ ،، بسقط‌اللوى 45\n\nسطر ناقص',
      bayt,
    ];
    final (first, second) = await twoPhones();
    for (final (index, text) in texts.indexed) {
      await first.repository.save(written('$index', text));
      tick();
    }
    await first.cloud.syncNow();

    expect(await second.cloud.syncNow(), isTrue);

    final received = <String, Poem>{
      for (final poem in await second.repository.loadAll()) poem.id: poem,
    };
    expect(received, hasLength(3));
    for (final (index, text) in texts.indexed) {
      expect(received['$index']!.sourceText.codeUnits, text.codeUnits);
      expect(received['$index']!.verses, written('$index', text).verses);
    }
  });

  test(
    'stores the PDF of a poem that can be exported, and only then',
    () async {
      final (first, _) = await twoPhones();
      await first.repository.save(written('good', bayt));
      await first.repository.save(written('bad', 'سطر ناقص'));

      await first.cloud.syncNow();

      final pdf = firebase.documents['users/u1/pdfs/good']!['pdf'] as Map;
      final bytes = base64Decode(pdf['bytesValue'] as String);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(firebase.documents, isNot(contains('users/u1/pdfs/bad')));
      expect(firebase.documents, contains('users/u1/poems/bad'));
    },
  );

  test('the newer edit of a poem wins', () async {
    final (first, second) = await twoPhones();
    await first.repository.save(written('1', bayt));
    await first.cloud.syncNow();
    await second.cloud.syncNow();
    tick();
    await second.repository.save(written('1', bayt, title: 'جديد'));
    await second.cloud.syncNow();

    await first.cloud.syncNow();

    expect((await first.only()).title, 'جديد');
  });

  test('a deletion reaches the other phone and does not come back', () async {
    final (first, second) = await twoPhones();
    await first.repository.save(written('1', bayt));
    await first.cloud.syncNow();
    await second.cloud.syncNow();
    tick();
    await first.repository.delete('1');
    await first.cloud.syncNow();

    await second.cloud.syncNow();
    await first.cloud.syncNow();

    expect(await first.repository.loadAll(), isEmpty);
    expect(await second.repository.loadAll(), isEmpty);
    expect(firebase.documents, isNot(contains('users/u1/pdfs/1')));
  });

  test('undoing a synced deletion brings the poem back everywhere', () async {
    final (first, second) = await twoPhones();
    await first.repository.save(written('1', bayt));
    await first.cloud.syncNow();
    final deleted = await first.only();
    await first.repository.delete('1');
    await first.cloud.syncNow();
    await first.repository.save(deleted);
    await first.cloud.syncNow();

    await second.cloud.syncNow();

    expect((await second.only()).sourceText, bayt);
  });

  test('saving an unchanged poem does not outrank a newer edit', () async {
    final (first, second) = await twoPhones();
    await first.repository.save(written('1', bayt));
    await first.cloud.syncNow();
    await second.cloud.syncNow();
    tick();
    await second.repository.save(written('1', bayt, title: 'جديد'));
    await second.cloud.syncNow();
    tick();
    final stale = await first.only();
    await first.repository.save(stale);
    final editor = EditorViewModel(repository: first.repository, poem: stale);
    await editor.save();

    await first.cloud.syncNow();

    expect((await first.only()).title, 'جديد');
  });

  test('a wrong password gives a message and no session', () async {
    final first = await phone();
    await first.cloud.signUp('a@example.com', 'secret1');
    await first.cloud.signOut();

    expect(await first.cloud.signIn('a@example.com', 'wrong!'), isFalse);

    expect(first.cloud.isSignedIn, isFalse);
    expect(
      first.cloud.error,
      StringsAr.cloudError('INVALID_LOGIN_CREDENTIALS'),
    );
  });

  test('refreshes an old session and survives a restart', () async {
    final first = await phone();
    await first.cloud.signUp('a@example.com', 'secret1');
    now = now.add(const Duration(hours: 2));
    final reopened = Phone(firebase, first.directory, () => now);

    await reopened.cloud.syncNow();

    expect(reopened.cloud.email, 'a@example.com');
    expect(reopened.cloud.error, isNull);
    expect(firebase.refreshes, 1);
  });

  test('keeps the poems when there is no connection', () async {
    final (first, _) = await twoPhones();
    await first.repository.save(written('1', bayt));
    firebase.offline = true;

    expect(await first.cloud.syncNow(), isFalse);

    expect(first.cloud.error, StringsAr.cloudError(CloudException.network));
    expect((await first.only()).sourceText, bayt);
    expect(first.cloud.isSignedIn, isTrue);
  });

  test('does nothing in a build without a key', () async {
    final cloud = CloudViewModel();

    expect(cloud.isConfigured, isFalse);
    expect(await cloud.syncNow(), isFalse);
    expect(await cloud.signIn('a@example.com', 'secret1'), isFalse);
  });

  test('still reads poems saved before there was a cloud', () {
    final old = written('1', bayt).toJson()..remove('updatedAt');

    expect(Poem.fromJson(old).updatedAt, 0);
  });
}
