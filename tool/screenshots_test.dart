// Renders the app's screens and the demo frames with Flutter's test engine.
//
//   flutter test tool/screenshots_test.dart
//   python tool/make_demo.py
//
// SHOTS_OUT and FRAMES_OUT may point to other folders.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:arabic_poetry/app.dart';
import 'package:arabic_poetry/core/app_theme.dart';
import 'package:arabic_poetry/core/strings_ar.dart';
import 'package:arabic_poetry/models/frame_style.dart';
import 'package:arabic_poetry/models/poem.dart';
import 'package:arabic_poetry/services/firebase_api.dart';
import 'package:arabic_poetry/services/poem_parser.dart';
import 'package:arabic_poetry/services/poem_sync.dart';
import 'package:arabic_poetry/viewmodels/cloud_view_model.dart';
import 'package:arabic_poetry/views/widgets/poem_page.dart';
import 'package:arabic_poetry/views/widgets/poem_preview.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../test/app_test.dart' show MemoryRepository, MemorySessions;
import '../test/pdf_service_test.dart' show bundledPdfService;

const String _title = 'معلقة امرئ القيس';
const String _poet = 'امرؤ القيس';
const String _opening =
    'قفا نبك من ذكرى حبيب ومنزل ،، بسقط اللوى بين الدخول فحومل';
const String _noSeparator = 'قفا نبك من ذكرى حبيب ومنزل';

final GlobalKey _boundary = GlobalKey();

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(
      Future<ByteData>.value(
        ByteData.sublistView(File(path).readAsBytesSync()),
      ),
    );
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  const noto = <String>[
    'assets/fonts/NotoNaskhArabic-Regular.ttf',
    'assets/fonts/NotoNaskhArabic-Bold.ttf',
  ];
  final sdk = Platform.environment['FLUTTER_ROOT']!;
  await _loadFont('Amiri', <String>[
    'assets/fonts/Amiri-Regular.ttf',
    'assets/fonts/Amiri-Bold.ttf',
  ]);
  await _loadFont('NotoNaskhArabic', noto);
  await _loadFont('MaterialIcons', <String>[
    '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ]);
}

Future<void> _capture(WidgetTester tester, String path) async {
  final render =
      _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await render.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Poem _poem(String id, String title, String text, FrameStyle frame) => Poem(
  id: id,
  title: title,
  poetName: _poet,
  date: DateTime(2026, 12, 2),
  verses: const PoemParser().parse(text).verses,
  sourceText: text,
  frameStyle: frame,
  useKashida: false,
);

Future<void> _start(
  WidgetTester tester,
  MemoryRepository repository, [
  CloudViewModel? cloud,
]) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 72);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundary,
      child: ArabicPoetryApp(
        repository: repository,
        pdfService: bundledPdfService(),
        cloud: cloud,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// A cloud that answers, and holds nothing yet.
CloudViewModel _emptyCloud(MemoryRepository repository) {
  final api = FirebaseApi(
    config: const CloudConfig(
      apiKey: 'key',
      projectId: 'demo',
      syncCode: '2468',
    ),
    client: MockClient(
      (request) async => http.Response(
        request.url.host == 'identitytoolkit.googleapis.com'
            ? '{"idToken":"t","refreshToken":"r","expiresIn":"3600"}'
            : '{}',
        200,
      ),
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
    clock: () => DateTime(2026, 12, 3, 10, 30),
  );
}

Future<void> _open(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}

Future<void> _loadIcon(WidgetTester tester) async {
  await tester.runAsync(
    () => precacheImage(
      const AssetImage('assets/icon/icon.png'),
      tester.element(find.byType(Scaffold).last),
    ),
  );
  await tester.pumpAndSettle();
}

ScrollPosition _page(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable).first).position;

void main() {
  final environment = Platform.environment;
  final out = environment['SHOTS_OUT'] ?? 'docs/screenshots';
  final frames = environment['FRAMES_OUT'] ?? 'build/demo_frames';
  late String sample;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
    sample = File('tool/sample_poem.txt').readAsStringSync().trimRight();
    WidgetsApp.debugAllowBannerOverride = false;
  });

  testWidgets('screens', (tester) async {
    debugDisableShadows = false;
    final repository = MemoryRepository();
    await _start(tester, repository, _emptyCloud(repository));
    await _loadIcon(tester);
    await _capture(tester, '$out/menu.png');

    await _open(tester, StringsAr.menuRestore);
    await _capture(tester, '$out/restore.png');
    await _back(tester);

    await _open(tester, StringsAr.menuPoems);
    await _capture(tester, '$out/home_empty.png');
    await _back(tester);

    repository.poems.addAll(<Poem>[
      _poem('1', _title, sample, FrameStyle.arabesque),
      _poem('2', 'مطلع المعلقة', _opening, FrameStyle.geometric),
    ]);
    await _open(tester, StringsAr.menuPoems);
    await _capture(tester, '$out/home.png');

    await _open(tester, _title);
    await _capture(tester, '$out/editor.png');

    await tester.ensureVisible(find.text(StringsAr.previewLabel));
    await tester.pumpAndSettle();
    await _capture(tester, '$out/editor_preview.png');

    _page(tester).jumpTo(_page(tester).maxScrollExtent);
    await tester.pumpAndSettle();
    await _capture(tester, '$out/editor_frames.png');

    await _back(tester);
    await _back(tester);
    await _open(tester, StringsAr.about);
    await _loadIcon(tester);
    await _capture(tester, '$out/about.png');
    await _back(tester);

    await _open(tester, StringsAr.menuWrite);
    await tester.enterText(
      find.byType(TextField).last,
      '$_opening\n$_noSeparator',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await _capture(tester, '$out/editor_invalid.png');
    debugDisableShadows = true;
  });

  testWidgets('editor with the keyboard open', (tester) async {
    debugDisableShadows = false;
    await _start(tester, MemoryRepository());
    await _open(tester, StringsAr.menuWrite);
    await tester.enterText(find.byType(TextField).last, _opening);
    // The bottom 300 logical pixels belong to the keyboard.
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await tester.pumpAndSettle();
    await _capture(tester, '$out/editor_keyboard.png');
    debugDisableShadows = true;
  });

  testWidgets('every frame around a single verse', (tester) async {
    debugDisableShadows = false;
    tester.view.physicalSize = const Size(1080, 3240);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final verses = const PoemParser().parse(_opening).verses;
    await tester.pumpWidget(
      RepaintBoundary(
        key: _boundary,
        child: MaterialApp(
          theme: AppTheme.light,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: <Widget>[
                    for (final style in FrameStyle.values) ...<Widget>[
                      Text(StringsAr.frameName(style)),
                      PoemPage(
                        frame: style,
                        child: PoemPreview(verses: verses, useKashida: true),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _capture(tester, '$out/frames.png');
    debugDisableShadows = true;
  });

  testWidgets('demo frames', (tester) async {
    debugDisableShadows = false;
    final repository = MemoryRepository();
    await _start(tester, repository);
    final list = StringBuffer();
    var count = 0;
    Future<void> frame(double seconds) async {
      final name = 'frame_${(count++).toString().padLeft(3, '0')}.png';
      await _capture(tester, '$frames/$name');
      list.writeln('$name $seconds');
    }

    Future<void> scrollTo(double target) async {
      final from = _page(tester).pixels;
      for (var step = 1; step <= 8; step++) {
        final t = Curves.easeInOut.transform(step / 8);
        _page(tester).jumpTo(from + (target - from) * t);
        await tester.pump();
        await frame(0.06);
      }
    }

    await _loadIcon(tester);
    await frame(1.4);
    await _open(tester, StringsAr.menuWrite);
    await frame(0.9);

    await tester.enterText(find.byType(TextField).at(0), _title);
    await tester.pumpAndSettle();
    await frame(0.5);
    await tester.enterText(find.byType(TextField).at(1), _poet);
    await tester.pumpAndSettle();
    await frame(0.5);

    final typed = StringBuffer();
    for (final line in sample.split('\n').take(4)) {
      if (typed.isNotEmpty) typed.write('\n');
      for (final word in line.split(' ')) {
        typed.write(word);
        typed.write(' ');
        await tester.enterText(find.byType(TextField).at(2), '$typed');
        await tester.pumpAndSettle();
        await frame(0.12);
      }
    }
    // The remaining verses arrive at once, then the keyboard focus goes.
    await tester.enterText(find.byType(TextField).at(2), sample);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.text(sample), findsOneWidget);

    _page(tester).jumpTo(0);
    await tester.pump();
    await frame(0.8);
    await tester.ensureVisible(find.byType(PoemPreview));
    final preview = _page(tester).pixels;
    _page(tester).jumpTo(0);
    await tester.pump();
    await scrollTo(preview);
    await frame(2);
    await scrollTo(_page(tester).maxScrollExtent);
    await frame(1);

    await tester.tap(find.text(StringsAr.frameName(FrameStyle.arabesque)));
    await tester.pumpAndSettle();
    await frame(1.2);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await frame(0.8);
    await tester.ensureVisible(find.byType(PoemPreview));
    await tester.pumpAndSettle();
    await frame(1.8);

    // Kashida off again, to match the exported page the video ends on.
    await tester.ensureVisible(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(PoemPreview));
    await tester.pumpAndSettle();
    await frame(1.2);

    File('$frames/frames.txt').writeAsStringSync(list.toString());
    debugDisableShadows = true;
  });
}
