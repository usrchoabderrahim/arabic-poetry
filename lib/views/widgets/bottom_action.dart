import 'package:material_ui/material_ui.dart';

/// The one main action of a screen, kept within reach at the bottom.
class BottomAction extends StatelessWidget {
  const BottomAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: onPressed,
          icon: Icon(icon),
          label: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(label),
          ),
        ),
      ),
    ),
  );
}
