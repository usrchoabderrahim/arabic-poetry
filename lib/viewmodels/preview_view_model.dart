import 'package:flutter/foundation.dart';
import 'package:printing/printing.dart';

import '../models/poem.dart';
import '../services/pdf_service.dart';

/// Builds the PDF of one poem, then shares or prints it.
class PreviewViewModel extends ChangeNotifier {
  PreviewViewModel({required this._service, required this.poem});

  static const double _previewDpi = 144;

  final PdfService _service;
  final Poem poem;

  Uint8List? _document;
  final List<Uint8List> _pages = <Uint8List>[];
  bool _isLoading = true;
  bool _hasFailed = false;
  bool _isDisposed = false;

  /// Page images, in order, for the on screen preview.
  List<Uint8List> get pages => List<Uint8List>.unmodifiable(_pages);
  bool get isLoading => _isLoading;
  bool get hasFailed => _hasFailed;
  bool get canShare => _document != null;

  Future<void> load() async {
    try {
      final document = await _service.build(poem);
      _document = document;
      await for (final page in Printing.raster(document, dpi: _previewDpi)) {
        _pages.add(await page.toPng());
        _isLoading = false;
        _notify();
      }
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack),
      );
      _hasFailed = true;
    }
    _isLoading = false;
    _notify();
  }

  Future<void> share() async {
    final document = _document;
    if (document == null) return;
    await Printing.sharePdf(
      bytes: document,
      filename: PdfService.fileName(poem),
    );
  }

  Future<void> printDocument() async {
    final document = _document;
    if (document == null) return;
    await Printing.layoutPdf(
      name: PdfService.fileName(poem),
      onLayout: (_) async => document,
    );
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }
}
