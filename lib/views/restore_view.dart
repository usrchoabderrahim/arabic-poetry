import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/strings_ar.dart';
import '../viewmodels/cloud_view_model.dart';
import 'home_view.dart';

/// Bringing the poems back: one number, one button.
class RestoreView extends StatefulWidget {
  const RestoreView({super.key});

  @override
  State<RestoreView> createState() => _RestoreViewState();
}

class _RestoreViewState extends State<RestoreView> {
  final TextEditingController _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cloud = context.watch<CloudViewModel>();
    final theme = Theme.of(context);
    final error = cloud.error;
    final last = cloud.lastSync;
    return Scaffold(
      appBar: AppBar(title: const Text(StringsAr.menuRestore)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            Text(
              StringsAr.restoreIntro,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _typed,
              decoration: const InputDecoration(labelText: StringsAr.codeLabel),
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 32, letterSpacing: 8),
              autocorrect: false,
              enableSuggestions: false,
              onSubmitted: (_) => _restore(),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: cloud.isBusy ? null : _restore,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(StringsAr.restore, style: TextStyle(fontSize: 18)),
              ),
            ),
            if (error != null) ...<Widget>[
              const SizedBox(height: 16),
              Text(
                error,
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.colorScheme.error, fontSize: 18),
              ),
            ],
            if (cloud.isBusy) ...const <Widget>[
              SizedBox(height: 16),
              LinearProgressIndicator(),
            ],
            const SizedBox(height: 32),
            Text(
              StringsAr.automaticNote,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppTheme.muted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              last == null ? StringsAr.notSynced : StringsAr.lastSync(last),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _restore() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    FocusScope.of(context).unfocus();
    if (!await context.read<CloudViewModel>().restore(_typed.text)) return;
    if (!mounted) return;
    messenger.showSnackBar(const SnackBar(content: Text(StringsAr.restored)));
    await navigator.pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const HomeView()),
    );
  }
}
