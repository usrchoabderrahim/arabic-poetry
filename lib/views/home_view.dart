import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/strings_ar.dart';
import '../models/poem.dart';
import '../viewmodels/home_view_model.dart';
import 'about_view.dart';
import 'editor_view.dart';

/// The list of saved poems.
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider<HomeViewModel>(
    create: (context) => HomeViewModel(repository: context.read())..load(),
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
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: model.poems.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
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

  Future<void> _openEditor(BuildContext context, Poem? poem) async {
    final model = context.read<HomeViewModel>();
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => EditorView(poem: poem)));
    await model.load();
  }

  Future<void> _confirmDelete(BuildContext context, Poem poem) async {
    final model = context.read<HomeViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(StringsAr.deleteTitle),
        content: const Text(StringsAr.deleteBody),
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
    final verseCount = poem.verses.where((v) => !v.isStanzaBreak).length;
    final details = <String>[
      if (poem.poetName.trim().isNotEmpty) poem.poetName,
      poem.formattedDate,
      StringsAr.verseCount(verseCount),
    ];
    return Card(
      child: ListTile(
        onTap: onOpen,
        title: Text(
          poem.title.trim().isEmpty ? StringsAr.untitled : poem.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(details.join('  ·  ')),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: StringsAr.delete,
          onPressed: onDelete,
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.title, this.body, this.action});

  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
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
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
