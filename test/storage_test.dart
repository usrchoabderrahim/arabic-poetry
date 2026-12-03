import 'dart:convert';
import 'dart:io';

import 'package:arabic_poetry/models/frame_style.dart';
import 'package:arabic_poetry/models/poem.dart';
import 'package:arabic_poetry/models/verse.dart';
import 'package:arabic_poetry/repositories/poem_repository.dart';
import 'package:arabic_poetry/viewmodels/editor_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

Poem poem(String id, {String title = 'معلقة'}) => Poem(
  id: id,
  title: title,
  poetName: 'امرؤ القيس',
  date: DateTime(2026, 12, 2),
  verses: const <Verse>[
    Verse(sadr: 'قِفَا   نـبك ١٢', ajuz: 'بسقط اللوى'),
    Verse.stanzaBreak(),
  ],
  sourceText: 'قِفَا   نـبك ١٢ ،، بسقط اللوى\n\n',
  frameStyle: FrameStyle.arabesque,
  useKashida: true,
);

void main() {
  group('model serialisation', () {
    test('survives a JSON round trip unchanged', () {
      final original = poem('1');

      final copy = Poem.fromJson(
        jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>,
      );

      expect(copy.toJson(), original.toJson());
      expect(copy.verses, original.verses);
      expect(copy.sourceText.codeUnits, original.sourceText.codeUnits);
      expect(copy.date, original.date);
    });

    test('formats the date without touching its digits', () {
      expect(poem('1').formattedDate, '2026/12/02');
    });

    test('falls back to the simple frame for an unknown name', () {
      expect(FrameStyle.fromName('unknown'), FrameStyle.simple);
    });
  });

  group('repository', () {
    late Directory directory;
    late PoemRepository repository;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('poems');
      repository = PoemRepository(directory: () async => directory);
    });
    tearDown(() => directory.delete(recursive: true));

    test('starts empty', () async {
      expect(await repository.loadAll(), isEmpty);
    });

    test('saves, updates and deletes', () async {
      await repository.save(poem('1'));
      await repository.save(poem('2'));
      await repository.save(poem('1', title: 'جديد'));

      var saved = await repository.loadAll();
      expect(saved.map((p) => p.id), <String>['1', '2']);
      expect(saved.first.title, 'جديد');

      await repository.delete('1');
      saved = await repository.loadAll();
      expect(saved.map((p) => p.id), <String>['2']);
    });

    test('keeps both poems when two saves overlap', () async {
      await Future.wait(<Future<void>>[
        repository.save(poem('1')),
        repository.save(poem('2')),
      ]);

      expect(await repository.loadAll(), hasLength(2));
    });

    test('never overwrites a file it cannot read', () async {
      final file = File('${directory.path}/${PoemRepository.fileName}');
      await file.writeAsString('not json');

      await expectLater(
        repository.save(poem('1')),
        throwsA(isA<PoemStorageException>()),
      );
      expect(await file.readAsString(), 'not json');
    });

    test('the editor notices tashkeel without touching it', () {
      final editor = EditorViewModel(repository: repository)
        ..updateSourceText('قفا نبك ،، بسقط اللوى');
      expect(editor.hasDiacritics, isFalse);

      final vowelled = 'قف${String.fromCharCode(0x64E)}ا نبك ،، بسقط اللوى';
      editor.updateSourceText(vowelled);

      expect(editor.hasDiacritics, isTrue);
      expect(editor.sourceText, vowelled);
    });

    test('a new poem starts with kashida on', () {
      expect(EditorViewModel(repository: repository).useKashida, isTrue);
    });

    test('a saved poem keeps kashida off when that was chosen', () async {
      final editor = EditorViewModel(repository: repository)
        ..updateSourceText('قفا نبك ،، بسقط اللوى')
        ..toggleKashida(false);
      expect(await editor.save(), isTrue);

      final reopened = EditorViewModel(
        repository: repository,
        poem: (await repository.loadAll()).single,
      );
      expect(reopened.useKashida, isFalse);
    });

    test('the editor keeps invalid lines across a save', () async {
      const typed = 'قفا نبك ،، بسقط اللوى\nسطر ناقص';
      final editor = EditorViewModel(repository: repository)
        ..updateSourceText(typed);

      expect(editor.exportBlocker, isNotNull);
      expect(await editor.save(), isTrue);

      final reopened = EditorViewModel(
        repository: repository,
        poem: (await repository.loadAll()).single,
      );
      expect(reopened.sourceText, typed);
      expect(reopened.parsed.invalidLines, <int>[1]);
      expect(reopened.hasChanges, isFalse);
    });
  });
}
