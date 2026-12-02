import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'repositories/poem_repository.dart';
import 'services/pdf_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(_fontLicenses);
  runApp(
    ArabicPoetryApp(
      repository: PoemRepository(directory: getApplicationDocumentsDirectory),
      pdfService: PdfService(loadFonts: () => PdfFonts.load(rootBundle)),
    ),
  );
}

Stream<LicenseEntry> _fontLicenses() async* {
  for (final (family, asset) in const <(String, String)>[
    ('Amiri', 'assets/fonts/OFL-Amiri.txt'),
    ('Noto Naskh Arabic', 'assets/fonts/OFL-NotoNaskhArabic.txt'),
  ]) {
    yield LicenseEntryWithLineBreaks(<String>[
      family,
    ], await rootBundle.loadString(asset));
  }
}
