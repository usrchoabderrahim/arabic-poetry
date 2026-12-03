import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/strings_ar.dart';
import '../viewmodels/cloud_view_model.dart';

/// The cloud copy: the recovery code of this phone, and restoring with the
/// code of another. There is nothing to sign in to.
class AccountView extends StatefulWidget {
  const AccountView({super.key});

  @override
  State<AccountView> createState() => _AccountViewState();
}

class _AccountViewState extends State<AccountView> {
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
    return Scaffold(
      appBar: AppBar(title: const Text(StringsAr.cloud)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            if (!cloud.isConfigured)
              const Text(StringsAr.cloudMissing, textAlign: TextAlign.center)
            else
              ..._copy(cloud, theme),
            if (error != null) ...<Widget>[
              const SizedBox(height: 16),
              Text(
                error,
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            if (cloud.isBusy) ...const <Widget>[
              SizedBox(height: 16),
              LinearProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _copy(CloudViewModel cloud, ThemeData theme) {
    final code = cloud.code;
    final last = cloud.lastSync;
    return <Widget>[
      const Text(StringsAr.cloudIntro, textAlign: TextAlign.center),
      const SizedBox(height: 8),
      Text(
        last == null ? StringsAr.notSynced : StringsAr.lastSync(last),
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 24),
      Text(
        StringsAr.codeTitle,
        textAlign: TextAlign.center,
        style: theme.textTheme.titleLarge,
      ),
      const SizedBox(height: 8),
      if (code != null)
        SelectableText(
          // Two even lines, so a phone never breaks it at a random place.
          <String>[code.substring(0, 14), code.substring(15)].join('\n'),
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(letterSpacing: 1),
        ),
      const SizedBox(height: 8),
      Text(
        StringsAr.codeNote,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: code == null ? null : () => _copyCode(code),
        child: const Text(StringsAr.copyCode),
      ),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: cloud.isBusy ? null : cloud.syncNow,
        child: const Text(StringsAr.syncNow),
      ),
      const Divider(height: 48),
      Text(
        StringsAr.restoreTitle,
        textAlign: TextAlign.center,
        style: theme.textTheme.titleMedium,
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _typed,
        decoration: const InputDecoration(labelText: StringsAr.codeLabel),
        textDirection: TextDirection.ltr,
        textCapitalization: TextCapitalization.characters,
        autocorrect: false,
        enableSuggestions: false,
      ),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: cloud.isBusy ? null : () => _restore(cloud),
        child: const Text(StringsAr.restore),
      ),
    ];
  }

  Future<void> _copyCode(String code) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: code));
    messenger.showSnackBar(const SnackBar(content: Text(StringsAr.codeCopied)));
  }

  Future<void> _restore(CloudViewModel cloud) async {
    final messenger = ScaffoldMessenger.of(context);
    FocusScope.of(context).unfocus();
    if (!await cloud.useCode(_typed.text)) return;
    _typed.clear();
    messenger.showSnackBar(const SnackBar(content: Text(StringsAr.restored)));
  }
}
