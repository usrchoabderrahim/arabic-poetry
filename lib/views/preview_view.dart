import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/strings_ar.dart';
import '../models/poem.dart';
import '../viewmodels/preview_view_model.dart';

/// Shows the exported pages, with sharing and printing.
class PreviewView extends StatelessWidget {
  const PreviewView({super.key, required this.poem});

  final Poem poem;

  @override
  Widget build(BuildContext context) =>
      ChangeNotifierProvider<PreviewViewModel>(
        create: (context) =>
            PreviewViewModel(service: context.read(), poem: poem)..load(),
        child: const _PreviewScaffold(),
      );
}

class _PreviewScaffold extends StatelessWidget {
  const _PreviewScaffold();

  @override
  Widget build(BuildContext context) {
    final model = context.watch<PreviewViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: const Text(StringsAr.pdfPreviewTitle),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.print_outlined),
            tooltip: StringsAr.printAction,
            onPressed: model.canShare ? model.printDocument : null,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: model.canShare ? model.share : null,
            icon: const Icon(Icons.share_outlined),
            label: const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text(StringsAr.share),
            ),
          ),
        ),
      ),
      body: _body(model),
    );
  }

  Widget _body(PreviewViewModel model) {
    if (model.hasFailed) {
      return const Center(child: Text(StringsAr.pdfError));
    }
    if (model.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: model.pages.length,
      separatorBuilder: (_, _) => const SizedBox(height: 16),
      itemBuilder: (context, index) => DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: <BoxShadow>[
            BoxShadow(color: Color(0x22000000), blurRadius: 12),
          ],
        ),
        child: Image.memory(
          model.pages[index],
          fit: BoxFit.fitWidth,
          gaplessPlayback: true,
          semanticLabel: StringsAr.page(index + 1, model.pages.length),
        ),
      ),
    );
  }
}
