import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/strings_ar.dart';
import '../models/frame_style.dart';
import '../models/verse.dart';
import '../viewmodels/cloud_view_model.dart';
import 'about_view.dart';
import 'editor_view.dart';
import 'home_view.dart';
import 'restore_view.dart';
import 'widgets/poem_page.dart';
import 'widgets/poem_preview.dart';

/// The first screen: one large button for each thing the app does.
class MenuView extends StatefulWidget {
  const MenuView({super.key});

  @override
  State<MenuView> createState() => _MenuViewState();
}

class _MenuViewState extends State<MenuView> {
  @override
  void initState() {
    super.initState();
    // The cloud copy catches up without anyone asking for it.
    unawaited(context.read<CloudViewModel>().syncNow());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cloud = context.read<CloudViewModel>();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          children: <Widget>[
            PoemPage(
              frame: FrameStyle.arabesque,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      ClipRRect(
                        borderRadius: AppTheme.corners,
                        child: Image.asset(
                          'assets/icon/icon.png',
                          width: 48,
                          height: 48,
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Shrinks rather than overflows with very large text.
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            AppInfo.name,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const PoemPreview(
                    verses: <Verse>[
                      Verse(
                        sadr: StringsAr.sampleSadr,
                        ajuz: StringsAr.sampleAjuz,
                      ),
                    ],
                    useKashida: false,
                    maxFontSize: 17,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _MenuButton(
              icon: Icons.edit_outlined,
              title: StringsAr.menuWrite,
              help: StringsAr.menuWriteHelp,
              isMain: true,
              onTap: () => _open(const EditorView()),
            ),
            _MenuButton(
              icon: Icons.menu_book_outlined,
              title: StringsAr.menuPoems,
              help: StringsAr.menuPoemsHelp,
              onTap: () => _open(const HomeView()),
            ),
            if (cloud.isConfigured)
              _MenuButton(
                icon: Icons.cloud_download_outlined,
                title: StringsAr.menuRestore,
                help: StringsAr.menuRestoreHelp,
                onTap: () {
                  cloud.clearError();
                  _open(const RestoreView());
                },
              ),
            _MenuButton(
              icon: Icons.info_outline,
              title: StringsAr.about,
              help: StringsAr.menuAboutHelp,
              onTap: () => _open(const AboutView()),
            ),
          ],
        ),
      ),
    );
  }

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
}

/// A wide, tall button that says what it leads to.
class _MenuButton extends StatelessWidget {
  const _MenuButton({
    required this.icon,
    required this.title,
    required this.help,
    required this.onTap,
    this.isMain = false,
  });

  final IconData icon;
  final String title;
  final String help;
  final VoidCallback onTap;

  /// The action most visits are for, filled with the brand blue.
  final bool isMain;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = isMain ? AppTheme.paper : AppTheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        color: isMain ? AppTheme.primary : Colors.white,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 76),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                children: <Widget>[
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppTheme.wash,
                    child: Icon(icon, size: 28, color: AppTheme.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: ink,
                            fontSize: 23,
                            height: 1.4,
                          ),
                        ),
                        Text(
                          help,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 13,
                            color: isMain ? AppTheme.wash : AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
