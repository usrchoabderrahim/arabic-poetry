import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/strings_ar.dart';
import '../viewmodels/cloud_view_model.dart';

/// Signing in, and the state of the cloud copy.
class AccountView extends StatefulWidget {
  const AccountView({super.key});

  @override
  State<AccountView> createState() => _AccountViewState();
}

class _AccountViewState extends State<AccountView> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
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
            else if (cloud.isSignedIn)
              ..._signedIn(cloud, theme)
            else
              ..._signedOut(cloud),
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

  List<Widget> _signedOut(CloudViewModel cloud) => <Widget>[
    const Text(StringsAr.cloudIntro, textAlign: TextAlign.center),
    const SizedBox(height: 24),
    TextField(
      controller: _email,
      decoration: const InputDecoration(labelText: StringsAr.emailLabel),
      textDirection: TextDirection.ltr,
      keyboardType: TextInputType.emailAddress,
      autocorrect: false,
      enableSuggestions: false,
    ),
    const SizedBox(height: 12),
    TextField(
      controller: _password,
      decoration: const InputDecoration(labelText: StringsAr.passwordLabel),
      textDirection: TextDirection.ltr,
      obscureText: true,
      autocorrect: false,
      enableSuggestions: false,
    ),
    const SizedBox(height: 20),
    FilledButton(
      onPressed: cloud.isBusy
          ? null
          : () => cloud.signIn(_email.text, _password.text),
      child: const Text(StringsAr.signIn),
    ),
    const SizedBox(height: 12),
    OutlinedButton(
      onPressed: cloud.isBusy
          ? null
          : () => cloud.signUp(_email.text, _password.text),
      child: const Text(StringsAr.signUp),
    ),
  ];

  List<Widget> _signedIn(CloudViewModel cloud, ThemeData theme) {
    final last = cloud.lastSync;
    return <Widget>[
      Text(
        cloud.email!,
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        style: theme.textTheme.titleLarge,
      ),
      const SizedBox(height: 8),
      Text(
        last == null ? StringsAr.notSynced : StringsAr.lastSync(last),
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 24),
      FilledButton(
        onPressed: cloud.isBusy ? null : cloud.syncNow,
        child: const Text(StringsAr.syncNow),
      ),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: cloud.isBusy ? null : cloud.signOut,
        child: const Text(StringsAr.signOut),
      ),
      const SizedBox(height: 12),
      Text(
        StringsAr.signOutNote,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall,
      ),
    ];
  }
}
