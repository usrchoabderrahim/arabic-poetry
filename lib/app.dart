import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'core/constants.dart';
import 'repositories/poem_repository.dart';
import 'services/pdf_service.dart';
import 'viewmodels/cloud_view_model.dart';
import 'views/home_view.dart';

class ArabicPoetryApp extends StatelessWidget {
  const ArabicPoetryApp({
    super.key,
    required this.repository,
    required this.pdfService,
    this.cloud,
  });

  final PoemRepository repository;
  final PdfService pdfService;

  /// Left out when the build has no cloud key.
  final CloudViewModel? cloud;

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      Provider<PoemRepository>.value(value: repository),
      Provider<PdfService>.value(value: pdfService),
      ChangeNotifierProvider<CloudViewModel>(
        create: (_) => cloud ?? CloudViewModel(),
      ),
    ],
    child: MaterialApp(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const HomeView(),
    ),
  );
}
