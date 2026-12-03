import 'package:arabic_poetry/app.dart';
import 'package:arabic_poetry/core/strings_ar.dart';
import 'package:arabic_poetry/models/frame_style.dart';
import 'package:arabic_poetry/models/poem.dart';
import 'package:arabic_poetry/repositories/poem_repository.dart';
import 'package:arabic_poetry/repositories/session_repository.dart';
import 'package:arabic_poetry/services/firebase_api.dart';
import 'package:arabic_poetry/services/poem_parser.dart';
import 'package:arabic_poetry/services/poem_sync.dart';
import 'package:arabic_poetry/viewmodels/cloud_view_model.dart';
import 'package:arabic_poetry/views/widgets/poem_preview.dart';
import 'package:arabic_poetry/models/cloud_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'cloud_test.dart' show FakeFirebase;
import 'pdf_service_test.dart' show bundledPdfService;

class MemoryRepository implements PoemRepository {
  final List<Poem> poems = <Poem>[];

  @override
  Future<List<Poem>> loadAll() async => List<Poem>.of(poems);

  @override
  Future<void> save(Poem poem) async {
    await delete(poem.id);
    poems.insert(0, poem);
  }

  @override
  Future<void> delete(String id) async =>
      poems.removeWhere((poem) => poem.id == id);

  @override
  Future<Map<String, int>> loadDeletions() async => <String, int>{};

  @override
  Future<bool> merge(List<PoemChange> changes) async => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MemorySessions implements SessionRepository {
  MemorySessions([this.session]);

  CloudSession? session;

  @override
  Future<CloudSession?> load() async => session;

  @override
  Future<void> save(CloudSession session) async => this.session = session;

  @override
  Future<void> clear() async => session = null;
}

/// A build with a key. Without [firebase] the phone has no connection.
CloudViewModel keyedCloud(PoemRepository repository, [FakeFirebase? firebase]) {
  final api = FirebaseApi(
    config: const CloudConfig(
      apiKey: 'key',
      projectId: 'demo',
      syncCode: '2468',
    ),
    client: MockClient(
      firebase?.handle ?? (_) async => throw http.ClientException('offline'),
    ),
  );
  return CloudViewModel(
    backend: CloudBackend(
      api: api,
      sessions: MemorySessions(),
      sync: PoemSync(
        api: api,
        repository: repository,
        pdf: bundledPdfService(),
      ),
    ),
  );
}

/// Starts the app on a phone sized screen.
Future<void> start(
  WidgetTester tester,
  MemoryRepository repository, [
  CloudViewModel? cloud,
]) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ArabicPoetryApp(
      repository: repository,
      pdfService: bundledPdfService(),
      cloud: cloud,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> open(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('starts on a menu, not on the cloud page', (tester) async {
    await start(tester, MemoryRepository());

    for (final label in <String>[
      StringsAr.menuWrite,
      StringsAr.menuPoems,
      StringsAr.about,
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    // A build without a key has nothing to restore.
    expect(find.text(StringsAr.menuRestore), findsNothing);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('all four buttons show without scrolling', (tester) async {
    await start(tester, MemoryRepository(), keyedCloud(MemoryRepository()));

    // A phone of 360 by 800, less its status and navigation bars.
    tester.view.padding = const FakeViewPadding(top: 72, bottom: 144);
    await tester.pumpAndSettle();

    expect(
      tester.getRect(find.text(StringsAr.menuAboutHelp)).bottom,
      lessThanOrEqualTo(752),
    );
  });

  testWidgets('every menu button opens its page', (tester) async {
    await start(tester, MemoryRepository(), keyedCloud(MemoryRepository()));

    await open(tester, StringsAr.menuPoems);
    expect(find.text(StringsAr.emptyTitle), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await open(tester, StringsAr.menuRestore);
    expect(find.text(StringsAr.restore), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await open(tester, StringsAr.about);
    expect(find.text(StringsAr.howTitle), findsOneWidget);
  });

  testWidgets('the menu fits a narrow phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await start(tester, MemoryRepository(), keyedCloud(MemoryRepository()));

    await tester.scrollUntilVisible(
      find.text(StringsAr.menuAboutHelp),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a wrong code is refused on the restore page', (tester) async {
    final repository = MemoryRepository();
    await start(tester, repository, keyedCloud(repository, FakeFirebase()));
    await open(tester, StringsAr.menuRestore);

    await tester.enterText(find.byType(TextField), '1111');
    await open(tester, StringsAr.restore);

    expect(
      find.text(StringsAr.cloudError(CloudException.wrongCode)),
      findsOneWidget,
    );
  });

  testWidgets('the right code leads to the poems', (tester) async {
    final repository = MemoryRepository();
    await start(tester, repository, keyedCloud(repository, FakeFirebase()));
    await open(tester, StringsAr.menuRestore);

    await tester.enterText(find.byType(TextField), '٢٤٦٨');
    await open(tester, StringsAr.restore);

    expect(find.text(StringsAr.homeTitle), findsOneWidget);
  });

  testWidgets('a poem written from the menu reaches the cloud', (tester) async {
    final repository = MemoryRepository();
    final firebase = FakeFirebase();
    await start(tester, repository, keyedCloud(repository, firebase));
    await open(tester, StringsAr.menuWrite);

    // A line without a separator, so that no PDF is made in this test.
    await tester.enterText(find.byType(TextField).last, 'سطر ناقص');
    await tester.tap(find.widgetWithText(TextButton, StringsAr.save));
    await tester.pumpAndSettle();

    expect(
      firebase.documents.keys,
      contains('vaults/2468/poems/${repository.poems.single.id}'),
    );
  });
  testWidgets('writes a poem right to left and saves exactly what was typed', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final repository = MemoryRepository();

    await tester.pumpWidget(
      ArabicPoetryApp(repository: repository, pdfService: bundledPdfService()),
    );
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.text(StringsAr.menuWrite))),
      TextDirection.rtl,
    );

    await open(tester, StringsAr.menuWrite);

    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(fields, hasLength(3));
    for (final field in fields) {
      expect(field.autocorrect, isFalse);
      expect(field.enableSuggestions, isFalse);
      expect(field.smartDashesType, SmartDashesType.disabled);
      expect(field.smartQuotesType, SmartQuotesType.disabled);
    }

    const typed = 'قفا  نبك ،، بسقط اللوى\nسطر بلا فاصلة';
    await tester.enterText(find.byType(TextField).last, typed);
    await tester.pumpAndSettle();
    expect(find.text(StringsAr.lineError(2)), findsOneWidget);
    expect(find.byType(PoemPreview), findsOneWidget);

    // Saving is a word, not an icon.
    await tester.tap(find.widgetWithText(TextButton, StringsAr.save));
    await tester.pumpAndSettle();
    expect(repository.poems.single.sourceText, typed);
    expect(repository.poems.single.verses.single.sadr, 'قفا  نبك');
  });

  testWidgets('keeps the export button above the keyboard', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ArabicPoetryApp(
        repository: MemoryRepository(),
        pdfService: bundledPdfService(),
      ),
    );
    await tester.pumpAndSettle();
    await open(tester, StringsAr.menuWrite);

    // A keyboard 300 logical pixels tall on an 800 pixel screen.
    await tester.showKeyboard(find.byType(TextField).last);
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await tester.pumpAndSettle();

    final export = find.text(StringsAr.export);
    expect(tester.getRect(export).bottom, lessThanOrEqualTo(500));
    await tester.tap(export);
    await tester.pump();
    expect(find.text(StringsAr.exportEmpty), findsOneWidget);
  });

  testWidgets('offers six frames that stay easy to tap with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repository = MemoryRepository();
    await start(tester, repository);
    await open(tester, StringsAr.menuWrite);
    await tester.enterText(
      find.byType(TextField).last,
      'قفا نبك من ذكرى حبيب ومنزل ،، بسقط اللوى',
    );
    await tester.pumpAndSettle();

    final names = FrameStyle.values.map(StringsAr.frameName).toList();
    expect(names.toSet(), hasLength(6));
    for (final name in names) {
      final choice = find.ancestor(
        of: find.text(name),
        matching: find.byType(InkWell),
      );
      expect(tester.getSize(choice.first).width, greaterThan(90), reason: name);
    }
    await open(tester, names.last);
    await tester.tap(find.widgetWithText(TextButton, StringsAr.save));
    await tester.pumpAndSettle();

    expect(repository.poems.single.frameStyle, FrameStyle.values.last);
    expect(tester.takeException(), isNull);
  });

  testWidgets('warns that a deletion also reaches the cloud', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final repository = MemoryRepository()
      ..poems.add(
        Poem(
          id: '1',
          title: 'معلقة',
          poetName: '',
          date: DateTime(2026, 12, 3),
          verses: const PoemParser()
              .parse('قفا نبك من ذكرى حبيب ومنزل ،، بسقط اللوى')
              .verses,
          sourceText: 'قفا نبك من ذكرى حبيب ومنزل ،، بسقط اللوى',
        ),
      );
    final cloud = keyedCloud(repository);

    await tester.pumpWidget(
      ArabicPoetryApp(
        repository: repository,
        pdfService: bundledPdfService(),
        cloud: cloud,
      ),
    );
    await tester.pumpAndSettle();
    await open(tester, StringsAr.menuPoems);
    await tester.tap(find.byTooltip(StringsAr.delete));
    await tester.pumpAndSettle();

    expect(find.text(StringsAr.deleteBodyCloud), findsOneWidget);
  });
}
