import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'repositories/poem_repository.dart';
import 'repositories/session_repository.dart';
import 'services/firebase_api.dart';
import 'services/pdf_service.dart';
import 'services/poem_sync.dart';
import 'viewmodels/cloud_view_model.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(_fontLicenses);
  final repository = PoemRepository(
    directory: getApplicationDocumentsDirectory,
  );
  final pdfService = PdfService(loadFonts: () => PdfFonts.load(rootBundle));
  runApp(
    ArabicPoetryApp(
      repository: repository,
      pdfService: pdfService,
      cloud: _cloud(repository, pdfService)..start(),
    ),
  );
}

/// The cloud copy, when this build was given a Firebase key.
CloudViewModel _cloud(PoemRepository repository, PdfService pdfService) {
  if (!CloudConfig.fromBuild.isSet) return CloudViewModel();
  final api = FirebaseApi(config: CloudConfig.fromBuild, client: http.Client());
  return CloudViewModel(
    backend: CloudBackend(
      api: api,
      sessions: SessionRepository(directory: getApplicationDocumentsDirectory),
      sync: PoemSync(api: api, repository: repository, pdf: pdfService),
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
