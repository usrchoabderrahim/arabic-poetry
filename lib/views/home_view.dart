import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/strings_ar.dart';
import '../models/frame_style.dart';
import '../models/poem.dart';
import '../models/verse.dart';
import '../viewmodels/cloud_view_model.dart';
import '../viewmodels/home_view_model.dart';
import 'about_view.dart';
import 'account_view.dart';
import 'editor_view.dart';
import 'widgets/poem_page.dart';
import 'widgets/poem_preview.dart';

/// The list of saved poems.
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider<HomeViewModel>(
    create: (context) =>
        HomeViewModel(repository: context.read(), cloud: context.read())
          ..load(),
    child: const _HomeScaffold(),
  );
}

class _HomeScaffold extends StatelessWidget {
  const _HomeScaffold();

  @override
  Widget build(BuildContext context) {
    final model = context.watch<HomeViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: const Text(StringsAr.homeTitle),
        actions: <Widget>[
          IconButton(
            icon: Icon(
              context.watch<CloudViewModel>().lastSync != null
                  ? Icons.cloud_done_outlined
                  : Icons.cloud_outlined,
            ),
            tooltip: StringsAr.cloud,
            onPressed: () => _openAccount(context),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: StringsAr.about,
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const AboutView())),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, null),
        icon: const Icon(Icons.edit_outlined),
        label: const Text(StringsAr.newPoem),
      ),
      body: SafeArea(child: _body(context, model)),
    );
  }

  Widget _body(BuildContext context, HomeViewModel model) {
    if (model.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final error = model.error;
    if (error != null) {
      return _Message(
        title: error,
        action: FilledButton(
          onPressed: model.load,
          child: const Text(StringsAr.retry),
        ),
      );
    }
    if (model.poems.isEmpty) {
      return const _Message(
        title: StringsAr.emptyTitle,
        body: StringsAr.emptyBody,
        showSample: true,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: model.poems.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final poem = model.poems[index];
        return _PoemCard(
          poem: poem,
          onOpen: () => _openEditor(context, poem),
          onDelete: () => _confirmDelete(context, poem),
        );
      },
    );
  }

  Future<void> _openAccount(BuildContext context) async {
    final model = context.read<HomeViewModel>();
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const AccountView()));
    // A recovery code may have brought poems from the cloud.
    await model.load();
  }

  Future<void> _openEditor(BuildContext context, Poem? poem) async {
    final model = context.read<HomeViewModel>();
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => EditorView(poem: poem)));
    await model.load();
  }

  Future<void> _confirmDelete(BuildContext context, Poem poem) async {
    final model = context.read<HomeViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final inCloud = context.read<CloudViewModel>().isConfigured;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(StringsAr.deleteTitle),
        content: Text(
          inCloud ? StringsAr.deleteBodyCloud : StringsAr.deleteBody,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(StringsAr.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(StringsAr.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await model.delete(poem);
    messenger.showSnackBar(
      SnackBar(
        content: const Text(StringsAr.deleted),
        persist: false,
        action: SnackBarAction(
          label: StringsAr.undo,
          onPressed: () => model.restore(poem),
        ),
      ),
    );
  }
}

class _PoemCard extends StatelessWidget {
  const _PoemCard({
    required this.poem,
    required this.onOpen,
    required this.onDelete,
  });

  final Poem poem;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final verses = <Verse>[
      for (final verse in poem.verses)
        if (!verse.isStanzaBreak) verse,
    ];
    final details = <String>[
      if (poem.poetName.trim().isNotEmpty) poem.poetName,
      poem.formattedDate,
      StringsAr.verseCount(verses.length),
    ];
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 16, end: 4),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        poem.title.trim().isEmpty
                            ? StringsAr.untitled
                            : poem.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      color: AppTheme.muted,
                      tooltip: StringsAr.delete,
                      onPressed: onDelete,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // The poem's own first bayt, set as it will print.
                    if (verses.isNotEmpty)
                      PoemPreview(
                        verses: <Verse>[verses.first],
                        useKashida: poem.useKashida,
                        maxFontSize: 18,
                      ),
                    const SizedBox(height: 4),
                    Text(
                      details.join('  ·  '),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.title,
    this.body,
    this.action,
    this.showSample = false,
  });

  final String title;
  final String? body;
  final Widget? action;

  /// Shows one bayt laid out on a framed page.
  final bool showSample;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (showSample) ...const <Widget>[
              PoemPage(
                frame: FrameStyle.arabesque,
                child: PoemPreview(
                  verses: <Verse>[
                    Verse(
                      sadr: StringsAr.sampleSadr,
                      ajuz: StringsAr.sampleAjuz,
                    ),
                  ],
                  useKashida: false,
                ),
              ),
              SizedBox(height: 32),
            ],
            Text(
              title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            if (body != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(body!, textAlign: TextAlign.center),
            ],
            if (action != null) ...<Widget>[
              const SizedBox(height: 16),
              Center(child: action),
            ],
          ],
        ),
      ),
    );
  }
}
