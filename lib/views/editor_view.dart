import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/strings_ar.dart';
import '../models/poem.dart';
import '../viewmodels/editor_view_model.dart';
import 'preview_view.dart';
import 'widgets/bottom_action.dart';
import 'widgets/faithful_text_field.dart';
import 'widgets/frame_selector.dart';
import 'widgets/poem_page.dart';
import 'widgets/poem_preview.dart';
import 'widgets/poetry_text_controller.dart';

/// Writes a new poem or edits a saved one.
class EditorView extends StatelessWidget {
  const EditorView({super.key, this.poem});

  final Poem? poem;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider<EditorViewModel>(
    create: (context) =>
        EditorViewModel(repository: context.read(), poem: poem),
    child: const _EditorScaffold(),
  );
}

class _EditorScaffold extends StatefulWidget {
  const _EditorScaffold();

  @override
  State<_EditorScaffold> createState() => _EditorScaffoldState();
}

enum _LeaveChoice { save, discard }

class _EditorScaffoldState extends State<_EditorScaffold> {
  late final TextEditingController _title;
  late final TextEditingController _poet;
  late final PoetryTextController _text;

  @override
  void initState() {
    super.initState();
    final model = context.read<EditorViewModel>();
    _title = TextEditingController(text: model.title);
    _poet = TextEditingController(text: model.poetName);
    _text = PoetryTextController(text: model.sourceText);
  }

  @override
  void dispose() {
    _title.dispose();
    _poet.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<EditorViewModel>();
    final theme = Theme.of(context);
    _text.invalidLines = model.parsed.invalidLines.toSet();

    return PopScope(
      canPop: !model.hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _askBeforeLeaving();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(model.isNew ? StringsAr.newPoem : StringsAr.editTitle),
          actions: <Widget>[
            IconButton(
              icon: const Icon(Icons.save_outlined),
              tooltip: StringsAr.save,
              onPressed: _save,
            ),
          ],
        ),
        bottomNavigationBar: BottomAction(
          icon: Icons.picture_as_pdf_outlined,
          label: StringsAr.export,
          onPressed: _export,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                FaithfulTextField(
                  controller: _title,
                  decoration: const InputDecoration(
                    labelText: StringsAr.titleLabel,
                  ),
                  onChanged: model.updateTitle,
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: FaithfulTextField(
                        controller: _poet,
                        decoration: const InputDecoration(
                          labelText: StringsAr.poetLabel,
                        ),
                        onChanged: model.updatePoetName,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        borderRadius: AppTheme.corners,
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: StringsAr.dateLabel,
                            suffixIcon: Icon(Icons.calendar_today_outlined),
                          ),
                          child: Text(
                            model.buildPoem().formattedDate,
                            maxLines: 1,
                            style: theme.textTheme.bodyLarge,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                FaithfulTextField(
                  controller: _text,
                  multiline: true,
                  style: const TextStyle(
                    fontFamily: AppTheme.poetryFont,
                    fontFamilyFallback: AppTheme.poetryFallback,
                    fontSize: 17,
                    height: 1.9,
                  ),
                  decoration: const InputDecoration(
                    labelText: StringsAr.textLabel,
                    hintText: StringsAr.textHint,
                    helperText: StringsAr.textHelp,
                    helperMaxLines: 3,
                    alignLabelWithHint: true,
                  ),
                  onChanged: model.updateSourceText,
                ),
                for (final line in model.parsed.invalidLines)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      StringsAr.lineError(line + 1),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                if (model.hasDiacritics)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      StringsAr.diacriticsNotice,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                const SizedBox(height: 24),
                Text(
                  StringsAr.previewLabel,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                PoemPage(
                  frame: model.frameStyle,
                  child: model.parsed.verseCount == 0
                      ? const Text(
                          StringsAr.previewEmpty,
                          textAlign: TextAlign.center,
                        )
                      : PoemPreview(
                          verses: model.parsed.verses,
                          useKashida: model.useKashida,
                        ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(StringsAr.kashida),
                  subtitle: const Text(StringsAr.kashidaHelp),
                  value: model.useKashida,
                  onChanged: model.toggleKashida,
                ),
                const SizedBox(height: 16),
                Text(StringsAr.frameLabel, style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                FrameSelector(
                  selected: model.frameStyle,
                  onSelected: model.selectFrame,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final model = context.read<EditorViewModel>();
    final picked = await showDatePicker(
      context: context,
      initialDate: model.date,
      firstDate: DateTime(500),
      lastDate: DateTime(2200),
    );
    if (picked != null) model.updateDate(picked);
  }

  Future<bool> _save({bool announce = true}) async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await context.read<EditorViewModel>().save();
    if (!saved || announce) {
      messenger.showSnackBar(
        SnackBar(content: Text(saved ? StringsAr.saved : StringsAr.saveError)),
      );
    }
    return saved;
  }

  Future<void> _export() async {
    final model = context.read<EditorViewModel>();
    final blocker = model.exportBlocker;
    if (blocker != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(blocker)));
      return;
    }
    if (!await _save(announce: false) || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PreviewView(poem: model.buildPoem()),
      ),
    );
  }

  Future<void> _askBeforeLeaving() async {
    final navigator = Navigator.of(context);
    final choice = await showDialog<_LeaveChoice>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(StringsAr.leaveTitle),
        content: const Text(StringsAr.leaveBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(StringsAr.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, _LeaveChoice.discard),
            child: const Text(StringsAr.discard),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, _LeaveChoice.save),
            child: const Text(StringsAr.save),
          ),
        ],
      ),
    );
    if (choice == null) return;
    if (choice == _LeaveChoice.save && !await _save(announce: false)) return;
    navigator.pop();
  }
}
