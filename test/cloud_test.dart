import 'dart:convert';
import 'dart:io';

import 'package:arabic_poetry/core/strings_ar.dart';
import 'package:arabic_poetry/models/poem.dart';
import 'package:arabic_poetry/repositories/poem_repository.dart';
import 'package:arabic_poetry/repositories/session_repository.dart';
import 'package:arabic_poetry/services/firebase_api.dart';
import 'package:arabic_poetry/services/poem_parser.dart';
import 'package:arabic_poetry/services/poem_sync.dart';
import 'package:arabic_poetry/services/sync_code.dart';
import 'package:arabic_poetry/viewmodels/cloud_view_model.dart';
import 'package:arabic_poetry/viewmodels/editor_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'pdf_service_test.dart' show bundledPdfService;

/// The parts of Firebase the app talks to, held in memory.
class FakeFirebase {
  final Map<String, Map<String, dynamic>> documents =
      <String, Map<String, dynamic>>{};
  int requests = 0;
  int anonymousUsers = 0;
  int refreshes = 0;
  bool offline = false;
  bool refreshIsDead = false;

  static const String _root =
      '/v1/projects/demo/databases/(default)/documents/';

  /// What docs/firestore.rules allow.
  /// 2468 is a made up code. The real one is never written in the repository.
  static final RegExp _allowed = RegExp(r'^vaults/2468/(poems|pdfs)(/[^/]+)?$');

  http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: <String, String>{'content-type': 'application/json'},
  );

  http.Response _error(String message) => _json(<String, dynamic>{
    'error': <String, dynamic>{'code': 400, 'message': message},
  }, 400);

  Future<http.Response> handle(http.Request request) async {
    requests++;
    if (offline) throw http.ClientException('offline');
    final uri = request.url;
    if (uri.host == 'identitytoolkit.googleapis.com') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      // Nothing about the person is sent.
      expect(body.keys, <String>['returnSecureToken']);
      anonymousUsers++;
      return _json(<String, dynamic>{
        'localId': 'anonymous$anonymousUsers',
        'idToken': 'token',
        'refreshToken': 'refresh',
        'expiresIn': '3600',
      });
    }
    if (uri.host == 'securetoken.googleapis.com') {
      refreshes++;
      if (refreshIsDead) return _error('TOKEN_EXPIRED');
      return _json(<String, dynamic>{
        'id_token': 'token',
        'refresh_token': 'refresh',
        'expires_in': '3600',
      });
    }
    final path = uri.path.substring(_root.length);
    if (request.headers['authorization'] != 'Bearer token' ||
        !_allowed.hasMatch(path)) {
      return _error('PERMISSION_DENIED');
    }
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

/// One phone: its own storage, sharing the fake cloud. [code] is what the app
/// was built with.
class Phone {
  Phone(
    FakeFirebase firebase,
    this.directory,
    DateTime Function() clock, {
    String code = '2468',
  }) {
    repository = PoemRepository(directory: () async => directory, clock: clock);
    final api = FirebaseApi(
      config: CloudConfig(apiKey: 'key', projectId: 'demo', syncCode: code),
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

  /// Two phones holding the same poem.
  Future<(Phone, Phone)> twoPhones() async {
    final first = await phone();
    final second = await phone();
    await first.repository.save(written('1', bayt));
    await first.cloud.syncNow();
    await second.cloud.syncNow();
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

  test('saves to the cloud without anyone doing anything', () async {
    final first = await phone();
    await first.repository.save(written('1', bayt));

    await first.cloud.syncNow();

    expect(first.cloud.error, isNull);
    expect(firebase.documents, contains('vaults/2468/poems/1'));
  });

  test('a new phone receives every poem exactly as typed', () async {
    final vowelled = File('test/fixtures/vowelled_verse.txt')
        .readAsStringSync();
    final texts = <String>[
      vowelled,
      'قـــفا   نبك ١٢٣ ،، بسقط‌اللوى 45\n\nسطر ناقص',
      bayt,
    ];
    final first = await phone();
    for (final (index, text) in texts.indexed) {
      await first.repository.save(written('$index', text));
      tick();
    }
    await first.cloud.syncNow();
    final second = await phone();

    expect(await second.cloud.restore('2468'), isTrue);

    final received = <String, Poem>{
      for (final poem in await second.repository.loadAll()) poem.id: poem,
    };
    expect(received, hasLength(3));
    for (final (index, text) in texts.indexed) {
      expect(received['$index']!.sourceText.codeUnits, text.codeUnits);
      expect(received['$index']!.verses, written('$index', text).verses);
    }
  });

  test('accepts the code in any of the keyboard digits', () async {
    final first = await phone();

    for (final typed in <String>['2468', ' 24 68 ', '٢٤٦٨', '۲۴۶۸']) {
      expect(await first.cloud.restore(typed), isTrue, reason: typed);
    }
  });

  test('refuses a wrong code without asking the cloud', () async {
    final first = await phone();

    for (final typed in <String>['1111', '246', '24680', 'abcd', '']) {
      expect(await first.cloud.restore(typed), isFalse, reason: typed);
    }

    expect(first.cloud.error, StringsAr.cloudError(CloudException.wrongCode));
    expect(firebase.requests, 0);
  });

  test('a code is digits only, four to twelve of them', () {
    expect(SyncCode.normalize('١٢٣٤'), '1234');
    expect(SyncCode.normalize('123456789012'), '123456789012');
    for (final bad in <String>['123', '1234567890123', '12a4', '12/4']) {
      expect(SyncCode.normalize(bad), isNull, reason: bad);
    }
  });

  test('a build missing one of the three values has no cloud', () {
    bool isSet(String key, String project, String code) =>
        CloudConfig(apiKey: key, projectId: project, syncCode: code).isSet;

    expect(isSet('key', 'demo', '2468'), isTrue);
    expect(isSet('', 'demo', '2468'), isFalse);
    expect(isSet('key', '', '2468'), isFalse);
    expect(isSet('key', 'demo', ''), isFalse);
    expect(isSet('key', 'demo', 'abcd'), isFalse);
  });

  test(
    'stores the PDF of a poem that can be exported, and only then',
    () async {
      final first = await phone();
      await first.repository.save(written('good', bayt));
      await first.repository.save(written('bad', 'سطر ناقص'));

      await first.cloud.syncNow();

      final pdf = firebase.documents['vaults/2468/pdfs/good']!['pdf'] as Map;
      final bytes = base64Decode(pdf['bytesValue'] as String);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(firebase.documents, isNot(contains('vaults/2468/pdfs/bad')));
      expect(firebase.documents, contains('vaults/2468/poems/bad'));
    },
  );

  test('the newer edit of a poem wins', () async {
    final (first, second) = await twoPhones();
    tick();
    await second.repository.save(written('1', bayt, title: 'جديد'));
    await second.cloud.syncNow();

    await first.cloud.syncNow();

    expect((await first.only()).title, 'جديد');
  });

  test('a deletion reaches the other phone and does not come back', () async {
    final (first, second) = await twoPhones();
    tick();
    await first.repository.delete('1');
    await first.cloud.syncNow();

    await second.cloud.syncNow();
    await first.cloud.syncNow();

    expect(await first.repository.loadAll(), isEmpty);
    expect(await second.repository.loadAll(), isEmpty);
    expect(firebase.documents, isNot(contains('vaults/2468/pdfs/1')));
  });

  test('undoing a synced deletion brings the poem back everywhere', () async {
    final (first, second) = await twoPhones();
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

  test('refreshes an old token after a restart', () async {
    final first = await phone();
    await first.cloud.syncNow();
    now = now.add(const Duration(hours: 2));
    final reopened = Phone(firebase, first.directory, () => now);

    await reopened.cloud.syncNow();

    expect(reopened.cloud.error, isNull);
    expect(firebase.refreshes, 1);
    expect(firebase.anonymousUsers, 1);
  });

  test('replaces a token that cannot be refreshed', () async {
    final first = await phone();
    await first.cloud.syncNow();
    now = now.add(const Duration(hours: 2));
    firebase.refreshIsDead = true;

    await first.cloud.syncNow();

    expect(first.cloud.error, isNull);
    expect(firebase.anonymousUsers, 2);
  });

  test('keeps the poems when there is no connection', () async {
    final first = await phone();
    await first.repository.save(written('1', bayt));
    firebase.offline = true;

    expect(await first.cloud.restore('2468'), isFalse);

    expect(first.cloud.error, StringsAr.cloudError(CloudException.network));
    expect((await first.only()).sourceText, bayt);

    firebase.offline = false;
    await first.cloud.syncNow();
    expect(firebase.documents, contains('vaults/2468/poems/1'));
  });

  test('does nothing in a build without a key', () async {
    final cloud = CloudViewModel();

    expect(cloud.isConfigured, isFalse);
    expect(await cloud.syncNow(), isFalse);
    expect(await cloud.restore('2468'), isFalse);
  });

  test('still reads poems saved before there was a cloud', () {
    final old = written('1', bayt).toJson()..remove('updatedAt');

    expect(Poem.fromJson(old).updatedAt, 0);
  });
}
