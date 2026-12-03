import 'package:arabic_poetry/app.dart';
import 'package:arabic_poetry/core/strings_ar.dart';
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

/// A build with a key, on a phone with no connection.
CloudViewModel offlineCloud(
  PoemRepository repository, [
  CloudSession? session,
]) {
  final api = FirebaseApi(
    config: const CloudConfig(apiKey: 'key', projectId: 'demo'),
    client: MockClient((_) async => throw http.ClientException('offline')),
  );
  return CloudViewModel(
    backend: CloudBackend(
      api: api,
      sessions: MemorySessions(session),
      sync: PoemSync(
        api: api,
        repository: repository,
        pdf: bundledPdfService(),
      ),
    ),
  );
}

void main() {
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
    expect(find.text(StringsAr.emptyTitle), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text(StringsAr.emptyTitle))),
      TextDirection.rtl,
    );

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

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
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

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
    final cloud = offlineCloud(
      repository,
      CloudSession.offline('0123456789ABCDEFGHJKMNPQ'),
    );

    await tester.pumpWidget(
      ArabicPoetryApp(
        repository: repository,
        pdfService: bundledPdfService(),
        cloud: cloud,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(StringsAr.delete));
    await tester.pumpAndSettle();

    expect(find.text(StringsAr.deleteBodyCloud), findsOneWidget);
  });
}
