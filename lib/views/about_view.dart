import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../core/strings_ar.dart';

class AboutView extends StatelessWidget {
  const AboutView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text(StringsAr.about)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset(
                  'assets/icon/icon.png',
                  width: 104,
                  height: 104,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              AppInfo.name,
              style: theme.textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            Text(
              StringsAr.version(AppInfo.version),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            const Text(StringsAr.aboutBody, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      StringsAr.howTitle,
                      style: theme.textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    for (final (index, step) in StringsAr.howSteps.indexed)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text('${index + 1}. $step'),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              AppInfo.copyrightArabic,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              // The same words, broken after the dash so no name is split.
              AppInfo.copyright.replaceFirst('— ', '—\n'),
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 24),
            Center(
              child: OutlinedButton(
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: AppInfo.name,
                  applicationVersion: AppInfo.version,
                  applicationLegalese: AppInfo.copyright,
                ),
                child: const Text(StringsAr.licenses),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
